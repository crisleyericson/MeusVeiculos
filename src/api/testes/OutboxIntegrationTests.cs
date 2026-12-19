using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using System.Collections.Concurrent;

namespace MeusVeiculos.Testes;

public class OutboxIntegrationTests
{
    private static readonly Lazy<string> Connection = new(() =>
    {
        var builder = new Npgsql.NpgsqlConnectionStringBuilder
        {
            Host = "127.0.0.1", Port = int.Parse(Environment.GetEnvironmentVariable("PG_PORT") ?? "54329"),
            Database = "mv_outbox_" + Guid.NewGuid().ToString("N"), Username = "meusveiculos",
            Password = Environment.GetEnvironmentVariable("POSTGRES_PASSWORD") ?? throw new InvalidOperationException("Configure PostgreSQL local.")
        };
        using var db = new MeusVeiculosDbContext(new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(builder.ConnectionString).Options);
        db.Database.Migrate();
        return builder.ConnectionString;
    });

    private static MeusVeiculosDbContext Context() => new(
        new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(Connection.Value).Options);

    private sealed class FakeMail : IMail
    {
        public ConcurrentQueue<string> Sent { get; } = new();
        public bool Fail { get; set; }
        public Task Send(string email, string subject, string? token = null)
        {
            Sent.Enqueue(email);
            if (Fail) throw new InvalidOperationException("simulated failure");
            return Task.CompletedTask;
        }
    }

    private static ServiceProvider Services(FakeMail mail, IDataProtectionProvider protection)
    {
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddDbContext<MeusVeiculosDbContext>(o => o.UseNpgsql(Connection.Value));
        services.AddSingleton(protection);
        services.AddSingleton<TimeProvider>(TimeProvider.System);
        services.AddSingleton<IMail>(mail);
        return services.BuildServiceProvider();
    }

