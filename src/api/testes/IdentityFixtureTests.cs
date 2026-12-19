using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;

namespace MeusVeiculos.Testes;

public sealed class IdentityFixtureTests : IClassFixture<ApiFactory>
{
    private readonly ApiFactory _factory;
    public IdentityFixtureTests(ApiFactory factory) => _factory = factory;

    [Fact]
    public void Host_registra_UserManager_para_fixtures_reais()
    {
        using var scope = _factory.Services.CreateScope();
        Assert.NotNull(scope.ServiceProvider.GetRequiredService<UserManager<Usuario>>());
    }
}
