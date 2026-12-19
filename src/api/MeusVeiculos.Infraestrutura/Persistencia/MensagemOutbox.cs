namespace MeusVeiculos.Infraestrutura.Persistencia;

public sealed class MensagemOutbox
{
    public Guid Id { get; set; } = Guid.CreateVersion7();
    public string Conteudo { get; set; } = "";
    public DateTimeOffset CriadaEm { get; set; }
    public DateTimeOffset ExpiraEm { get; set; }
    public DateTimeOffset ProximaTentativa { get; set; }
    public DateTimeOffset? FinalizadaEm { get; set; }
    public int Tentativas { get; set; }
    public string Estado { get; set; } = "Pendente";
}
