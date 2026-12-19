namespace MeusVeiculos.Dominio.Identidade;

public sealed class Sessao
{
    private Sessao() { }
    public Sessao(Guid usuarioId, string dispositivo, DateTimeOffset agora)
    {
        Id = Guid.CreateVersion7(); UsuarioId = usuarioId; Dispositivo = dispositivo; CriadaEm = agora;
    }
    public string? Autorizacao { get; init; }
    public DateTimeOffset? ValidaAte { get; set; }
    public DateTimeOffset Limite => CriadaEm.AddDays(90);
    public bool Ativa(DateTimeOffset agora) => RevogadaEm is null && agora >= CriadaEm && agora < ValidaAte && agora < Limite;
    public Guid Id { get; private set; }
    public Guid UsuarioId { get; private set; }
    public string Dispositivo { get; private set; } = "";
    public DateTimeOffset CriadaEm { get; private set; }
    public DateTimeOffset? RevogadaEm { get; private set; }
    public DateTimeOffset? ReautenticadaEm { get; private set; }
    public void Revogar(DateTimeOffset agora) => RevogadaEm = agora;
    public void Reautenticar(DateTimeOffset agora) => ReautenticadaEm = agora;
    public bool ExigeReautenticacao(DateTimeOffset agora, TimeSpan janela) => RevogadaEm != null || ReautenticadaEm is null || agora < ReautenticadaEm || agora - ReautenticadaEm > janela;
}
