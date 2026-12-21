using Microsoft.AspNetCore.Mvc.Testing;
using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.WebUtilities;
using OpenIddict.Abstractions;

namespace MeusVeiculos.Testes;

public sealed class OpenIddictAuthorizationPositiveTests : IClassFixture<ApiFactory>
{
    private readonly HttpClient _client;
    private readonly ApiFactory _factory;
    public OpenIddictAuthorizationPositiveTests(ApiFactory factory)
    {
        _factory = factory;
        _client = factory.CreateClient(new WebApplicationFactoryClientOptions { AllowAutoRedirect = false, BaseAddress = new Uri("https://localhost") });
    }

    private const string LocalRedirect = "com.meusveiculos.local:/oauth2redirect";

    [Theory]
    [InlineData(false, LocalRedirect)]
    [InlineData(true, "com.meusveiculos.local:/outro")]
    [InlineData(true, "outro.app:/oauth2redirect")]
    [InlineData(true, "http://localhost/callback")]
    public async Task Registro_de_cliente_so_aceita_esquema_privado_exato_em_development(bool development, string redirect)
    {
        using var scope = _factory.Services.CreateScope();
        await Assert.ThrowsAsync<InvalidOperationException>(() => Routes.Register(
            scope.ServiceProvider, "recusa-" + Guid.NewGuid().ToString("N"), redirect, development));
    }

