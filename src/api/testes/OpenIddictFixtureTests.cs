using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using OpenIddict.Abstractions;

namespace MeusVeiculos.Testes;

public sealed class OpenIddictFixtureTests : IClassFixture<ApiFactory>
{
    private readonly ApiFactory _factory;
    public OpenIddictFixtureTests(ApiFactory factory) => _factory = factory;

    [Fact]
    public async Task Fixture_cria_usuario_e_cliente_publico_com_redirect()
    {
        using var scope = _factory.Services.CreateScope();
        var users = scope.ServiceProvider.GetRequiredService<UserManager<Usuario>>();
        var email = $"fixture-{Guid.NewGuid():N}@test.local";
        var created = await users.CreateAsync(new Usuario { UserName = email, Email = email, EmailConfirmed = true }, "Senha de teste longa 123!");
        Assert.True(created.Succeeded);
        var manager = scope.ServiceProvider.GetRequiredService<IOpenIddictApplicationManager>();
        var clientId = "client-" + Guid.NewGuid().ToString("N");
        await manager.CreateAsync(new OpenIddictApplicationDescriptor { ClientId = clientId, ClientType = OpenIddictConstants.ClientTypes.Public, RedirectUris = { new Uri("https://localhost.test/callback") }, Permissions = { OpenIddictConstants.Permissions.Endpoints.Authorization, OpenIddictConstants.Permissions.Endpoints.Token, OpenIddictConstants.Permissions.GrantTypes.AuthorizationCode, OpenIddictConstants.Permissions.ResponseTypes.Code } });
        Assert.NotNull(await manager.FindByClientIdAsync(clientId));
    }
}
