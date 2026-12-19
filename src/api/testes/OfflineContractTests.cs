using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

// A proteção local e a sincronização serão verificadas na fase própria do cliente.
public class OfflineContractTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Recuperacao_de_pendencias_exige_identidade_original_e_autenticacao_recente()
    {
        var original = new Flow(factory);
        var outra = new Flow(factory);
        await original.Create();
        await outra.Create();
        var (apiOriginal, _) = await original.Login();
        var (apiOutra, _) = await outra.Login();
        var path = $"/v1/conta/pendencias/{original.Owner}/acesso";

        Assert.Equal(Unauthorized, (await factory.CreateClient().GetAsync(path)).StatusCode);
        Assert.Equal(NotFound, (await apiOutra.GetAsync(path)).StatusCode);
        Assert.Equal(NoContent, (await apiOriginal.GetAsync(path)).StatusCode);
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        await db.Sessoes.Where(s => s.UsuarioId == original.Owner).ExecuteUpdateAsync(s =>
            s.SetProperty(x => x.ReautenticadaEm, DateTimeOffset.UtcNow.AddMinutes(-16)));
        Assert.Equal(Forbidden, (await apiOriginal.GetAsync(path)).StatusCode);
    }
}
