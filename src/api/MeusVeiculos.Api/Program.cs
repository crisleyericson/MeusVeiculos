using System.Security.Cryptography.X509Certificates;
using System.Text.Json.Serialization;
using System.Net;
using Microsoft.AspNetCore.HttpOverrides;
using MeusVeiculos.Api.Authorization;
using MeusVeiculos.Infraestrutura.Persistencia;
using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using OpenIddict.Server;
using OpenIddict.Validation.AspNetCore;

if (args.Contains("healthcheck"))
{
    using var client = new HttpClient { Timeout = TimeSpan.FromSeconds(3) };
    using var request = new HttpRequestMessage(HttpMethod.Get, "http://127.0.0.1:8080/health");
    request.Headers.Host = new Uri(Environment.GetEnvironmentVariable("Issuer")!).Authority;
    using var response = await client.SendAsync(request);
    Environment.ExitCode = response.IsSuccessStatusCode ? 0 : 1;
    return;
}
var builder = WebApplication.CreateBuilder(args);
var config = builder.Configuration;
var test = builder.Environment.IsEnvironment("Testing");
var dev = builder.Environment.IsDevelopment();
var staging = builder.Environment.IsStaging();
var production = builder.Environment.IsProduction();
var published = staging || production;
if (!dev && !test && !published) throw new InvalidOperationException("Ambiente nao reconhecido.");
if (published)
{
    foreach (var (key, variable) in new[] {
        ("ConnectionStrings:DefaultConnection", "CONNECTION_STRING_FILE"),
        ("Keys:SigningPassword", "SIGNING_PASSWORD_FILE"),
        ("Keys:EncryptionPassword", "ENCRYPTION_PASSWORD_FILE"),
        ("Smtp:Password", "SMTP_PASSWORD_FILE") })
    {
        var path = Environment.GetEnvironmentVariable(variable);
        if (string.IsNullOrWhiteSpace(path)) throw new InvalidOperationException($"Arquivo obrigatório: {variable}");
        config[key] = File.ReadAllText(path).TrimEnd('\r', '\n');
    }
    if (staging && args.Contains("bootstrap"))
    {
        var bootstrapPasswordFile = Environment.GetEnvironmentVariable("ADMIN_BOOTSTRAP_PASSWORD_FILE");
        if (!string.IsNullOrWhiteSpace(bootstrapPasswordFile))
            config["Admin:Password"] = File.ReadAllText(bootstrapPasswordFile).TrimEnd('\r', '\n');
    }
}
string Required(string name) => !string.IsNullOrWhiteSpace(config[name]) ? config[name]! : throw new InvalidOperationException($"Configuração obrigatória {name}");
var connection = Required("ConnectionStrings:DefaultConnection");
var settings = new Npgsql.NpgsqlConnectionStringBuilder(connection);
if (settings.Host is not ("localhost" or "127.0.0.1" or "postgres") || string.IsNullOrEmpty(settings.Password)
    || (test && (settings.Database?.StartsWith("mv_test_", StringComparison.Ordinal) != true ||
        config.GetSection("Smtp").Exists() || config["Mailpit:Host"] is not (null or "127.0.0.1"))))
    throw new InvalidOperationException("Configuração local inválida.");
if (published && (settings.Host != "postgres" || settings.Database != (staging ? "meusveiculos_staging" : "meusveiculos") ||
    settings.Username != (args.Contains("migrate") ? "mv_migrations" : "mv_runtime")))
    throw new InvalidOperationException("Credencial de banco incompatível com o serviço.");
builder.Logging.ClearProviders().AddConsole();
builder.Logging.AddFilter("Microsoft", LogLevel.Critical).AddFilter("OpenIddict", LogLevel.Critical);
builder.WebHost.ConfigureKestrel(o => o.Limits.MaxRequestBodySize = 65536);
builder.Services.AddDbContext<MeusVeiculosDbContext>(o => o.UseNpgsql(connection));
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddAuthentication(OpenIddictValidationAspNetCoreDefaults.AuthenticationScheme)
    .AddCookie(IdentityConstants.ApplicationScheme, o =>
    {
        o.LoginPath = "/Account/Login";
        o.Cookie.SecurePolicy = CookieSecurePolicy.Always;
        o.ExpireTimeSpan = TimeSpan.FromMinutes(5);
        o.SlidingExpiration = false;
    });

X509Certificate2 Load(string name) => X509CertificateLoader.LoadPkcs12FromFile(Required($"Keys:{name}"),
    Required($"Keys:{name}Password"), X509KeyStorageFlags.EphemeralKeySet);
