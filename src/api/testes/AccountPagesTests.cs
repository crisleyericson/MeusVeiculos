using System.Net;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Hosting;
using static System.Net.HttpStatusCode;

namespace MeusVeiculos.Testes;

// Cota própria e alta: estes testes navegam mais que o limite padrão de identidade.
public sealed class AccountPagesFactory : ApiFactory
{
    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        base.ConfigureWebHost(builder);
        builder.UseSetting("Limites:identidade", "1000");
    }
}

public class AccountPagesTests(AccountPagesFactory factory) : IClassFixture<AccountPagesFactory>
{
    const string Retorno = "/connect/authorize?client_id=x";

    HttpClient Browser() => factory.CreateClient(new() { AllowAutoRedirect = false, BaseAddress = new("https://localhost") });

    static async Task<HttpResponseMessage> Submit(HttpClient browser, string url, Dictionary<string, string> fields)
    {
        var page = await browser.GetStringAsync(url);
        var csrf = Regex.Match(page, "name=\"__RequestVerificationToken\"[^>]*value=\"([^\"]+)\"");
        Assert.True(csrf.Success);
        fields["__RequestVerificationToken"] = WebUtility.HtmlDecode(csrf.Groups[1].Value);
        return await browser.PostAsync(url, new FormUrlEncodedContent(fields));
    }

    static string Text(string html) => WebUtility.HtmlDecode(html);

    [Fact]
    public async Task Paginas_usam_layout_e_link_de_retorno_apenas_local()
    {
        var browser = Browser();
        var login = Text(await browser.GetStringAsync("/Account/Login?ReturnUrl=" + Uri.EscapeDataString(Retorno)));
        Assert.Contains("lang=\"pt-BR\"", login);
        Assert.Contains("/Account/Recuperar?returnUrl=", login);
        Assert.DoesNotContain("Conexão protegida", login);

        foreach (var page in new[] { "/Account/Recuperar", "/Account/Redefinir" })
        {
            var local = Text(await browser.GetStringAsync(page + "?returnUrl=" + Uri.EscapeDataString(Retorno)));
            Assert.Contains($"href=\"{Retorno}\"", local);
            foreach (var bad in new[] { "https://evil.test/connect/authorize?a=1", "//evil.test", "/v1/sessoes" })
            {
                var html = await browser.GetStringAsync(page + "?returnUrl=" + Uri.EscapeDataString(bad));
                Assert.DoesNotContain("evil.test", html);
                Assert.DoesNotContain("href=\"/v1", html);
            }
        }
    }

