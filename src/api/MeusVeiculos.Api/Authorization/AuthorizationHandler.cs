using System.Security.Claims;
using MeusVeiculos.Dominio.Identidade;
using MeusVeiculos.Infraestrutura.Identidade;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.AspNetCore;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Abstractions;
using OpenIddict.Server.AspNetCore;
using static OpenIddict.Abstractions.OpenIddictConstants;

namespace MeusVeiculos.Api.Authorization;

public static class AuthorizationHandler
{
    const string Scheme = OpenIddictServerAspNetCoreDefaults.AuthenticationScheme;
    public const string Audience = "meusveiculos";
    public const string Session = "mv_session";

    public static async Task<IResult> HandleAsync(HttpContext context, SignInManager<Usuario> login,
        IOpenIddictApplicationManager apps, IOpenIddictAuthorizationManager authorizations,
        MeusVeiculosDbContext db, SessionStore store, TimeProvider clock)
    {
        var request = context.GetOpenIddictServerRequest()!;
        if (request.CodeChallengeMethod != "S256" || string.IsNullOrWhiteSpace(request.State)
            || string.IsNullOrWhiteSpace(request.Nonce)) return Results.BadRequest();

        // O cookie só conclui a tentativa interativa que o originou.
        var cookie = await context.AuthenticateAsync(IdentityConstants.ApplicationScheme);
        var url = context.Request.PathBase + context.Request.Path + context.Request.QueryString;
        if (cookie.Principal is null || cookie.Properties?.Items["flow"] != Convite.Digest(url)
            || !Guid.TryParse(cookie.Principal.FindFirstValue(ClaimTypes.NameIdentifier), out var owner))
            return Results.Challenge(new AuthenticationProperties { RedirectUri = url }, [IdentityConstants.ApplicationScheme]);

        await context.SignOutAsync(IdentityConstants.ApplicationScheme);
        await using var tx = await db.Database.BeginTransactionAsync();
        await store.Bloquear(owner);
        if (await login.ValidateSecurityStampAsync(cookie.Principal) is null) return Results.Unauthorized();

        var now = clock.GetUtcNow();
        var identity = new ClaimsIdentity(Scheme);
        identity.AddClaim(Claims.Subject, owner.ToString());
        identity.AddClaim("amr", "pwd");
        var app = await apps.FindByClientIdAsync(request.ClientId!);
        var auth = await authorizations.CreateAsync(identity, owner.ToString(), (await apps.GetIdAsync(app!))!,
            AuthorizationTypes.AdHoc, request.GetScopes());
        var key = await authorizations.GetIdAsync(auth);
        var device = request.GetParameter("device_name")?.ToString()?.Trim();
        if (device is { Length: > 100 } || device?.Any(char.IsControl) == true) return Results.BadRequest();
        var session = new Sessao(owner, string.IsNullOrEmpty(device) ? request.ClientId![..Math.Min(100,request.ClientId!.Length)] : device, now)
        {
            Autorizacao = key, ValidaAte = now.AddDays(30)
        };
        session.Reautenticar(cookie.Properties.IssuedUtc!.Value);
        db.Sessoes.Add(session);
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        identity.AddClaim(Session, session.Id.ToString());
        var principal = new ClaimsPrincipal(identity);
        principal.SetAuthorizationId(key).SetScopes(request.GetScopes()).SetResources(Audience);
        principal.SetDestinations(_ => [Destinations.AccessToken]);
        return Results.SignIn(principal, authenticationScheme: Scheme);
    }

    public static async Task<IResult> Exchange(HttpContext context, SessionStore store, TimeProvider clock, MeusVeiculosDbContext db)
    {
        var principal = (await context.AuthenticateAsync(Scheme)).Principal;
        if (principal == null || !Guid.TryParse(principal.GetClaim(Claims.Subject), out var owner)
            || !Guid.TryParse(principal.GetClaim(Session), out var id)) return Invalid();
        await store.Bloquear(owner);
        var session = await store.DoUsuario(owner).SingleOrDefaultAsync(x => x.Id == id);
        var now = clock.GetUtcNow();
        if (session == null || !session.Ativa(now) || session.Autorizacao != principal.GetAuthorizationId()) return Invalid();
        var remaining = session.Limite - now;
        var refresh = remaining < TimeSpan.FromDays(30) ? remaining : TimeSpan.FromDays(30);
        session.ValidaAte = now + refresh;
        principal.SetRefreshTokenLifetime(refresh);
        principal.SetAccessTokenLifetime(remaining < TimeSpan.FromMinutes(10) ? remaining : TimeSpan.FromMinutes(10));
        await db.SaveChangesAsync();
        return Results.SignIn(principal, authenticationScheme: Scheme);

        static IResult Invalid() => Results.BadRequest(new { error = "invalid_grant" });
    }
}
