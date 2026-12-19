using System.Security.Cryptography;
using System.Text;

namespace MeusVeiculos.Infraestrutura.Identidade;

public sealed class Convite
{
    public Guid Id { get; init; } = Guid.CreateVersion7();
    public required string Email { get; init; }
    public required string Hash { get; init; }
    public DateTimeOffset Expira { get; init; }
    public DateTimeOffset? Encerrado { get; set; }
    public static string Digest(string value) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value)));
}

public sealed class Evento
{
    public Guid Id { get; init; } = Guid.CreateVersion7();
    public required string Tipo { get; init; }
    public required string Resultado { get; init; }
    public required string Correlacao { get; init; }
    public string? Contexto { get; init; }
    public DateTimeOffset Instante { get; init; }
}