    private static OutboxWorker Worker(ServiceProvider services) => new(
        services.GetRequiredService<IServiceScopeFactory>(),
        new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Outbox:MaxTentativas"] = "5", ["Outbox:BackoffSegundos"] = "1"
        }).Build(), services.GetRequiredService<ILogger<OutboxWorker>>());

    private static async Task<MensagemOutbox> WaitFor(Guid id, Func<MensagemOutbox, bool> predicate)
    {
        for (var i = 0; i < 100; i++)
        {
            await using var db = Context();
            var row = await db.Outbox.AsNoTracking().SingleAsync(x => x.Id == id);
            if (predicate(row)) return row;
            await Task.Delay(100);
        }
        throw new TimeoutException("Outbox worker did not reach expected state");
    }

    private static async Task<Guid> Enqueue(IDataProtectionProvider protection, string email, TimeSpan validity)
    {
        await using var db = Context();
        await new Outbox(db, protection, TimeProvider.System).Enfileirar(email, "teste", "segredo", validity);
        return db.Outbox.Local.Single().Id;
    }

    [Fact]
    public async Task Workers_concorrentes_enviam_uma_vez_e_pendente_sobrevive_reinicio()
    {
        var protection = new EphemeralDataProtectionProvider();
        var email = $"{Guid.NewGuid():N}@example.test";
        var mail = new FakeMail();
        using var services = Services(mail, protection);
        var id = await Enqueue(protection, email, TimeSpan.FromMinutes(5));
        await using (var db = Context())
            await db.Outbox.Where(x => x.Id == id).ExecuteUpdateAsync(s => s.SetProperty(x => x.ProximaTentativa, DateTimeOffset.UtcNow.AddHours(1)));
        var stopped = Worker(services);
        await stopped.StartAsync(default);
        await Task.Delay(300);
        await stopped.StopAsync(default);
        Assert.Empty(mail.Sent);
        await using (var db = Context())
            await db.Outbox.Where(x => x.Id == id).ExecuteUpdateAsync(s => s.SetProperty(x => x.ProximaTentativa, DateTimeOffset.UtcNow.AddSeconds(-1)));
        var a = Worker(services);
        var b = Worker(services);
        try
        {
            await a.StartAsync(default);
            await b.StartAsync(default);
            var row = await WaitFor(id, m => m.Estado == "Enviada");
            Assert.Equal("", row.Conteudo);
            Assert.NotNull(row.FinalizadaEm);
            Assert.Single(mail.Sent, x => x == email);
        }
        finally { await a.StopAsync(default); await b.StopAsync(default); }
        await using var cleanup = Context();
        await cleanup.Outbox.Where(x => x.Id == id).ExecuteDeleteAsync();
    }

    [Fact]
    public async Task Falhas_retentam_com_jitter_e_terminam_apos_cinco_tentativas()
    {
        var protection = new EphemeralDataProtectionProvider();
        var id = await Enqueue(protection, $"{Guid.NewGuid():N}@example.test", TimeSpan.FromMinutes(5));
        var mail = new FakeMail { Fail = true };
        using var services = Services(mail, protection);
        var worker = Worker(services);
        try
        {
            await worker.StartAsync(default);
            for (var attempt = 1; attempt <= 5; attempt++)
            {
                var row = await WaitFor(id, m => m.Tentativas == attempt);
                if (attempt == 5)
                {
                    Assert.Equal("Falha", row.Estado);
                    Assert.Equal("", row.Conteudo);
                    Assert.NotNull(row.FinalizadaEm);
                }
                else
                {
                    Assert.Equal("Pendente", row.Estado);
                    var remaining = (row.ProximaTentativa - DateTimeOffset.UtcNow).TotalSeconds;
                    Assert.InRange(remaining, -1, Math.Pow(2, attempt) * 1.25 + 1);
                    await using var db = Context();
                    await db.Outbox.Where(x => x.Id == id).ExecuteUpdateAsync(s => s.SetProperty(x => x.ProximaTentativa, DateTimeOffset.UtcNow.AddSeconds(-1)));
                }
            }
            Assert.Equal(5, mail.Sent.Count);
        }
        finally { await worker.StopAsync(default); }
        await using var cleanup = Context();
        await cleanup.Outbox.Where(x => x.Id == id).ExecuteDeleteAsync();
    }

    [Fact]
    public async Task Worker_nao_envia_antes_do_commit()
    {
        var protection = new EphemeralDataProtectionProvider();
        var mail = new FakeMail();
        using var services = Services(mail, protection);
        var worker = Worker(services);
        await using var db = Context();
        await using var tx = await db.Database.BeginTransactionAsync();
        var email = $"{Guid.NewGuid():N}@example.test";
        await new Outbox(db, protection, TimeProvider.System).Enfileirar(email, "teste", "segredo", TimeSpan.FromMinutes(5));
        var id = db.Outbox.Local.Single().Id;
        try
        {
            await worker.StartAsync(default);
            await Task.Delay(2500);
            Assert.Empty(mail.Sent);
            await tx.CommitAsync();
            await WaitFor(id, m => m.Estado == "Enviada");
            Assert.Single(mail.Sent, x => x == email);
        }
        finally { await worker.StopAsync(default); }
        await using var cleanup = Context();
        await cleanup.Outbox.Where(x => x.Id == id).ExecuteDeleteAsync();
    }

    [Fact]
    public async Task Mensagem_expirada_nao_e_enviada_e_conteudo_e_apagado()
    {
        var protection = new EphemeralDataProtectionProvider();
        var id = await Enqueue(protection, $"{Guid.NewGuid():N}@example.test", TimeSpan.FromSeconds(-1));
        var mail = new FakeMail();
        using var services = Services(mail, protection);
        var worker = Worker(services);
        try
        {
            await worker.StartAsync(default);
            var row = await WaitFor(id, m => m.Estado == "Expirada");
            Assert.Equal("", row.Conteudo);
            Assert.NotNull(row.FinalizadaEm);
            Assert.Empty(mail.Sent);
        }
        finally { await worker.StopAsync(default); }
        await using var cleanup = Context();
        await cleanup.Outbox.Where(x => x.Id == id).ExecuteDeleteAsync();
    }

    [Fact]
    public async Task Expurgo_respeita_retencao_lotes_legado_e_concorrencia()
    {
        var now = DateTimeOffset.UtcNow;
        var rows = new[]
        {
            new MensagemOutbox { Estado = "Enviada", FinalizadaEm = now.AddDays(-8) },
            new MensagemOutbox { Estado = "Enviada", FinalizadaEm = now.AddDays(-6) },
            new MensagemOutbox { Estado = "Falha", FinalizadaEm = now.AddDays(-31) },
            new MensagemOutbox { Estado = "Falha", FinalizadaEm = now.AddDays(-29) },
            new MensagemOutbox { Estado = "Expirada", FinalizadaEm = now.AddDays(-31) },
            new MensagemOutbox { Estado = "Enviada", FinalizadaEm = null },
            new MensagemOutbox { Estado = "Pendente", FinalizadaEm = now.AddDays(-100) }
        };
        await using (var db = Context()) { db.Outbox.AddRange(rows); await db.SaveChangesAsync(); }
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Outbox:ExpurgoLote"] = "1" }).Build();
        await using var a = Context();
        await using var b = Context();
        var results = await Task.WhenAll(OutboxWorker.Expurgar(a, config, now), OutboxWorker.Expurgar(b, config, now));
        Assert.Equal(2, results.Sum());
        Assert.Equal(1, await OutboxWorker.Expurgar(a, config, now));
        Assert.Equal(0, await OutboxWorker.Expurgar(a, config, now));
        var ids = rows.Select(x => x.Id).ToArray();
        var remaining = await a.Outbox.AsNoTracking().Where(x => ids.Contains(x.Id)).Select(x => x.Id).ToListAsync();
        Assert.Equal(4, remaining.Count);
        Assert.Contains(rows[1].Id, remaining);
        Assert.Contains(rows[3].Id, remaining);
        Assert.Contains(rows[5].Id, remaining);
        Assert.Contains(rows[6].Id, remaining);
        await a.Outbox.Where(x => ids.Contains(x.Id)).ExecuteDeleteAsync();
    }

    [Fact]
    public async Task Expurgo_concorrente_ignora_linha_bloqueada_e_respeita_limite()
    {
        var now = DateTimeOffset.UtcNow;
        var rows = Enumerable.Range(0, 3).Select(i => new MensagemOutbox
        {
            Estado = "Enviada", FinalizadaEm = now.AddDays(-10 + i)
        }).ToArray();
        await using (var setup = Context()) { setup.Outbox.AddRange(rows); await setup.SaveChangesAsync(); }
        var ids = rows.Select(x => x.Id).ToArray();
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Outbox:ExpurgoLote"] = "1" }).Build();
        await using var locked = Context();
        await using var tx = await locked.Database.BeginTransactionAsync();
        await locked.Outbox.FromSqlInterpolated($"SELECT * FROM \"Outbox\" WHERE \"Id\" = {rows[0].Id} FOR UPDATE").ToListAsync();
        try
        {
            await using var a = Context();
            await using var b = Context();
            var results = await Task.WhenAll(OutboxWorker.Expurgar(a, config, now), OutboxWorker.Expurgar(b, config, now)).WaitAsync(TimeSpan.FromSeconds(15));
            Assert.Equal(new[] { 1, 1 }, results);
            Assert.True(await a.Outbox.AsNoTracking().AnyAsync(x => x.Id == rows[0].Id));
            Assert.False(await a.Outbox.AsNoTracking().AnyAsync(x => x.Id == rows[1].Id || x.Id == rows[2].Id));
        }
        finally
        {
            await tx.RollbackAsync();
            await using var cleanup = Context();
            await cleanup.Outbox.Where(x => ids.Contains(x.Id)).ExecuteDeleteAsync();
        }
    }

    [Fact]
    public async Task Expurgo_usa_prazos_configurados()
    {
        var now = DateTimeOffset.UtcNow;
        var rows = new[]
        {
            new MensagemOutbox { Estado = "Enviada", FinalizadaEm = now.AddDays(-3) },
            new MensagemOutbox { Estado = "Falha", FinalizadaEm = now.AddDays(-4) }
        };
        await using var db = Context();
        db.Outbox.AddRange(rows);
        await db.SaveChangesAsync();
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["Outbox:RetencaoEnviadasDias"] = "2", ["Outbox:RetencaoFalhasDias"] = "3"
        }).Build();
        Assert.Equal(2, await OutboxWorker.Expurgar(db, config, now));
        Assert.False(await db.Outbox.AsNoTracking().AnyAsync(x => x.Id == rows[0].Id || x.Id == rows[1].Id));
    }

    [Theory]
    [InlineData(false)]
    [InlineData(true)]
    public async Task Mensagem_participa_da_transacao_e_conteudo_nao_fica_em_texto_claro(bool commit)
    {
        var email = $"{Guid.NewGuid():N}@example.test";
        var token = Guid.NewGuid().ToString();
        var protection = new EphemeralDataProtectionProvider();
        Guid id;
        await using (var db = Context())
        {
            await using var tx = await db.Database.BeginTransactionAsync();
            await new Outbox(db, protection, TimeProvider.System).Enfileirar(email, "Confirmação", token, TimeSpan.FromHours(1));
            var message = db.Outbox.Local.Single();
            id = message.Id;
            Assert.DoesNotContain(email, message.Conteudo);
            Assert.DoesNotContain(token, message.Conteudo);
            await using (var observer = Context())
                Assert.False(await observer.Outbox.AnyAsync(m => m.Id == id));
            if (commit) await tx.CommitAsync();
            else await tx.RollbackAsync();
        }
        await using var verify = Context();
        var persisted = await verify.Outbox.SingleOrDefaultAsync(m => m.Id == id);
        if (!commit) Assert.Null(persisted);
        else
        {
            Assert.NotNull(persisted);
            Assert.DoesNotContain(email, persisted.Conteudo);
            Assert.DoesNotContain(token, persisted.Conteudo);
            var json = protection.CreateProtector("MeusVeiculos.Outbox.Email.v1").Unprotect(persisted.Conteudo);
            Assert.Contains(email, json);
            Assert.Contains(token, json);
            verify.Outbox.Remove(persisted);
            await verify.SaveChangesAsync();
        }
    }
}
