using System.Security.Claims;
using MeusVeiculos.Contratos;
using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Identity;
using Npgsql;

namespace MeusVeiculos.Testes;

public class OutboxTransactionFlowTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private sealed class RefreshFactory : ApiFactory
    {
        public string ApplicationName { get; } = "refresh_" + Guid.NewGuid().ToString("N");
        protected override void ConfigureWebHost(IWebHostBuilder builder)
        {
            base.ConfigureWebHost(builder);
            var connection = new NpgsqlConnectionStringBuilder(Connection) { ApplicationName = ApplicationName };
            builder.UseSetting("ConnectionStrings:DefaultConnection", connection.ConnectionString);
        }
    }

    [Fact]
    public async Task Falha_ao_enfileirar_alerta_reverte_revogacao_de_refresh()
    {
        using var host = new RefreshFactory();
        var flow = new Flow(host);
        await flow.Create();
        var first = await flow.Login();
        var independent = await flow.Login();
        var rotated = await Flow.Next(await flow.Refresh(first.Refresh));
        var name = "falha_" + Guid.NewGuid().ToString("N");
        await using var connection = new NpgsqlConnection(ApiFactory.Connection);
        await connection.OpenAsync();
        async Task Sql(string sql)
        {
            await using var command = new NpgsqlCommand(sql, connection);
            await command.ExecuteNonQueryAsync();
        }
        using var scope = host.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        var sessionIds = await db.Sessoes.Where(x => x.UsuarioId == flow.Owner).Select(x => x.Id).ToListAsync();
        var hashes = sessionIds.Select(id => Convite.Digest(id.ToString())).ToArray();
        try
        {
            await Sql($"CREATE FUNCTION {name}() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF current_setting('application_name') = '{host.ApplicationName}' THEN RAISE EXCEPTION 'falha de teste'; END IF; RETURN NEW; END $$");
            await Sql($"CREATE TRIGGER {name} BEFORE INSERT ON \"Outbox\" FOR EACH ROW EXECUTE FUNCTION {name}()");
            try
            {
                var response = await flow.Refresh(first.Refresh);
                Assert.True((int)response.StatusCode >= 500);
            }
            catch (NpgsqlException) { }
            catch (DbUpdateException) { }
        }
        finally
        {
            await Sql($"DROP TRIGGER IF EXISTS {name} ON \"Outbox\"; DROP FUNCTION IF EXISTS {name}()");
        }
        Assert.False(await db.Eventos.AnyAsync(x => x.Tipo == "refresh.reuso" && hashes.Contains(x.Contexto!)));
        Assert.Equal(System.Net.HttpStatusCode.OK, (await first.Api.GetAsync("/v1/sessoes")).StatusCode);
        Assert.True((await flow.Refresh(rotated)).IsSuccessStatusCode);
        Assert.Equal(System.Net.HttpStatusCode.OK, (await independent.Api.GetAsync("/v1/sessoes")).StatusCode);
    }

    [Fact]
    public async Task Recuperacao_falha_na_gravacao_postgresql_sem_mensagem()
    {
        using var host = new RefreshFactory();
        var flow = new Flow(host);
        await flow.Create();
        var name = "falha_" + Guid.NewGuid().ToString("N");
        await using var connection = new NpgsqlConnection(ApiFactory.Connection);
        await connection.OpenAsync();
        async Task Sql(string sql)
        {
            await using var command = new NpgsqlCommand(sql, connection);
            await command.ExecuteNonQueryAsync();
        }
        using var scope = host.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        try
        {
            await Sql($"CREATE FUNCTION {name}() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF current_setting('application_name') = '{host.ApplicationName}' THEN RAISE EXCEPTION 'falha de teste'; END IF; RETURN NEW; END $$");
            await Sql($"CREATE TRIGGER {name} BEFORE INSERT ON \"Outbox\" FOR EACH ROW EXECUTE FUNCTION {name}()");
            try
            {
                var response = await host.CreateClient().PostAsJsonAsync("/v1/conta/recuperar", new Endereco(flow.Email));
                Assert.True((int)response.StatusCode >= 500);
            }
            catch (DbUpdateException) { }
            catch (NpgsqlException) { }
        }
        finally
        {
            await Sql($"DROP TRIGGER IF EXISTS {name} ON \"Outbox\"; DROP FUNCTION IF EXISTS {name}()");
        }
        var protector = scope.ServiceProvider.GetRequiredService<IDataProtectionProvider>().CreateProtector("MeusVeiculos.Outbox.Email.v1");
        var messages = await db.Outbox.Where(x => x.Conteudo != "").Select(x => x.Conteudo).ToListAsync();
        Assert.DoesNotContain(messages, content => protector.Unprotect(content).Contains(flow.Email));
        Assert.NotNull(await db.Users.SingleOrDefaultAsync(x => x.NormalizedEmail == flow.Email.ToUpperInvariant()));
    }

    private sealed class FalhaAoProteger : IDataProtectionProvider
    {
        public IDataProtector CreateProtector(string purpose) => throw new InvalidOperationException("Falha seletiva ao enfileirar");
    }

    [Fact]
    public async Task Recuperacao_falha_ao_enfileirar_sem_persistir_mensagem()
    {
        var flow = new Flow(factory);
        await flow.Create();
        using var scope = factory.Services.CreateScope();
        var sp = scope.ServiceProvider;
        var db = sp.GetRequiredService<MeusVeiculosDbContext>();
        var users = sp.GetRequiredService<UserManager<Usuario>>();
        var accounts = new Accounts(users, sp.GetRequiredService<RoleManager<IdentityRole<Guid>>>(),
            sp.GetRequiredService<SessionStore>(), db, TimeProvider.System, sp.GetRequiredService<Audit>(),
            new Outbox(db, new FalhaAoProteger(), TimeProvider.System));
        await Assert.ThrowsAsync<InvalidOperationException>(() => accounts.Recover(flow.Email));
        await using var verify = new MeusVeiculosDbContext(new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(ApiFactory.Connection).Options);
        var protector = sp.GetRequiredService<IDataProtectionProvider>().CreateProtector("MeusVeiculos.Outbox.Email.v1");
        var messages = await verify.Outbox.Where(x => x.Conteudo != "").Select(x => x.Conteudo).ToListAsync();
        Assert.DoesNotContain(messages, content => protector.Unprotect(content).Contains(flow.Email));
        Assert.NotNull(await verify.Users.SingleOrDefaultAsync(x => x.NormalizedEmail == flow.Email.ToUpperInvariant()));
    }

    [Theory]
    [InlineData("audit", false)]
    [InlineData("commit", false)]
    [InlineData("audit", true)]
    [InlineData("commit", true)]
    public async Task Convite_reverte_negocio_auditoria_e_outbox(string failure, bool accept)
    {
        // Não usa Accounts.Bootstrap + GetUsersInRoleAsync(...).Single() aqui: em um banco
        // compartilhado pelo processo de teste (ApiFactory.Database), outras classes também
        // podem ter administradores próprios, então ".Single()" não é confiável. `Create(true)`
        // garante que `seed` vira administrador de forma independente de quem mais já existe,
        // e localizamos esse administrador pelo próprio e-mail (não pela role inteira).
        var seed = new Flow(factory);
        await seed.Create(true);

        using var scope = factory.Services.CreateScope();
        var sp = scope.ServiceProvider;
        var db = sp.GetRequiredService<MeusVeiculosDbContext>();
        var users = sp.GetRequiredService<UserManager<Usuario>>();
        var admin = (await users.FindByEmailAsync(seed.Email))!;
        var session = Guid.NewGuid();
        sp.GetRequiredService<IHttpContextAccessor>().HttpContext = new DefaultHttpContext
        {
            User = new ClaimsPrincipal(new ClaimsIdentity([
                new Claim("sub", admin.Id.ToString()),
                new Claim(MeusVeiculos.Api.Authorization.AuthorizationHandler.Session, session.ToString())
            ]))
        };
        var email = new Flow(factory).Email;
        var token = Guid.NewGuid().ToString();
        if (accept)
        {
            db.Convites.Add(new Convite { Email = users.NormalizeEmail(email)!, Hash = Convite.Digest(token), Expira = DateTimeOffset.UtcNow.AddHours(1) });
            await db.SaveChangesAsync();
        }
        await db.Database.OpenConnectionAsync();
        var pid = ((NpgsqlConnection)db.Database.GetDbConnection()).ProcessID;
        var name = "falha_" + Guid.NewGuid().ToString("N");
        await using var control = new NpgsqlConnection(ApiFactory.Connection);
        await control.OpenAsync();
        async Task Sql(string sql)
        {
            await using var command = new NpgsqlCommand(sql, control);
            await command.ExecuteNonQueryAsync();
        }
        var table = failure == "audit" ? "Eventos" : "Outbox";
        var eventType = accept ? "convite.aceitar" : "convite.emitir";
        var condition = failure == "audit" ? $" AND NEW.\"Tipo\" = '{eventType}'" : "";
        try
        {
            await Sql($"CREATE FUNCTION {name}() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF pg_backend_pid() = {pid}{condition} THEN RAISE EXCEPTION 'falha de teste'; END IF; RETURN NEW; END $$");
            var timing = failure == "audit" ? "BEFORE INSERT" : "AFTER INSERT";
            var constraint = failure == "audit" ? "" : "CONSTRAINT ";
            var deferred = failure == "audit" ? "" : " DEFERRABLE INITIALLY DEFERRED";
            await Sql($"CREATE {constraint}TRIGGER {name} {timing} ON \"{table}\"{deferred} FOR EACH ROW EXECUTE FUNCTION {name}()");
            var accounts = sp.GetRequiredService<Accounts>();
            await Assert.ThrowsAnyAsync<Exception>(() => accept
                ? accounts.Accept(new Aceite(email, token, Guid.NewGuid().ToString()))
                : accounts.Invite(new Endereco(email), sp.GetRequiredService<Current>()));
        }
        finally
        {
            await Sql($"DROP TRIGGER IF EXISTS {name} ON \"{table}\"; DROP FUNCTION IF EXISTS {name}()");
        }
        await using var verify = new MeusVeiculosDbContext(new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(ApiFactory.Connection).Options);
        var invitation = await verify.Convites.SingleOrDefaultAsync(x => x.Email == email.ToUpperInvariant());
        if (accept) Assert.Null(Assert.IsType<Convite>(invitation).Encerrado);
        else Assert.Null(invitation);
        Assert.Null(await verify.Users.SingleOrDefaultAsync(x => x.NormalizedEmail == email.ToUpperInvariant()));
        var correlation = sp.GetRequiredService<IHttpContextAccessor>().HttpContext!.TraceIdentifier;
        Assert.False(await verify.Eventos.AnyAsync(x => x.Correlacao == correlation && x.Tipo == eventType));
        var protector = sp.GetRequiredService<IDataProtectionProvider>().CreateProtector("MeusVeiculos.Outbox.Email.v1");
        var messages = await verify.Outbox.Where(x => x.Conteudo != "").Select(x => x.Conteudo).ToListAsync();
        Assert.DoesNotContain(messages, content => protector.Unprotect(content).Contains(email));
    }
}
