using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.Logging;
using System.Net;

namespace MeusVeiculos.Testes;

public sealed class HttpAuthorizationTests : IClassFixture<ApiFactory>
{
    private readonly HttpClient _client;
    public HttpAuthorizationTests(ApiFactory factory) =>
        _client = factory.WithWebHostBuilder(builder => builder.ConfigureLogging(logging => logging.AddConsole()).UseSetting("ConnectionStrings:DefaultConnection", ApiFactory.Connection)).CreateClient();

    [Fact]
    public async Task Revogar_todas_sem_bearer_retorna_401() =>
        Assert.Equal(HttpStatusCode.Unauthorized, (await _client.PostAsync("/v1/sessoes/revogar-todas", null)).StatusCode);

    [Fact]
    public async Task Refresh_concorrente_invalido_e_rejeitado()
    {
        var respostas = await Task.WhenAll(Enumerable.Range(0, 2).Select(async _ =>
        {
            using var content = new FormUrlEncodedContent(new Dictionary<string, string> { ["grant_type"] = "refresh_token", ["refresh_token"] = "inexistente" });
            return await _client.PostAsync("/connect/token", content);
        }));
        Assert.All(respostas, x => Assert.Equal(HttpStatusCode.BadRequest, x.StatusCode));
    }
}
