using MeusVeiculos.Contratos.Veiculos;
using System.Text.Json;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

public class SecurityContractRegressionTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Limites_validacao_e_rollback_preservam_principal()
    {
        var flow = new Flow(factory);
        await flow.Create();
        var (api, _) = await flow.Login();
        var original = new CriarVeiculoRequest("ABC1234", new string('a', 120), true, Guid.NewGuid());
        var created = await api.PostAsJsonAsync("/v1/veiculos", original);
        Assert.Equal(Created, created.StatusCode);
        var vehicle = (await created.Content.ReadFromJsonAsync<VeiculoResponse>())!;

        foreach (var invalid in new[] {
            original with { Placa = new string('A', 11), IdOffline = Guid.NewGuid() },
            original with { Modelo = new string('a', 121), IdOffline = Guid.NewGuid() },
            original with { Modelo = "a\nb", IdOffline = Guid.NewGuid() },
            original with { IdOffline = Guid.Empty }
        })
            Assert.Equal(BadRequest, (await api.PostAsJsonAsync("/v1/veiculos", invalid)).StatusCode);

        // A duplicate plate fails after clearing the previous principal inside the transaction.
        Assert.Equal(Conflict, (await api.PostAsJsonAsync("/v1/veiculos", original with { IdOffline = Guid.NewGuid() })).StatusCode);
        var remaining = (await api.GetFromJsonAsync<VeiculoResponse[]>("/v1/veiculos"))!;
        Assert.Single(remaining);
        Assert.Equal(vehicle, remaining[0]);
        Assert.True(remaining[0].Principal);
    }

    [Fact]
    public async Task Auditoria_nao_contem_credenciais_e_acesso_anonimo_e_negado()
    {
        var flow = new Flow(factory);
        await flow.Create();
        var (api, refresh) = await flow.Login();
        var access = api.DefaultRequestHeaders.Authorization!.Parameter!;
        Assert.Equal(Unauthorized, (await factory.CreateClient().GetAsync("/v1/veiculos")).StatusCode);
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        var events = await db.Eventos.AsNoTracking().ToListAsync();
        Assert.Contains(events, e => e.Tipo == "acesso" && e.Resultado == "negado");
        var audit = JsonSerializer.Serialize(events);
        foreach (var secret in new[] { flow.Email, flow.Password, access, refresh, ApiFactory.Connection })
            Assert.DoesNotContain(secret, audit, StringComparison.Ordinal);
    }
}
