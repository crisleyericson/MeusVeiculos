using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Options;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

public class ControlsTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Theory]
    [InlineData("convites","/v1/convites")]
    [InlineData("identidade","/v1/conta/recuperar")]
    [InlineData("identidade","/Account/Login")]
    [InlineData("tokens","/connect/token")]
    [InlineData("recursos","/v1/veiculos")]
    public async Task Limites_configuraveis_e_auditados(string category,string path)
    {
        using var host = factory.WithWebHostBuilder(b=>b.UseSetting("Limites:"+category,"1"));
        var client = host.CreateClient();
        var start = DateTimeOffset.UtcNow;
        Assert.NotEqual(TooManyRequests,(await client.PostAsync(path,null)).StatusCode);
        var response = await client.PostAsync(path,null);
        Assert.Equal(TooManyRequests,response.StatusCode);
        Assert.Empty(await response.Content.ReadAsStringAsync());
        using var scope = host.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        Assert.True(await db.Eventos.AnyAsync(x=>x.Tipo=="limite" && x.Instante>=start));
    }

    [Fact]
    public async Task Expurgo_90_dias_e_negacao_por_padrao()
    {
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        var now = DateTimeOffset.UtcNow;
        var key = Guid.NewGuid().ToString();
        foreach(var days in new[]{89,90,91})
            db.Eventos.Add(new Evento { Tipo="teste",Resultado="ok",Instante=now.AddDays(-days),Correlacao=key });
        await db.SaveChangesAsync();
        Assert.Equal(2,await Purge.Run(db,now));
        Assert.Single(await db.Eventos.Where(e=>e.Correlacao==key).ToListAsync());
        Assert.Equal(Unauthorized,(await factory.CreateClient().GetAsync("/v1/veiculos")).StatusCode);
        Assert.True(await db.Eventos.AnyAsync(e=>e.Tipo=="acesso" && e.Resultado=="negado"));
    }

    [Fact]
    public async Task Contrato_publico_e_saude()
    {
        var client = factory.CreateClient();
        Assert.Equal(OK,(await client.GetAsync("/health")).StatusCode);
        var json = await client.GetStringAsync("/openapi/v1.json");
        foreach(var expected in new[]{"/connect/authorize","/connect/token","/v1/veiculos","VeiculoResponse","CriarVeiculoRequest","SessaoDto","/v1/convites"})
            Assert.Contains(expected,json);
        using var contract = System.Text.Json.JsonDocument.Parse(json);
        var schemas = contract.RootElement.GetProperty("components").GetProperty("schemas");
        var outputVersion = schemas.GetProperty("VeiculoResponse").GetProperty("properties").GetProperty("versao");
        Assert.Equal("integer", outputVersion.GetProperty("type").GetString());
        Assert.Equal("int64", outputVersion.GetProperty("format").GetString());
        var inputVersion = schemas.GetProperty("EditarVeiculoRequest").GetProperty("properties").GetProperty("versao");
        Assert.Equal("integer", inputVersion.GetProperty("type").GetString());
        Assert.Equal("int64", inputVersion.GetProperty("format").GetString());
        foreach (var action in new[] { "principal", "inativar", "recuperar" })
        {
            var parameters = contract.RootElement.GetProperty("paths").GetProperty($"/v1/veiculos/{{id}}/{action}").GetProperty("post").GetProperty("parameters");
            var version = parameters.EnumerateArray().Single(p => p.GetProperty("name").GetString() == "versao").GetProperty("schema");
            Assert.Equal("integer", version.GetProperty("type").GetString());
            Assert.Equal("int64", version.GetProperty("format").GetString());
        }
        foreach(var forbidden in new[]{"DbContext","IdentityUser","OpenIddictEntityFrameworkCore","biometria","mfa","PasswordHash"})
            Assert.DoesNotContain(forbidden,json,StringComparison.OrdinalIgnoreCase);
        Assert.Equal(BadRequest,(await client.GetAsync("http://localhost/health")).StatusCode);
    }

    [Theory]
    [InlineData("Outro")]
    public void Ambiente_desconhecido_e_rejeitado(string environment)
    {
        using var baseHost = new Microsoft.AspNetCore.Mvc.Testing.WebApplicationFactory<Program>();
        using var host = baseHost.WithWebHostBuilder(b => b.UseEnvironment(environment));
        var error = Assert.Throws<InvalidOperationException>(() => host.CreateClient());
        Assert.Contains("Ambiente nao reconhecido", error.Message);
    }

    [Theory]
    [InlineData("Staging")]
    [InlineData("Production")]
    public void Ambiente_publicado_sem_arquivos_de_secrets_e_rejeitado(string environment)
    {
        using var baseHost = new Microsoft.AspNetCore.Mvc.Testing.WebApplicationFactory<Program>();
        using var host = baseHost.WithWebHostBuilder(b => b.UseEnvironment(environment));
        Assert.Throws<InvalidOperationException>(() => host.CreateClient());
    }

    [Theory]
    [InlineData("Testing","Smtp:Host","smtp.example.org")]
    [InlineData("Testing","Mailpit:Host","smtp.example.org")]
    [InlineData("Testing","ConnectionStrings:DefaultConnection","Host=localhost;Database=other")]
    [InlineData("Development","Keys:Signing","")]
    public void Configuracao_insegura_falha(string environment,string key,string value)
    {
        using var host = factory.WithWebHostBuilder(b=>b.UseEnvironment(environment).UseSetting(key,value));
        Assert.Throws<InvalidOperationException>(()=>host.CreateClient());
    }

    [Fact]
    public async Task Identity_rejeita_tokens_expirados()
    {
        using var scope = factory.Services.CreateScope();
        var users = scope.ServiceProvider.GetRequiredService<UserManager<Usuario>>();
        var email = new Flow(factory).Email;
        var user = new Usuario { UserName = email,Email=email };
        Assert.True((await users.CreateAsync(user)).Succeeded);
        var confirmation = await users.GenerateEmailConfirmationTokenAsync(user);
        var recovery = await users.GeneratePasswordResetTokenAsync(user);
        using var expired = factory.WithWebHostBuilder(b=>b.ConfigureServices(s =>
        {
            s.PostConfigure<DataProtectionTokenProviderOptions>(o => o.TokenLifespan = TimeSpan.Zero);
            s.PostConfigure<RecoveryOptions>(o=>o.TokenLifespan = TimeSpan.Zero);
        }));
        using var other = expired.Services.CreateScope();
        var manager = other.ServiceProvider.GetRequiredService<UserManager<Usuario>>();
        Assert.Equal(TimeSpan.FromMinutes(30),scope.ServiceProvider.GetRequiredService<IOptions<RecoveryOptions>>().Value.TokenLifespan);
        confirmation = await manager.GenerateEmailConfirmationTokenAsync(user);
        recovery = await manager.GeneratePasswordResetTokenAsync(user);
        await Task.Delay(10);
        Assert.False((await manager.ConfirmEmailAsync(user,confirmation)).Succeeded);
        Assert.False((await manager.ResetPasswordAsync(user,recovery,Guid.NewGuid().ToString())).Succeeded);
    }
}
