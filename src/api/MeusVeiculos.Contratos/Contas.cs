namespace MeusVeiculos.Contratos;

public sealed record Endereco(string Email);
public sealed record Aceite(string Email, string Token, string Senha);
public sealed record Confirmacao(string Email, string Token);
public sealed record Troca(string SenhaAtual, string NovaSenha);
public sealed record PerfilDto(Guid Id, string Email, bool EmailConfirmado);
public sealed record SessaoDto(Guid Id, string Dispositivo, DateTimeOffset CriadaEm, DateTimeOffset? RevogadaEm, bool Atual);
public sealed record ConviteDto(Guid Id, DateTimeOffset Expira);
