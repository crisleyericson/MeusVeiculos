using MeusVeiculos.Dominio.Identidade;

namespace MeusVeiculos.Testes;

public sealed class SessionBehaviorTests
{
    [Fact]
    public void Sessao_exige_reautenticacao_ate_ser_reautenticada()
    {
        var agora = DateTimeOffset.UtcNow;
        var sessao = new Sessao(Guid.NewGuid(), "teste", agora);
        Assert.True(sessao.ExigeReautenticacao(agora, TimeSpan.FromMinutes(15)));
        sessao.Reautenticar(agora);
        Assert.False(sessao.ExigeReautenticacao(agora.AddMinutes(1), TimeSpan.FromMinutes(15)));
        sessao.Revogar(agora);
        Assert.NotNull(sessao.RevogadaEm);
    }
}
