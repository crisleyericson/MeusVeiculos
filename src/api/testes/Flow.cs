using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.WebUtilities;

namespace MeusVeiculos.Testes;

public sealed class Flow(ApiFactory factory)
{
    public string Email { get; } = $"u{Guid.NewGuid():N}@test.local";
    public string Password { get; } = Guid.NewGuid().ToString();
    public string Client { get; } = Guid.NewGuid().ToString("N");
    public Guid Owner { get; private set; }
    const string Redirect = "https://localhost.test/callback";

    public async Task Create(bool admin = false)
    {
        using var scope = factory.Services.CreateScope();
        var sp = scope.ServiceProvider;
        await Routes.Register(sp, Client, Redirect);
        var users = sp.GetRequiredService<UserManager<Usuario>>();
        if (admin)
        {
            // Não usa Accounts.Bootstrap aqui: Bootstrap é idempotente por desenho (regra de
            // negócio do "primeiro administrador") e vira no-op se outro teste já criou um
            // administrador no mesmo banco. Este é apenas um helper de teste para obter um
            // usuário com a role "Administrador", então cria/garante isso diretamente e de
            // forma independente de qualquer outro administrador já existente.
            const string Admin = "Administrador";
            var roles = sp.GetRequiredService<RoleManager<IdentityRole<Guid>>>();
            if (!await roles.RoleExistsAsync(Admin))
                await roles.CreateAsync(new IdentityRole<Guid>(Admin) { Id = Guid.CreateVersion7() });
            var user = await users.FindByEmailAsync(Email);
            if (user is null)
            {
                user = new Usuario { UserName = Email, Email = Email, EmailConfirmed = true };
                Assert.True((await users.CreateAsync(user, Password)).Succeeded);
            }
            if (!await users.IsInRoleAsync(user, Admin))
                Assert.True((await users.AddToRoleAsync(user, Admin)).Succeeded);
        }
        else Assert.True((await users.CreateAsync(new Usuario { UserName = Email, Email = Email, EmailConfirmed = true }, Password)).Succeeded);
        Owner = (await users.FindByEmailAsync(Email))!.Id;
    }

    public async Task<(HttpClient Api,string Refresh)> Login(string? email = null, string? password = null, bool wrong = false)
    {
        var browser = factory.CreateClient(new() { AllowAutoRedirect = false, BaseAddress = new("https://localhost") });
        var verifier = WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        var auth = QueryHelpers.AddQueryString("/connect/authorize", new Dictionary<string,string?> {
            ["client_id"] = Client, ["redirect_uri"] = Redirect, ["response_type"] = "code",
            ["scope"] = "openid offline_access", ["state"] = Guid.NewGuid().ToString(), ["nonce"] = Guid.NewGuid().ToString(),
            ["device_name"] = "Teste", ["code_challenge_method"] = "S256",
            ["code_challenge"] = WebEncoders.Base64UrlEncode(SHA256.HashData(Encoding.ASCII.GetBytes(verifier)))
        });
        var login = (await browser.GetAsync(auth)).Headers.Location!;
        var page = await browser.GetStringAsync(login);
        var csrf = Regex.Match(page, "name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"").Groups[1].Value;
        var result = await browser.PostAsync(login, new FormUrlEncodedContent(new Dictionary<string,string>{
            ["Email"] = email ?? Email, ["Password"] = password ?? Password, ["__RequestVerificationToken"] = WebUtility.HtmlDecode(csrf)
        }));
        Assert.Equal(HttpStatusCode.Redirect, result.StatusCode);
        var callback = (await browser.GetAsync(result.Headers.Location)).Headers.Location!;
        var code = QueryHelpers.ParseQuery(callback.Query)["code"].ToString();
        Assert.NotEmpty(code);
        var response = await browser.PostAsync("/connect/token", new FormUrlEncodedContent(new Dictionary<string,string>{
            ["grant_type"]="authorization_code", ["client_id"]=Client, ["redirect_uri"]=Redirect, ["code"]=code,
            ["code_verifier"]=wrong ? new string('z',43) : verifier
        }));
        if (wrong)
        {
            Assert.Equal(HttpStatusCode.BadRequest,response.StatusCode);
            return (browser,"");
        }
        var body = await response.EnsureSuccessStatusCode().Content.ReadFromJsonAsync<JsonElement>();
        Assert.InRange(body.GetProperty("expires_in").GetInt32(), 598, 600);
        browser.DefaultRequestHeaders.Authorization = new("Bearer",body.GetProperty("access_token").GetString());
        return (browser,body.GetProperty("refresh_token").GetString()!);
    }

    public Task<HttpResponseMessage> Refresh(string token) => factory.CreateClient().PostAsync("/connect/token",
        new FormUrlEncodedContent(new Dictionary<string,string> {
            ["grant_type"]="refresh_token", ["client_id"]=Client, ["refresh_token"]=token
        }));

    public static async Task<string> Next(HttpResponseMessage response) =>
        (await response.EnsureSuccessStatusCode().Content.ReadFromJsonAsync<JsonElement>()).GetProperty("refresh_token").GetString()!;

    public static async Task<string> Message(string email, string subject)
    {
        using var client = new HttpClient { BaseAddress = new Uri(Environment.GetEnvironmentVariable("TEST_MAILPIT_URL") ?? $"http://127.0.0.1:{ApiFactory.MailPort}") };
        if (Environment.GetEnvironmentVariable("TEST_SECURE_SMTP") == "1")
            client.DefaultRequestHeaders.Authorization = new("Basic", Convert.ToBase64String(Encoding.UTF8.GetBytes(File.ReadAllText("/run/secrets/ui_auth").Trim())));
        for (int i=0;i<50;i++)
        {
            var json = await client.GetFromJsonAsync<JsonElement>("/api/v1/search?query=" + Uri.EscapeDataString("to:"+email));
            foreach (var msg in json.GetProperty("messages").EnumerateArray())
                if (msg.GetProperty("Subject").GetString() == subject)
                {
                    var detail = await client.GetFromJsonAsync<JsonElement>("/api/v1/message/"+msg.GetProperty("ID").GetString());
                    return detail.GetProperty("Text").GetString()!.Trim();
                }
            await Task.Delay(100);
        }
        throw new TimeoutException("Mensagem ausente no Mailpit.");
    }
}
