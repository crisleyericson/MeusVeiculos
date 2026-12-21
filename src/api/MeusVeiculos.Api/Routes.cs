using System.Threading.Channels;
using MeusVeiculos.Contratos;
using MeusVeiculos.Infraestrutura.Identidade;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Abstractions;
using static OpenIddict.Abstractions.OpenIddictConstants;

public sealed class RecoveryQueue(Outbox outbox)
{
    public async Task<IResult> Schedule(Endereco request)
    {
        if (string.IsNullOrWhiteSpace(request.Email) || request.Email.Length > 256) return Results.BadRequest();
        await outbox.Enfileirar(request.Email, "__recuperacao__", null, TimeSpan.FromMinutes(30));
        return Results.Accepted();
    }
}

public static class Routes
{
    private const string LocalRedirect = "com.meusveiculos.local:/oauth2redirect";

    public static async Task Register(IServiceProvider services, string id, string redirect, bool development = false)
    {
        var apps = services.GetRequiredService<IOpenIddictApplicationManager>();
        if (await apps.FindByClientIdAsync(id) != null) return;
        var uri = new Uri(redirect);
        if ((uri.Scheme != "https" || uri.Fragment != "") && !(development && redirect == LocalRedirect)) throw new InvalidOperationException("Redirect inválido.");
        await apps.CreateAsync(new OpenIddictApplicationDescriptor
        {
            ClientId = id, ClientType = ClientTypes.Public, RedirectUris = { uri },
            Permissions = { Permissions.Endpoints.Authorization, Permissions.Endpoints.Token,
                Permissions.GrantTypes.AuthorizationCode, Permissions.GrantTypes.RefreshToken, Permissions.ResponseTypes.Code }
        });
    }

    public static void Map(WebApplication app)
    {
        var v = app.MapGroup("/v1");
        Garage.Map(v);
        v.MapPost("/convites", (Endereco input, Accounts a, Current c) => a.Invite(input,c)).Produces<ConviteDto>();
        v.MapDelete("/convites/{id:guid}", (Guid id, Accounts a, Current c) => a.Cancel(id,c));
        v.MapPost("/convites/aceitar", (Aceite input, Accounts a) => a.Accept(input)).AllowAnonymous();
        v.MapPost("/conta/confirmar", (Confirmacao input, Accounts a) => a.Confirm(input)).AllowAnonymous();
        v.MapPost("/conta/recuperar", (Endereco input, RecoveryQueue q) => q.Schedule(input)).AllowAnonymous();
        v.MapPost("/conta/redefinir", (Aceite input, Accounts a) => a.Reset(input)).AllowAnonymous();
        v.MapPost("/conta/senha", (Troca input, Accounts a, Current c) => a.Change(input,c)).RequireAuthorization("recente");
        v.MapGet("/conta/perfil", async (Current c, MeusVeiculosDbContext db) =>
        {
            var perfil = await db.Users.AsNoTracking()
                .Where(user => user.Id == c.Owner)
                .Select(user => new PerfilDto(user.Id, user.Email!, user.EmailConfirmed))
                .SingleOrDefaultAsync();
            return perfil is null ? Results.Unauthorized() : Results.Ok(perfil);
        }).Produces<PerfilDto>().Produces(StatusCodes.Status401Unauthorized);
        v.MapGet("/conta/pendencias/{conta:guid}/acesso", (Guid conta, Current c) =>
            conta == c.Owner ? Results.NoContent() : Results.NotFound()).RequireAuthorization("recente");
        v.MapGet("/sessoes", async (Current c, SessionStore store) => await store.DoUsuario(c.Owner)
            .Select(s => new SessaoDto(s.Id,s.Dispositivo,s.CriadaEm,s.RevogadaEm,s.Id == c.Id)).ToListAsync());
        v.MapDelete("/sessoes/{id:guid}", (Guid id, Current c, SessionStore store, MeusVeiculosDbContext db, Audit audit)
            => Revoke(id,c,store,db,audit));
        v.MapPost("/sessoes/revogar-todas", (Current c, SessionStore store, MeusVeiculosDbContext db, Audit audit)
            => Revoke(null,c,store,db,audit)).RequireAuthorization("recente");
    }

    static async Task<IResult> Revoke(Guid? id, Current c, SessionStore store, MeusVeiculosDbContext db, Audit audit)
    {
        await using var tx = await db.Database.BeginTransactionAsync();
        if (id != null && !await store.DoUsuario(c.Owner).AnyAsync(s => s.Id == id)) return Results.NotFound();
        await store.Revogar(c.Owner, id);
        await audit.Write(id == null ? "revogar.todas" : "revogar", "ok", c.Id);
        await tx.CommitAsync();
        return Results.NoContent();
    }
}
