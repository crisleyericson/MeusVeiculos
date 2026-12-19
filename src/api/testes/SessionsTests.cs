using MeusVeiculos.Contratos;
using System.Net;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

public class SessionsTests : IDisposable
{
    readonly ApiFactory factory = new();
    public void Dispose() => factory.Dispose();
    [Fact]
    public async Task Concorrencia_real_revoga_so_a_familia_e_notifica()
    {
        var f = new Flow(factory);
        await f.Create();
        var (a,refresh) = await f.Login();
        var (b,other) = await f.Login();
        var results = await Task.WhenAll(f.Refresh(refresh),f.Refresh(refresh));
        Assert.Single(results, r => r.StatusCode == BadRequest);
        var next = await Flow.Next(Assert.Single(results,r => r.StatusCode == OK));
        Assert.NotEqual(refresh,next);
        Assert.Equal(BadRequest,(await f.Refresh(next)).StatusCode);
        Assert.Equal(Unauthorized,(await a.GetAsync("/v1/sessoes")).StatusCode);
        Assert.Equal(OK,(await b.GetAsync("/v1/sessoes")).StatusCode);
        Assert.Equal(OK,(await f.Refresh(other)).StatusCode);
        Assert.NotEmpty(await Flow.Message(f.Email,"Sessão revogada por reutilização de credencial"));
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        Assert.True(await db.Eventos.AnyAsync(x => x.Tipo == "refresh.reuso"));
    }

    [Fact]
    public async Task Limite_absoluto_restringe_renovacoes_e_nao_reinicia()
    {
        var f = new Flow(factory);
        await f.Create();
        var (api, token) = await f.Login();
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        var query = db.Sessoes.Where(s => s.UsuarioId == f.Owner);
        var start = DateTimeOffset.UtcNow.AddDays(-89);
        await query.ExecuteUpdateAsync(s => s.SetProperty(x => x.CriadaEm,start));
        var rotated = await Flow.Next(await f.Refresh(token));
        var last = await Flow.Next(await f.Refresh(rotated));
        var session = await query.AsNoTracking().SingleAsync();
        Assert.Equal(session.Limite,session.ValidaAte);
        Assert.InRange((session.CriadaEm-start).Duration(), TimeSpan.Zero,TimeSpan.FromMilliseconds(1));
        await query.ExecuteUpdateAsync(s => s.SetProperty(x => x.CriadaEm,DateTimeOffset.UtcNow.AddDays(-90)));
        Assert.Equal(BadRequest,(await f.Refresh(last)).StatusCode);
        Assert.False((await api.GetAsync("/v1/sessoes")).IsSuccessStatusCode);
    }

    [Fact]
    public async Task Revogar_individual_global_e_exigir_login_recente()
    {
        var f = new Flow(factory);
        await f.Create();
        var (a,first) = await f.Login();
        var (b,second) = await f.Login();
        var list = await a.GetFromJsonAsync<SessaoDto[]>("/v1/sessoes");
        var id = Assert.Single(list!,s => !s.Atual).Id;
        Assert.Equal(NoContent,(await a.DeleteAsync("/v1/sessoes/"+id)).StatusCode);
        Assert.Equal(BadRequest,(await f.Refresh(second)).StatusCode);
        Assert.Equal(Unauthorized,(await b.GetAsync("/v1/sessoes")).StatusCode);
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        await db.Sessoes.Where(x => x.UsuarioId == f.Owner).ExecuteUpdateAsync(s =>
            s.SetProperty(x => x.ReautenticadaEm,DateTimeOffset.UtcNow.AddMinutes(-16)));
        Assert.Equal(Forbidden,(await a.PostAsync("/v1/sessoes/revogar-todas",null)).StatusCode);
        Assert.Equal(Forbidden,(await a.PostAsJsonAsync("/v1/conta/senha",new Troca(f.Password,f.Password))).StatusCode);
        var path = $"/v1/conta/pendencias/{f.Owner}/acesso";
        Assert.Equal(Forbidden,(await a.GetAsync(path)).StatusCode);
        var (recent,third) = await f.Login();
        Assert.Equal(NoContent,(await recent.GetAsync(path)).StatusCode);
        Assert.Equal(NoContent,(await recent.PostAsync("/v1/sessoes/revogar-todas",null)).StatusCode);
        Assert.Equal(BadRequest,(await f.Refresh(first)).StatusCode);
        Assert.Equal(BadRequest,(await f.Refresh(third)).StatusCode);
        Assert.Equal(Unauthorized,(await a.GetAsync("/v1/sessoes")).StatusCode);
    }

    [Fact]
    public async Task Cliente_registrado_exige_pkce_e_verifier_correto()
    {
        var f = new Flow(factory);
        await f.Create();
        await f.Login(wrong:true);
        var client = factory.CreateClient(new() { AllowAutoRedirect = false, BaseAddress = new("https://localhost") });
        var url = $"/connect/authorize?response_type=code&client_id={f.Client}&redirect_uri=https%3A%2F%2Flocalhost.test%2Fcallback&state=s&nonce=n";
        foreach (var suffix in new[]{"","&code_challenge_method=plain&code_challenge="+new string('x',43)})
        {
            var response = await client.GetAsync(url+suffix);
            Assert.True(response.StatusCode == BadRequest || response.Headers.Location!.Query.Contains("error="));
        }
    }
}
