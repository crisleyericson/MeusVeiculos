using MeusVeiculos.Dominio.Identidade;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Abstractions;

namespace MeusVeiculos.Infraestrutura.Identidade;

public sealed class SessionStore(MeusVeiculosDbContext db, IOpenIddictAuthorizationManager authorizations,
    IOpenIddictTokenManager tokens, TimeProvider clock)
{
    public IQueryable<Sessao> DoUsuario(Guid owner) => db.Sessoes.Where(s => s.UsuarioId == owner);
    public Task Bloquear(Guid owner) =>
        db.Database.ExecuteSqlInterpolatedAsync($"SELECT 1 FROM \"AspNetUsers\" WHERE \"Id\" = {owner} FOR UPDATE");

    public async Task Revogar(Guid owner, Guid? id = null)
    {
        await Bloquear(owner);
        var sessions = await DoUsuario(owner).Where(s => s.RevogadaEm == null && (id == null || s.Id == id)).ToListAsync();
        foreach (var session in sessions)
        {
            session.Revogar(clock.GetUtcNow());
            if (session.Autorizacao is not { } key) continue;
            if (await authorizations.FindByIdAsync(key) is { } auth)
                await authorizations.TryRevokeAsync(auth);
            await tokens.RevokeByAuthorizationIdAsync(key);
        }
        await db.SaveChangesAsync();
    }
}
