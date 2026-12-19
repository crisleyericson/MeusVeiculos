using Microsoft.AspNetCore.Identity;

namespace MeusVeiculos.Infraestrutura.Identidade;

public sealed class Usuario : IdentityUser<Guid>
{
    public Usuario() => Id = Guid.CreateVersion7();
    public DateTimeOffset CriadoEm { get; set; } = DateTimeOffset.UtcNow;
}
