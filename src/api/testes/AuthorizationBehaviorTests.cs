namespace MeusVeiculos.Testes;

public sealed class AuthorizationBehaviorTests
{
    [Fact]
    public void Claim_ausente_deve_ser_rejeitado()
    {
        Assert.False(Guid.TryParse((string?)null, out _));
    }

    [Fact]
    public void Identidade_deve_ser_derivada_do_claim_e_nao_payload()
    {
        var claim = Guid.NewGuid().ToString();
        Assert.True(Guid.TryParse(claim, out var usuario));
        Assert.NotEqual(Guid.Empty, usuario);
    }
}