var signing = test ? null : Load("Signing");
var encryption = test ? null : Load("Encryption");
var protection = builder.Services.AddDataProtection().SetApplicationName("MeusVeiculos.Api");
if (test) protection.UseEphemeralDataProtectionProvider();
else
{
    if (signing!.Thumbprint == encryption!.Thumbprint || signing.PublicKey.ExportSubjectPublicKeyInfo().SequenceEqual(encryption.PublicKey.ExportSubjectPublicKeyInfo())) throw new InvalidOperationException("Certificados distintos obrigatórios.");
    if (published && (!signing.HasPrivateKey || !encryption.HasPrivateKey ||
        signing.NotBefore.ToUniversalTime() > DateTime.UtcNow || signing.NotAfter.ToUniversalTime() <= DateTime.UtcNow ||
        encryption.NotBefore.ToUniversalTime() > DateTime.UtcNow || encryption.NotAfter.ToUniversalTime() <= DateTime.UtcNow))
        throw new InvalidOperationException("Certificados inválidos ou sem chave privada.");
    protection.PersistKeysToFileSystem(new DirectoryInfo(Required("Keys:Directory"))).ProtectKeysWithCertificate(encryption);
}

var issuer = new Uri(test ? "https://localhost/" : Required("Issuer"), UriKind.Absolute);
if (issuer.Scheme != Uri.UriSchemeHttps || !string.IsNullOrEmpty(issuer.UserInfo) ||
    !string.IsNullOrEmpty(issuer.Query) || !string.IsNullOrEmpty(issuer.Fragment))
    throw new InvalidOperationException("Issuer HTTPS absoluto inválido.");
if (published)
{
    if (Required("Keys:Directory") != "/app/keys") throw new InvalidOperationException("Diretorio persistente de chaves invalido.");
    var probe = Path.Combine(Required("Keys:Directory"), $".write-check-{Guid.NewGuid():N}");
    using (File.Create(probe, 1, FileOptions.DeleteOnClose)) { }
    if (issuer.AbsolutePath != "/" || !IPAddress.TryParse(Required("ForwardedHeaders:TrustedProxy"), out var proxy)
        || IPAddress.IsLoopback(proxy) || proxy.Equals(IPAddress.Any) || proxy.Equals(IPAddress.IPv6Any))
        throw new InvalidOperationException("Proxy ou issuer inválido.");
    if (!string.Equals(Required("AllowedHosts"), issuer.Host, StringComparison.OrdinalIgnoreCase))
        throw new InvalidOperationException("Host permitido deve corresponder ao issuer.");
    builder.Services.Configure<ForwardedHeadersOptions>(options =>
    {
        options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
        options.ForwardLimit = 1;
        options.KnownIPNetworks.Clear();
        options.KnownProxies.Clear();
        options.KnownProxies.Add(proxy);
    });
    foreach (var key in new[] { "Host", "Port", "From", "User", "Password" }) Required($"Smtp:{key}");
    if (Uri.CheckHostName(Required("Smtp:Host")) == UriHostNameType.Unknown ||
        !int.TryParse(Required("Smtp:Port"), out var smtpPort) || smtpPort is < 1 or > 65535 ||
        !System.Net.Mail.MailAddress.TryCreate(Required("Smtp:From"), out _))
        throw new InvalidOperationException("Configuracao SMTP invalida.");
}
builder.Services.AddOpenIddict().AddCore(o => o.UseEntityFrameworkCore().UseDbContext<MeusVeiculosDbContext>()).AddServer(o =>
{
    o.SetIssuer(issuer);
    o.SetAuthorizationEndpointUris("/connect/authorize").SetTokenEndpointUris("/connect/token");
    o.AllowAuthorizationCodeFlow().AllowRefreshTokenFlow().RequireProofKeyForCodeExchange();
    o.Configure(options => options.CodeChallengeMethods.Remove("plain"));
    o.SetAccessTokenLifetime(TimeSpan.FromMinutes(10)).SetRefreshTokenLifetime(TimeSpan.FromDays(30))
        .SetRefreshTokenReuseLeeway(TimeSpan.Zero);
    if (test) o.AddEphemeralEncryptionKey().AddEphemeralSigningKey();
    else o.AddEncryptionCertificate(encryption!).AddSigningCertificate(signing!);
    o.AddEventHandler<OpenIddictServerEvents.ValidateTokenContext>(h => h.UseScopedHandler<Reuse>()
        .SetOrder(OpenIddictServerHandlers.Protection.ValidateTokenEntry.Descriptor.Order - 1));
    o.UseAspNetCore().EnableAuthorizationEndpointPassthrough().EnableTokenEndpointPassthrough();
}).AddValidation(o =>
{
    o.UseLocalServer();
    o.AddAudiences(AuthorizationHandler.Audience);
    o.EnableTokenEntryValidation().EnableAuthorizationEntryValidation();
    o.UseAspNetCore();
});
builder.Services.AddIdentityCore<Usuario>(o =>
{
    o.Password.RequiredLength = 15;
    o.Password.RequireDigit = o.Password.RequireLowercase = o.Password.RequireUppercase = o.Password.RequireNonAlphanumeric = false;
    o.User.RequireUniqueEmail = o.SignIn.RequireConfirmedEmail = true;
    o.Tokens.PasswordResetTokenProvider = "Recovery";
}).AddRoles<IdentityRole<Guid>>().AddEntityFrameworkStores<MeusVeiculosDbContext>().AddSignInManager()
    .AddPasswordValidator<PasswordPolicy>().AddDefaultTokenProviders().AddTokenProvider<RecoveryProvider>("Recovery");
