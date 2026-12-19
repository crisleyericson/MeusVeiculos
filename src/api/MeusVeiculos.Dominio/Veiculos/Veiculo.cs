namespace MeusVeiculos.Dominio.Veiculos;

public sealed class Veiculo
{
    private Veiculo() { }

    public Veiculo(Guid proprietarioId, string placa, string modelo, bool principal, Guid? idOffline = null)
    {
        if (proprietarioId == Guid.Empty || idOffline == Guid.Empty) throw new ArgumentException();
        Id = Guid.CreateVersion7();
        IdOffline = idOffline;
        ProprietarioId = proprietarioId;
        Editar(placa, modelo);
        Principal = principal;
        Ativo = true;
    }

    public Guid Id { get; private set; }
    public Guid? IdOffline { get; private set; }
    public Guid ProprietarioId { get; private set; }
    public string Placa { get; private set; } = string.Empty;
    public string Modelo { get; private set; } = string.Empty;
    public bool Principal { get; private set; }
    public bool Ativo { get; private set; }
    public long Versao { get; private set; }

    public void Editar(string placa, string modelo)
    {
        if (string.IsNullOrWhiteSpace(placa) || string.IsNullOrWhiteSpace(modelo) ||
            placa.Length > 10 || modelo.Length > 120 || modelo.Any(char.IsControl)) throw new ArgumentException();
        var normalizada = placa.Trim().Replace("-", "").ToUpperInvariant();
        if (normalizada.Length == 0 || !normalizada.All(char.IsAsciiLetterOrDigit)) throw new ArgumentException();
        Placa = normalizada;
        Modelo = modelo.Trim();
        Versao++;
    }

    public void Inativar() { Ativo = Principal = false; Versao++; }
    public void Recuperar() { Ativo = true; Versao++; }
    public void DefinirPrincipal(bool principal)
    {
        if (principal && !Ativo) throw new ArgumentException();
        Principal = principal;
        Versao++;
    }
}
