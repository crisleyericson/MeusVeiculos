using MeusVeiculos.Dominio.Identidade;

namespace MeusVeiculos.Testes;

public sealed class RefreshTokenTests
{
    [Fact]
    public void Janela_deslizante_nao_reinicia_limite_absoluto()
    {
        var now = DateTimeOffset.UtcNow;
        var session = new Sessao(Guid.NewGuid(), "teste", now) { ValidaAte = now.AddDays(30) };
        Assert.True(session.Ativa(now.AddDays(29)));
        Assert.False(session.Ativa(now.AddDays(30)));
        session.ValidaAte = now.AddDays(110);
        Assert.True(session.Ativa(now.AddDays(90).AddTicks(-1)));
        Assert.False(session.Ativa(now.AddDays(90)));
        Assert.False(session.Ativa(now.AddDays(91)));
        session.Revogar(now);
        Assert.False(session.Ativa(now.AddMinutes(1)));
    }
}
