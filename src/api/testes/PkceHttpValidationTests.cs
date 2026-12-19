using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;

namespace MeusVeiculos.Testes;

public sealed class PkceHttpValidationTests : IClassFixture<ApiFactory>
{
    private readonly HttpClient _client;
    public PkceHttpValidationTests(ApiFactory factory) => _client = factory.CreateClient();

    [Fact]
    public async Task Authorization_desconhecida_nao_emite_codigo()
    {
        var response = await _client.GetAsync("/connect/authorize?client_id=unknown&redirect_uri=https%3A%2F%2Finvalid.example%2Fcallback&response_type=code&code_challenge=x&code_challenge_method=S256&state=s");
        Assert.NotEqual(HttpStatusCode.Found, response.StatusCode);
    }

    [Fact]
    public async Task Troca_de_codigo_inexistente_retorna_erro()
    {
        using var form = new FormUrlEncodedContent(new Dictionary<string, string> { ["grant_type"] = "authorization_code", ["code"] = "unknown", ["code_verifier"] = "invalid" });
        var response = await _client.PostAsync("/connect/token", form);
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }
}