    [Theory]
    [InlineData(false, "https://localhost.test/callback")]
    [InlineData(true, "https://localhost.test/callback")]
    [InlineData(false, LocalRedirect)]
    [InlineData(true, LocalRedirect)]
    public async Task Login_e_pkce_validam_verifier_de_codigo_valido(bool verifierIncorreto, string redirect)
    {
        var email = $"pkce-{Guid.NewGuid():N}@test.local";
        const string password = "Senha de teste longa 123!";
        var clientId = "pkce-" + Guid.NewGuid().ToString("N");
        using (var scope = _factory.Services.CreateScope())
        {
            var users = scope.ServiceProvider.GetRequiredService<UserManager<Usuario>>();
            var created = await users.CreateAsync(new Usuario { UserName = email, Email = email, EmailConfirmed = true }, password);
            Assert.True(created.Succeeded, string.Join(", ", created.Errors.Select(e => e.Description)));
            var apps = scope.ServiceProvider.GetRequiredService<IOpenIddictApplicationManager>();
            await apps.CreateAsync(new OpenIddictApplicationDescriptor
            {
                ClientId = clientId, ClientType = OpenIddictConstants.ClientTypes.Public,
                ConsentType = OpenIddictConstants.ConsentTypes.Implicit,
                RedirectUris = { new Uri(redirect) },
                Permissions = { OpenIddictConstants.Permissions.Endpoints.Authorization, OpenIddictConstants.Permissions.Endpoints.Token, OpenIddictConstants.Permissions.GrantTypes.AuthorizationCode, OpenIddictConstants.Permissions.GrantTypes.RefreshToken, OpenIddictConstants.Permissions.ResponseTypes.Code }
            });
        }
        var verifier = WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        var challenge = WebEncoders.Base64UrlEncode(SHA256.HashData(Encoding.ASCII.GetBytes(verifier)));
        var state = WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        var authorize = QueryHelpers.AddQueryString("/connect/authorize", new Dictionary<string, string?> {
            ["client_id"] = clientId, ["redirect_uri"] = redirect, ["response_type"] = "code",
            ["scope"] = "openid offline_access", ["code_challenge"] = challenge,
            ["code_challenge_method"] = "S256", ["nonce"] = verifier.Substring(0, 12), ["state"] = state
        });
        var response = await _client.GetAsync(authorize);
        Assert.True(response.StatusCode == HttpStatusCode.Redirect, $"authorize: {response.StatusCode} {await response.Content.ReadAsStringAsync()}");
        var loginUrl = response.Headers.Location!.ToString();
        response = await _client.GetAsync(loginUrl);
        var html = await response.Content.ReadAsStringAsync();
        Assert.True(response.IsSuccessStatusCode, $"login: {response.StatusCode} {html}");
        var match = Regex.Match(html, "name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"");
        Assert.True(match.Success, html);
        response = await _client.PostAsync(loginUrl, new FormUrlEncodedContent(new Dictionary<string, string> {
            ["Email"] = email, ["Password"] = password, ["__RequestVerificationToken"] = WebUtility.HtmlDecode(match.Groups[1].Value)
        }));
        Assert.True(response.StatusCode == HttpStatusCode.Redirect, $"login POST: {response.StatusCode} {await response.Content.ReadAsStringAsync()}");
        response = await _client.GetAsync(response.Headers.Location!);
        Assert.True(response.StatusCode == HttpStatusCode.Redirect, $"authorize autenticado: {response.StatusCode} {await response.Content.ReadAsStringAsync()}");
        var callback = response.Headers.Location!;
        var query = QueryHelpers.ParseQuery(callback.Query);
        Assert.StartsWith(redirect + "?", callback.OriginalString);
        Assert.Equal(state, query["state"].ToString());
        Assert.False(string.IsNullOrEmpty(query["code"]));
        response = await _client.PostAsync("/connect/token", new FormUrlEncodedContent(new Dictionary<string, string> {
            ["grant_type"] = "authorization_code", ["client_id"] = clientId, ["redirect_uri"] = redirect,
            ["code"] = query["code"].ToString(), ["code_verifier"] = verifierIncorreto ? WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32)) : verifier
        }));
        var tokenBody = await response.Content.ReadAsStringAsync();
        if (verifierIncorreto)
        {
            Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
            using var error = JsonDocument.Parse(tokenBody);
            Assert.Equal("invalid_grant", error.RootElement.GetProperty("error").GetString());
            Assert.False(error.RootElement.TryGetProperty("access_token", out _));
            return;
        }
        Assert.True(response.IsSuccessStatusCode, $"token: {response.StatusCode} {tokenBody}");
        using var json = JsonDocument.Parse(tokenBody);
        var accessToken = json.RootElement.GetProperty("access_token").GetString();
        var refreshToken = json.RootElement.GetProperty("refresh_token").GetString();
        Assert.False(string.IsNullOrEmpty(refreshToken));
        using var resource = new HttpRequestMessage(HttpMethod.Get, "/v1/sessoes");
        resource.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
        response = await _client.SendAsync(resource);
        Assert.True(response.IsSuccessStatusCode, $"recurso: {response.StatusCode} {await response.Content.ReadAsStringAsync()}");
        response = await _client.PostAsync("/connect/token", new FormUrlEncodedContent(new Dictionary<string, string> {
            ["grant_type"] = "refresh_token", ["client_id"] = clientId, ["refresh_token"] = refreshToken!
        }));
        var refreshBody = await response.Content.ReadAsStringAsync();
        Assert.True(response.IsSuccessStatusCode, $"refresh: {response.StatusCode} {refreshBody}");
        using var refreshed = JsonDocument.Parse(refreshBody);
        var rotatedToken = refreshed.RootElement.GetProperty("refresh_token").GetString();
        Assert.NotEqual(refreshToken, rotatedToken);
        response = await _client.PostAsync("/connect/token", new FormUrlEncodedContent(new Dictionary<string, string> {
            ["grant_type"] = "refresh_token", ["client_id"] = clientId, ["refresh_token"] = refreshToken!
        }));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        response = await _client.PostAsync("/connect/token", new FormUrlEncodedContent(new Dictionary<string, string> {
            ["grant_type"] = "refresh_token", ["client_id"] = clientId, ["refresh_token"] = rotatedToken!
        }));
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task Code_inexistente_com_verifier_incorreto_e_rejeitado()
    {
        using var form = new FormUrlEncodedContent(new Dictionary<string, string> { ["grant_type"] = "authorization_code", ["code"] = "unknown", ["code_verifier"] = "wrong" });
        var response = await _client.PostAsync("/connect/token", form);
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task Authorization_de_cliente_nao_autenticado_nao_emite_code()
    {
        var response = await _client.GetAsync("/connect/authorize?client_id=fixture-client&redirect_uri=https%3A%2F%2Flocalhost.test%2Fcallback&response_type=code&code_challenge=challenge&code_challenge_method=S256&state=state&nonce=nonce");
        Assert.NotEqual(HttpStatusCode.Found, response.StatusCode);
    }
}
