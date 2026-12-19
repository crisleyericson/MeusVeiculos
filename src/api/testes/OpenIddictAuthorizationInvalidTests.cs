using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;

namespace MeusVeiculos.Testes;

public sealed class OpenIddictAuthorizationInvalidTests : IClassFixture<ApiFactory>
{
    private readonly HttpClient _client;
    public OpenIddictAuthorizationInvalidTests(ApiFactory factory) => _client = factory.CreateClient();

    [Fact]
    public async Task Authorization_sem_pkce_nao_emite_codigo()
    {
        var response = await _client.GetAsync("/connect/authorize?client_id=unknown&redirect_uri=https%3A%2F%2Finvalid.example%2Fcallback&response_type=code&state=s");
        Assert.NotEqual(HttpStatusCode.Found, response.StatusCode);
    }

    [Fact]
    public async Task Authorization_redirect_nao_registrado_nao_emite_codigo()
    {
        var response = await _client.GetAsync("/connect/authorize?client_id=unknown&redirect_uri=https%3A%2F%2Fattacker.example%2Fcallback&response_type=code&code_challenge=bad&code_challenge_method=S256&state=s&nonce=n");
        Assert.NotEqual(HttpStatusCode.Found, response.StatusCode);
    }
}
