using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Options;
using MeusVeiculos.Infraestrutura.Identidade;
using MeusVeiculos.Contratos;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

public class AccountFactory : ApiFactory
{
    protected override void ConfigureWebHost(Microsoft.AspNetCore.Hosting.IWebHostBuilder builder)
    {
        base.ConfigureWebHost(builder);
        builder.UseSetting("Limites:convites", "30").UseSetting("Limites:identidade","50");
    }
}

// Banco Postgres exclusivo (migrado na hora, nunca compartilhado com outra fixture ou
// classe de teste). Necessário apenas para o teste que exercita a regra de negócio do
// bootstrap do primeiro administrador: esse teste precisa ser o único a popular a role
// "Administrador" no seu banco, senão `Assert.Single` deixa de valer sempre que outro
// teste (nesta classe ou em outra, já que `ApiFactory.Database` é compartilhado pelo
// processo) também cria um administrador. Herda de AccountFactory (em vez de ApiFactory
// diretamente) para manter os mesmos limites de taxa elevados (Limites:convites/identidade)
// que este teste já precisava antes do isolamento.
public sealed class BootstrapFactory : AccountFactory
{
    readonly Lazy<string> own = new(CreateDatabase);

    protected override void ConfigureWebHost(Microsoft.AspNetCore.Hosting.IWebHostBuilder builder)
    {
        base.ConfigureWebHost(builder);
        builder.UseSetting("ConnectionStrings:DefaultConnection", own.Value);
    }
}

public class AccountsTests(AccountFactory factory) : IClassFixture<AccountFactory>
{
    [Theory]
    [InlineData("123456789012345",false)]
    [InlineData("passwordpassword",false)]
    [InlineData("abcdeabcdeabcd",false)]
    [InlineData("abcdeabcdeabcde",true)]
    [InlineData("aaaaaaaaaaaaaaa",true)]
    [InlineData("uma frase comprida inteiramente composta por letras e espaços que supera sessenta e quatro caracteres",true)]
    public async Task Politica_de_senha(string value,bool accepted)
    {
        using var scope = factory.Services.CreateScope();
        var users = scope.ServiceProvider.GetRequiredService<UserManager<Usuario>>();
        var results = await Task.WhenAll(users.PasswordValidators.Select(v => v.ValidateAsync(users,new Usuario(),value)));
        Assert.Equal(accepted,results.All(r=>r.Succeeded));
        Assert.Equal(15,users.Options.Password.RequiredLength);
    }

    [Fact]
    public async Task Perfil_exige_bearer_e_retorna_somente_a_identidade_da_sessao()
    {
        var f = new Flow(factory);
        await f.Create(true);
        var (api, _) = await f.Login();
        var anon = factory.CreateClient();

        Assert.Equal(Unauthorized, (await anon.GetAsync("/v1/conta/perfil")).StatusCode);
        var response = await api.GetAsync("/v1/conta/perfil");
        Assert.Equal(OK, response.StatusCode);
        var perfil = await response.Content.ReadFromJsonAsync<PerfilDto>();
        Assert.NotNull(perfil);
        Assert.Equal(f.Email, perfil.Email);
        Assert.True(perfil.EmailConfirmado);
        Assert.Equal(f.Owner, perfil.Id);
        Assert.DoesNotContain("owner", await response.Content.ReadAsStringAsync(), StringComparison.OrdinalIgnoreCase);
    }

    [Fact]
    public async Task Perfil_nao_aceita_identidade_fornecida_pelo_cliente()
    {
        var f = new Flow(factory);
        await f.Create(true);
        var (api, _) = await f.Login();
        var response = await api.GetAsync("/v1/conta/perfil?owner=" + Guid.NewGuid());
        Assert.Equal(OK, response.StatusCode);
        var perfil = await response.Content.ReadFromJsonAsync<PerfilDto>();
        Assert.Equal(f.Owner, perfil!.Id);
    }