    [Theory]
    [InlineData("/Account/Recuperar")]
    [InlineData("/Account/Redefinir")]
    public async Task Post_sem_antiforgery_e_rejeitado(string url)
    {
        var response = await Browser().PostAsync(url, new FormUrlEncodedContent(
            new Dictionary<string, string> { ["Email"] = "a@test.local" }));
        Assert.Equal(BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task Login_invalido_mostra_uma_mensagem_em_portugues()
    {
        var response = await Submit(Browser(), "/Account/Login?ReturnUrl=" + Uri.EscapeDataString(Retorno),
            new() { ["Email"] = "", ["Password"] = "" });
        var html = Text(await response.Content.ReadAsStringAsync());
        Assert.Equal(OK, response.StatusCode);
        Assert.Contains("Não foi possível entrar.", html);
        // Os atributos data-val-* do tag helper não são exibidos (não há validação por script).
        Assert.DoesNotContain("field is required", Regex.Replace(html, "data-val[a-z-]*=\"[^\"]*\"", ""));
    }

    [Fact]
    public async Task Recuperacao_web_nao_enumera_redefine_uma_vez_e_revoga_sessoes()
    {
        var flow = new Flow(factory);
        await flow.Create();
        var (api, refresh) = await flow.Login();
        var browser = Browser();

        var destinos = new List<string>();
        foreach (var email in new[] { flow.Email, $"ausente-{Guid.NewGuid():N}@test.local" })
        {
            var response = await Submit(browser, "/Account/Recuperar", new() { ["Email"] = email });
            Assert.Equal(Redirect, response.StatusCode);
            destinos.Add(response.Headers.Location!.ToString());
        }
        Assert.Equal(destinos[0], destinos[1]);

        var codigo = await Flow.Message(flow.Email, "Recuperação");
        var senha = "frase nova bem longa " + Guid.NewGuid();
        Dictionary<string, string> Dados(string nova) => new()
        {
            // Simula o código colado com quebra de linha.
            ["Email"] = flow.Email, ["Codigo"] = " " + codigo[..10] + "\r\n" + codigo[10..] + " ", ["Senha"] = nova
        };

        var fraca = await Submit(browser, "/Account/Redefinir", Dados("curta"));
        Assert.Equal(OK, fraca.StatusCode);
        Assert.Contains("Não foi possível redefinir.", Text(await fraca.Content.ReadAsStringAsync()));

        var ok = await Submit(browser, "/Account/Redefinir", Dados(senha));
        Assert.Equal(Redirect, ok.StatusCode);
        Assert.Contains("Senha redefinida.", Text(await browser.GetStringAsync(ok.Headers.Location)));

        var reuso = await Submit(browser, "/Account/Redefinir", Dados(senha + "2"));
        Assert.Equal(OK, reuso.StatusCode);
        Assert.Equal(BadRequest, (await flow.Refresh(refresh)).StatusCode);
        Assert.Equal(Unauthorized, (await api.GetAsync("/v1/sessoes")).StatusCode);
        await flow.Login(password: senha);
    }

    [Fact]
    public async Task Recursos_visuais_sao_publicos_e_nao_consomem_o_limite()
    {
        using var host = factory.WithWebHostBuilder(b => b.UseSetting("Limites:identidade", "1"));
        var client = host.CreateClient(new() { BaseAddress = new("https://localhost") });
        foreach (var file in new[] { "/conta.css", "/conta.js", "/manrope.ttf", "/estrada.webp" })
        {
            var response = await client.GetAsync(file);
            Assert.Equal(OK, response.StatusCode);
            Assert.Equal("public, max-age=86400", response.Headers.CacheControl!.ToString());
        }
        var page = await client.GetAsync("/Account/Recuperar");
        Assert.Equal(OK, page.StatusCode);
        Assert.True(page.Headers.CacheControl!.NoStore);
        Assert.Equal(TooManyRequests, (await client.GetAsync("/Account/Recuperar")).StatusCode);
    }

    [Fact]
    public async Task Erros_400_e_429_tem_pagina_para_navegador_e_corpo_vazio_para_api()
    {
        using var host = factory.WithWebHostBuilder(b => b.UseSetting("Limites:identidade", "3"));
        var client = host.CreateClient(new() { AllowAutoRedirect = false, BaseAddress = new("https://localhost") });
        async Task<(HttpStatusCode Status, string Body)> Get(string url, bool html)
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, url);
            if (html) request.Headers.Accept.ParseAdd("text/html");
            var response = await client.SendAsync(request);
            return (response.StatusCode, Text(await response.Content.ReadAsStringAsync()));
        }

        var invalida = await Get("/Account/Recuperar", html: true);
        Assert.Equal(BadRequest, invalida.Status);
        Assert.Contains("Não foi possível concluir", invalida.Body);
        Assert.Equal((BadRequest, ""), await Get("/Account/Recuperar", html: false));
        await Get("/Account/Recuperar", html: true);

        var limite = await Get("/Account/Recuperar", html: true);
        Assert.Equal(TooManyRequests, limite.Status);
        Assert.Contains("Muitas tentativas", limite.Body);
        Assert.Equal((TooManyRequests, ""), await Get("/Account/Recuperar", html: false));
    }
}
