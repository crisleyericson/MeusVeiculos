using MeusVeiculos.Dominio.Identidade;

namespace MeusVeiculos.Aplicacao.Identidade;

public sealed class SessionService
{
    public bool PodeOperarSensivel(Sessao sessao, DateTimeOffset agora) => !sessao.ExigeReautenticacao(agora, TimeSpan.FromMinutes(15));
    public void RevogarGlobal(IEnumerable<Sessao> sessoes, DateTimeOffset agora)
    {
        foreach (var sessao in sessoes) sessao.Revogar(agora);
    }
}