    [Fact]
    public async Task Perfil_retorna_exatamente_os_campos_aprovados()
    {
        var f = new Flow(factory);
        await f.Create(true);
        var (api, _) = await f.Login();

        using var json = System.Text.Json.JsonDocument.Parse(await api.GetStringAsync("/v1/conta/perfil"));

        Assert.Equal(["email", "emailConfirmado", "id"],
            json.RootElement.EnumerateObject().Select(p => p.Name).Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task Perfil_rejeita_bearer_invalido()
    {
        var client = factory.CreateClient();
        client.DefaultRequestHeaders.Authorization = new("Bearer", "token-invalido");

        Assert.Equal(Unauthorized, (await client.GetAsync("/v1/conta/perfil")).StatusCode);
    }

    [Fact]
    public async Task Perfil_no_openapi_exige_bearer_e_declara_somente_os_campos_aprovados()
    {
        using var contract = System.Text.Json.JsonDocument.Parse(
            await factory.CreateClient().GetStringAsync("/openapi/v1.json"));
        var root = contract.RootElement;
        var operation = root.GetProperty("paths").GetProperty("/v1/conta/perfil").GetProperty("get");

        Assert.False(operation.TryGetProperty("parameters", out _));
        Assert.False(operation.TryGetProperty("requestBody", out _));
        Assert.True(operation.GetProperty("security")[0].TryGetProperty("Bearer", out _));
        Assert.Equal("bearer", root.GetProperty("components").GetProperty("securitySchemes")
            .GetProperty("Bearer").GetProperty("scheme").GetString());
        Assert.True(operation.GetProperty("responses").TryGetProperty("401", out _));
        Assert.EndsWith("/PerfilDto", operation.GetProperty("responses").GetProperty("200")
            .GetProperty("content").GetProperty("application/json").GetProperty("schema")
            .GetProperty("$ref").GetString());

        var schema = root.GetProperty("components").GetProperty("schemas").GetProperty("PerfilDto");
        string[] approved = ["email", "emailConfirmado", "id"];
        Assert.Equal(approved, schema.GetProperty("properties").EnumerateObject()
            .Select(p => p.Name).Order(StringComparer.Ordinal));
        Assert.Equal(approved, schema.GetProperty("required").EnumerateArray()
            .Select(p => p.GetString()!).Order(StringComparer.Ordinal));
    }

    [Fact]
    public async Task Bootstrap_convites_confirmacao_e_recuperacao()
    {
        // Testa diretamente a regra de negócio do bootstrap do primeiro administrador
        // (idempotência + concorrência), por isso precisa de um banco exclusivo: se
        // dividisse o banco com qualquer outro teste que também crie um administrador
        // (nesta classe ou em outra), o Assert.Single abaixo deixaria de ser confiável.
        using var isolado = new BootstrapFactory();
        var f = new Flow(isolado);
        async Task Bootstrap()
        {
            using var scope = isolado.Services.CreateScope();
            await scope.ServiceProvider.GetRequiredService<Accounts>().Bootstrap(f.Email,f.Password);
        }
        await Task.WhenAll(Bootstrap(),Bootstrap());
        await Bootstrap();
        await f.Create(true);
        using var scope = isolado.Services.CreateScope();
        var sp = scope.ServiceProvider;
        var users = sp.GetRequiredService<UserManager<Usuario>>();
        Assert.Single(await users.GetUsersInRoleAsync("Administrador"));
        Assert.Equal(TimeSpan.FromHours(24),sp.GetRequiredService<IOptions<DataProtectionTokenProviderOptions>>().Value.TokenLifespan);
        var db = sp.GetRequiredService<MeusVeiculosDbContext>();
        var (admin,_) = await f.Login();
        var anon = isolado.CreateClient();
        async Task<(ConviteDto,Aceite)> Invite()
        {
            var email = new Flow(isolado).Email;
            var response = await admin.PostAsJsonAsync("/v1/convites",new Endereco(email));
            var dto = (await response.EnsureSuccessStatusCode().Content.ReadFromJsonAsync<ConviteDto>())!;
            Assert.InRange((dto.Expira-DateTimeOffset.UtcNow).TotalHours,47.9,48);
            var token = await Flow.Message(email,"Convite");
            Assert.Equal(Convite.Digest(token),(await db.Convites.AsNoTracking().SingleAsync(i=>i.Id==dto.Id)).Hash);
            return (dto,new Aceite(email,token,Guid.NewGuid().ToString()));
        }
        async Task<System.Net.HttpStatusCode> Accept(Aceite request) =>
            (await anon.PostAsJsonAsync("/v1/convites/aceitar",request)).StatusCode;
        var (cancelled,cancel) = await Invite();
        Assert.Equal(NoContent,(await admin.DeleteAsync("/v1/convites/"+cancelled.Id)).StatusCode);
        Assert.Equal(BadRequest,await Accept(cancel));
        var (expired,late) = await Invite();
        await db.Convites.Where(i=>i.Id==expired.Id).ExecuteUpdateAsync(s=>s.SetProperty(i=>i.Expira,DateTimeOffset.UtcNow.AddSeconds(-1)));
        Assert.Equal(BadRequest,await Accept(late));
        var (_,input) = await Invite();
        Assert.Equal(BadRequest,await Accept(input with { Email = f.Email }));
        Assert.Equal(BadRequest,await Accept(input with { Senha = "curta" }));
        var results = await Task.WhenAll(Accept(input),Accept(input));
        Assert.Single(results,r=>r==NoContent);
        Assert.Single(results,r=>r==BadRequest);
        var confirmation = new Confirmacao(input.Email,await Flow.Message(input.Email,"Confirmação"));
        Assert.Equal(NoContent,(await anon.PostAsJsonAsync("/v1/conta/confirmar",confirmation)).StatusCode);
        Assert.Equal(BadRequest,(await anon.PostAsJsonAsync("/v1/conta/confirmar",confirmation)).StatusCode);
        var (a,first) = await f.Login(input.Email,input.Senha);
        var (b,second) = await f.Login(input.Email,input.Senha);
        Assert.Equal(Forbidden,(await a.PostAsJsonAsync("/v1/convites",new Endereco(input.Email))).StatusCode);
        foreach (var address in new[]{input.Email,new Flow(isolado).Email})
        {
            var response = await anon.PostAsJsonAsync("/v1/conta/recuperar",new Endereco(address));
            Assert.Equal(Accepted,response.StatusCode);
            Assert.Empty(await response.Content.ReadAsStringAsync());
        }
        var reset = new Aceite(input.Email,await Flow.Message(input.Email,"Recuperação"),Guid.NewGuid().ToString());
        Assert.Equal(NoContent,(await anon.PostAsJsonAsync("/v1/conta/redefinir",reset)).StatusCode);
        Assert.Equal(BadRequest,(await anon.PostAsJsonAsync("/v1/conta/redefinir",reset)).StatusCode);
        foreach (var token in new[]{first,second}) Assert.Equal(BadRequest,(await f.Refresh(token)).StatusCode);
        foreach (var api in new[]{a,b}) Assert.Equal(Unauthorized,(await api.GetAsync("/v1/sessoes")).StatusCode);
        Assert.Equal(OK,(await admin.GetAsync("/v1/sessoes")).StatusCode);
        var (recent,_) = await f.Login(input.Email,reset.Senha);
        Assert.Equal(NoContent,(await recent.PostAsJsonAsync("/v1/conta/senha",new Troca(reset.Senha,Guid.NewGuid().ToString()))).StatusCode);
        var events = await db.Eventos.AsNoTracking().ToListAsync();
        var json = System.Text.Json.JsonSerializer.Serialize(events);
        foreach (var value in new[]{input.Email,input.Token,input.Senha,reset.Token,reset.Senha,first,second})
            Assert.DoesNotContain(value,json);
        Assert.Contains(events,e=>e.Tipo=="convite.emitir");
        Assert.Contains(events,e=>e.Tipo=="convite.aceitar");
    }
}