builder.Services.Configure<DataProtectionTokenProviderOptions>(o => o.TokenLifespan = TimeSpan.FromHours(24));
builder.Services.AddScoped<Accounts>();
if (config.GetSection("Smtp").Exists())
{
    foreach (var key in new[] { "Host", "Port", "From", "User", "Password" }) Required($"Smtp:{key}");
    builder.Services.AddScoped<IMail, SmtpTls>();
}
else builder.Services.AddScoped<IMail, Mail>();
builder.Services.AddScoped<RecoveryQueue>();
builder.Services.AddScoped<Outbox>();
builder.Services.AddHostedService<OutboxWorker>();
builder.Services.AddScoped<Garage>();
Security.Configure(builder);
builder.Services.ConfigureHttpJsonOptions(o => o.SerializerOptions.UnmappedMemberHandling = JsonUnmappedMemberHandling.Disallow);
builder.Services.AddRazorPages();
builder.Services.AddOpenApi("v1", options =>
{
    options.AddSchemaTransformer((schema, context, _) =>
    {
        // This DTO is output-only: System.Text.Json writes its version as a JSON number.
        if (context.JsonTypeInfo.Type == typeof(MeusVeiculos.Contratos.Veiculos.VeiculoResponse)
            && schema.Properties?.TryGetValue("versao", out var version) == true
            && version is Microsoft.OpenApi.OpenApiSchema numeric)
        {
            numeric.Type = Microsoft.OpenApi.JsonSchemaType.Integer;
            numeric.Pattern = null;
        }
        return Task.CompletedTask;
    });
    options.AddDocumentTransformer((document, _, _) =>
    {
        document.Components ??= new Microsoft.OpenApi.OpenApiComponents();
        document.Components.SecuritySchemes ??= new Dictionary<string, Microsoft.OpenApi.IOpenApiSecurityScheme>();
        document.Components.SecuritySchemes["Bearer"] = new Microsoft.OpenApi.OpenApiSecurityScheme
        {
            Type = Microsoft.OpenApi.SecuritySchemeType.Http, Scheme = "bearer"
        };
        return Task.CompletedTask;
    });
    options.AddOperationTransformer((operation, context, _) =>
    {
        if (context.Description.RelativePath == "v1/conta/perfil")
            operation.Security = [new Microsoft.OpenApi.OpenApiSecurityRequirement
                { [new Microsoft.OpenApi.OpenApiSecuritySchemeReference("Bearer", context.Document)] = [] }];
        // Query values use HTTP text encoding, but binding parses this parameter as Int64.
        if (context.Description.RelativePath?.StartsWith("v1/veiculos/", StringComparison.Ordinal) == true)
            foreach (var parameter in operation.Parameters ?? [])
                if (parameter.Name == "versao" && parameter.In == Microsoft.OpenApi.ParameterLocation.Query
                    && parameter.Schema is Microsoft.OpenApi.OpenApiSchema numeric)
                {
                    numeric.Type = Microsoft.OpenApi.JsonSchemaType.Integer;
                    numeric.Pattern = null;
                }
        return Task.CompletedTask;
    });
});
var app = builder.Build();
if (published)
{
    // Force a key to be written and used at startup, failing closed if the key ring is unavailable.
    foreach (var file in Directory.EnumerateFiles(Required("Keys:Directory"), "key-*.xml"))
    {
        var xml = System.Xml.Linq.XDocument.Load(file);
        if (!xml.Descendants().Any(e => e.Name.LocalName == "encryptedSecret") ||
            xml.Descendants().Any(e => e.Name.LocalName == "masterKey"))
            throw new InvalidOperationException("Anel de chaves contem material nao protegido.");
    }
    var protector = app.Services.GetRequiredService<IDataProtectionProvider>().CreateProtector("MeusVeiculos.StartupCheck");
    if (protector.Unprotect(protector.Protect("ok")) != "ok") throw new InvalidOperationException("Data Protection indisponível.");
}
if (args.Contains("bootstrap") || args.Contains("migrate") || args.Contains("client"))
{
    await using var scope = app.Services.CreateAsyncScope();
    var services = scope.ServiceProvider;
    if (args.Contains("migrate")) await services.GetRequiredService<MeusVeiculosDbContext>().Database.MigrateAsync();
    if (args.Contains("bootstrap")) await services.GetRequiredService<Accounts>().Bootstrap(Required("Admin:Email"), Required("Admin:Password"));
    if (args.Contains("client")) await Routes.Register(services, Required("Client:Id"), Required("Client:Redirect"), dev);
    return;
}
if (published) app.UseForwardedHeaders();
app.Use(async (h, next) =>
{
    if (!h.Request.IsHttps && !(published && h.Request.Path == "/health" && h.Connection.RemoteIpAddress is { } remote && IPAddress.IsLoopback(remote))) { h.Response.StatusCode = 400; return; }
    h.Response.Headers.CacheControl = "no-store";
    h.Response.Headers["Referrer-Policy"] = "no-referrer";
    try { await next(); }
    catch (Exception ex) when (!h.Response.HasStarted)
    {
        h.Response.Clear();
        h.Response.StatusCode = ex switch
        {
            BadHttpRequestException or System.Text.Json.JsonException => 400,
            DbUpdateConcurrencyException or DbUpdateException { InnerException: Npgsql.PostgresException { SqlState: "23505" } } => 409,
            _ => 500
        };
        if (h.Response.StatusCode == 500) app.Logger.LogError("Falha interna {Tipo}", ex.GetType().Name);
    }
    if (h.Response.StatusCode is 401 or 403 or 404)
    {
        using var scope = app.Services.CreateScope();
        await scope.ServiceProvider.GetRequiredService<Audit>().Write("acesso", "negado",
            Guid.TryParse(h.User.FindFirst(AuthorizationHandler.Session)?.Value, out var id) ? id : null);
    }
});
// Navegação de pessoas recebe página própria em 400/429; chamadas de API seguem com corpo vazio.
app.Use(async (h, next) =>
{
    await next();
    var status = h.Response.StatusCode;
    if (status is not (400 or 429) || h.Response.HasStarted || h.Response.ContentType is not null
        || !(h.Request.Path.StartsWithSegments("/Account") || h.Request.Path.StartsWithSegments("/connect/authorize"))
        || !h.Request.GetTypedHeaders().Accept.Any(a => a.MediaType == "text/html")) return;
    h.Response.ContentType = "text/html; charset=utf-8";
    await h.Response.SendFileAsync(app.Environment.WebRootFileProvider.GetFileInfo($"erro-{status}.html"));
});
// Recursos públicos das páginas de conta: antes do limitador, para não consumir a cota do login.
app.UseStaticFiles(new StaticFileOptions
{
    OnPrepareResponse = file => file.Context.Response.Headers.CacheControl = "public, max-age=86400"
});
app.UseRateLimiter();
app.Use(Security.Transaction);
app.UseAuthentication();
app.Use(async (h, next) =>
{
    using var lease = h.RequestServices.GetRequiredService<System.Threading.RateLimiting.PartitionedRateLimiter<HttpContext>>().AttemptAcquire(h);
    if (lease.IsAcquired) await next();
    else
    {
        h.Response.StatusCode = 429;
        await h.RequestServices.GetRequiredService<Audit>().Write("limite", "negado");
    }
});
app.UseAuthorization();
app.MapRazorPages().AllowAnonymous();
app.MapGet("/health", async (MeusVeiculosDbContext db) => await db.Database.CanConnectAsync() ? Results.Ok() : Results.StatusCode(503)).AllowAnonymous();
if (dev || test) app.MapOpenApi("/openapi/{documentName}.json").AllowAnonymous();
app.MapGet("/connect/authorize", AuthorizationHandler.HandleAsync).AllowAnonymous();
app.MapPost("/connect/token", AuthorizationHandler.Exchange).AllowAnonymous();
app.MapGet("/", () => Results.Ok(new { name = "MeusVeiculos.Api", version = "v1" })).AllowAnonymous();
Routes.Map(app);
app.Run();
public partial class Program;
