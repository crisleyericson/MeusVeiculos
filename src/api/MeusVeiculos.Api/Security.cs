using System.Security.Claims;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using MeusVeiculos.Api.Authorization;
using MeusVeiculos.Infraestrutura.Identidade;
using MeusVeiculos.Infraestrutura.Persistencia;
using OpenIddict.Abstractions;
using OpenIddict.Server;
using Microsoft.AspNetCore;

public sealed class Audit(MeusVeiculosDbContext db, IHttpContextAccessor http, TimeProvider clock)
{
    public async Task Write(string type, string result, Guid? id = null)
    {
        var context = http.HttpContext;
        db.Eventos.Add(new Evento {
            Tipo = type, Resultado = result, Instante = clock.GetUtcNow(),
            Correlacao = context?.TraceIdentifier ?? Guid.CreateVersion7().ToString(),
            Contexto = id == null ? null : Convite.Digest(id.Value.ToString())
        });
        await db.SaveChangesAsync();
    }
}

public sealed class Purge(IServiceScopeFactory scopes, TimeProvider clock) : BackgroundService
{
    public static Task<int> Run(MeusVeiculosDbContext db, DateTimeOffset now) =>
        db.Eventos.Where(e => e.Instante <= now.AddDays(-90)).ExecuteDeleteAsync();

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        using var timer = new PeriodicTimer(TimeSpan.FromHours(1));
        do
        {
            await using var scope = scopes.CreateAsyncScope();
            await Run(scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>(), clock.GetUtcNow());
        } while (await timer.WaitForNextTickAsync(stoppingToken));
    }
}

public sealed class Current(SessionStore store, TimeProvider clock, IHttpContextAccessor http)
{
    public Guid Owner => Guid.Parse(http.HttpContext!.User.GetClaim("sub")!);
    public Guid Id => Guid.Parse(http.HttpContext!.User.GetClaim(AuthorizationHandler.Session)!);

    public async Task<bool> Valid(ClaimsPrincipal user, bool recent)
    {
        if (!Guid.TryParse(user.GetClaim("sub"), out var owner) ||
            !Guid.TryParse(user.GetClaim(AuthorizationHandler.Session), out var id)) return false;
        var session = await store.DoUsuario(owner).AsNoTracking().SingleOrDefaultAsync(s => s.Id == id);
        var now = clock.GetUtcNow();
        return session != null && session.Ativa(now) &&
            (!recent || !session.ExigeReautenticacao(now, TimeSpan.FromMinutes(15)));
    }
}

public sealed class Reuse(IOpenIddictTokenManager tokens, MeusVeiculosDbContext db, SessionStore store,
    Audit audit) : IOpenIddictServerHandler<OpenIddictServerEvents.ValidateTokenContext>
{
    public async ValueTask HandleAsync(OpenIddictServerEvents.ValidateTokenContext context)
    {
        if (context.Request?.IsRefreshTokenGrantType() != true || context.TokenId is not { } id ||
            context.AuthorizationId is not { } key || await tokens.FindByIdAsync(id) is not { } token ||
            !await tokens.HasStatusAsync(token, OpenIddictConstants.Statuses.Redeemed)) return;

        var session = await db.Sessoes.SingleOrDefaultAsync(s => s.Autorizacao == key && s.RevogadaEm == null);
        if (session == null) return;
        await store.Revogar(session.UsuarioId, session.Id);
        await audit.Write("refresh.reuso", "revogado", session.Id);
        var email = await db.Users.Where(u => u.Id == session.UsuarioId).Select(u => u.Email).SingleAsync();
        // Envio após o commit. Falha do SMTP não restaura a sessão.
        context.Transaction.GetHttpRequest()!.HttpContext.Items["aviso"] = email;
        context.Reject(error: "invalid_grant");
    }
}

public static class Security
{
    public static void Configure(WebApplicationBuilder builder)
    {
        builder.Services.AddHttpContextAccessor();
        builder.Services.AddScoped<Audit>();
        builder.Services.AddScoped<Current>();
        builder.Services.AddScoped<SessionStore>();
        builder.Services.AddHostedService<Purge>();
        builder.Services.AddAuthorization(o =>
        {
            AuthorizationPolicy Policy(bool recent) => new AuthorizationPolicyBuilder()
                .RequireAuthenticatedUser().RequireAssertion(async ctx =>
                    ctx.Resource is HttpContext h && await h.RequestServices.GetRequiredService<Current>().Valid(ctx.User, recent))
                .Build();
            o.DefaultPolicy = o.FallbackPolicy = Policy(false);
            o.AddPolicy("recente", Policy(true));
        });
        builder.Services.AddRateLimiter(o =>
        {
            o.RejectionStatusCode = 429;
            o.OnRejected = async (ctx, _) => await ctx.HttpContext.RequestServices.GetRequiredService<Audit>().Write("limite", "negado");
            o.GlobalLimiter = Limit(false);
        });

        builder.Services.AddSingleton(Limit(true));

        PartitionedRateLimiter<HttpContext> Limit(bool identity) =>
            PartitionedRateLimiter.Create<HttpContext,string>(h =>
            {
                var path = h.Request.Path;
                var (category, count) = path.StartsWithSegments("/v1/convites") ? ("convites", 10) :
                    path.StartsWithSegments("/v1/veiculos") || path.StartsWithSegments("/v1/sessoes") ? ("recursos", 120) :
                    path.StartsWithSegments("/connect/token") ? ("tokens", 30) : ("identidade", 20);
                var key = identity ? h.User.GetClaim("sub") : h.Connection.RemoteIpAddress?.ToString() ?? "local";
                if (key == null) return RateLimitPartition.GetNoLimiter("anon");
                return RateLimitPartition.GetFixedWindowLimiter(category + key, _ => new FixedWindowRateLimiterOptions
                {
                    PermitLimit = builder.Configuration.GetValue("Limites:" + category, count),
                    Window = TimeSpan.FromSeconds(builder.Configuration.GetValue("Limites:Segundos", 60))
                });
            });
    }

    public static async Task Transaction(HttpContext h, RequestDelegate next)
    {
        if (!h.Request.Path.StartsWithSegments("/connect/token") || !h.Request.HasFormContentType)
        {
            await next(h);
            return;
        }
        var db = h.RequestServices.GetRequiredService<MeusVeiculosDbContext>();
        var body = h.Response.Body;
        await using var buffer = new MemoryStream();
        h.Response.Body = buffer;
        try
        {
            await using var tx = await db.Database.BeginTransactionAsync();
            var form = await h.Request.ReadFormAsync();
            if (form["grant_type"] == "refresh_token" && string.IsNullOrWhiteSpace(form["client_id"]))
            {
                h.Response.Body = body;
                h.Response.StatusCode = 400;
                await h.Response.WriteAsJsonAsync(new { error = "invalid_request" });
                return;
            }
            var key = Convite.Digest(form["refresh_token"].FirstOrDefault() ?? form["code"].ToString());
            await db.Database.ExecuteSqlInterpolatedAsync($"SELECT pg_advisory_xact_lock(hashtextextended({key}, 0))");
            await next(h);
            if (h.Response.StatusCode < 500)
            {
                if (h.Items["aviso"] is string email)
                    await h.RequestServices.GetRequiredService<Outbox>().Enfileirar(email, "Sessão revogada por reutilização de credencial", null, TimeSpan.FromDays(7));
                await tx.CommitAsync();
            }
        }
        finally { h.Response.Body = body; }
        buffer.Position = 0;
        await buffer.CopyToAsync(body);
    }
}
