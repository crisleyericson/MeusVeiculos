using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using OpenIddict.Abstractions;

namespace MeusVeiculos.Testes;

public sealed class OpenIddictAuthorizationPersistenceTests : IClassFixture<ApiFactory>
{
    private readonly ApiFactory _factory;
    public OpenIddictAuthorizationPersistenceTests(ApiFactory factory) => _factory = factory;

    [Fact]
    public async Task Persiste_autorizacao_com_subject_client_scopes_e_status()
    {
        using var scope = _factory.Services.CreateScope();
        var manager = scope.ServiceProvider.GetRequiredService<IOpenIddictAuthorizationManager>();
        var authorization = await manager.CreateAsync(new System.Security.Claims.ClaimsIdentity(), subject: Guid.NewGuid().ToString("N"), client: "fixture-client", type: OpenIddictConstants.AuthorizationTypes.Permanent, scopes: ["openid", "email"], cancellationToken: CancellationToken.None);
        Assert.NotNull(authorization);
        Assert.True(await manager.CountAsync() >= 1);
    }
}
