using System.Net.Mail;
using System.Security.Cryptography;
using MeusVeiculos.Contratos;
using MeusVeiculos.Infraestrutura.Identidade;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.WebUtilities;
using Microsoft.EntityFrameworkCore;

public sealed class PasswordPolicy : IPasswordValidator<Usuario>
{
    static readonly HashSet<string> Blocked = new(StringComparer.OrdinalIgnoreCase)
    {
        "123456789012345", "1234567890123456", "12345678901234567890", "1234567890abcdef",
        "passwordpassword", "password12345678", "qwertyuiopasdfgh", "qwertyuiop123456",
        "senha1234567890", "iloveyouiloveyou", "letmeinletmeinletmein", "administrador123",
        "correct horse battery staple", "minhasenha123456", "abcdefghijklmnopqrstuvwxyz"
    };

    public Task<IdentityResult> ValidateAsync(UserManager<Usuario> manager, Usuario user, string? password) =>
        Task.FromResult(password is null || password.Length > 256 || password.EnumerateRunes().Count() < 15 ||
            Blocked.Contains(password.Trim())
            ? IdentityResult.Failed(new IdentityError { Code = "SenhaInvalida" }) : IdentityResult.Success);
}

public interface IMail
{
    Task Send(string email, string subject, string? token = null);
}

public sealed class Mail(IConfiguration config, IWebHostEnvironment env) : IMail
{
    public async Task Send(string email, string subject, string? token = null)
    {
        if (!env.IsDevelopment() && !env.IsEnvironment("Testing")) throw new InvalidOperationException();
        using var smtp = new SmtpClient(config["Mailpit:Host"] ?? "127.0.0.1", config.GetValue("Mailpit:Port", 1025));
        using var message = new MailMessage("contas@meusveiculos.local", email, subject, token ?? subject);
        await smtp.SendMailAsync(message);
    }
}

public sealed class SmtpTls(IConfiguration config) : IMail
{
    public async Task Send(string email, string subject, string? token = null)
    {
        using var smtp = new SmtpClient(config["Smtp:Host"], config.GetValue<int>("Smtp:Port"))
        {
            EnableSsl = true, Credentials = new System.Net.NetworkCredential(config["Smtp:User"], config["Smtp:Password"])
        };
        using var message = new MailMessage(config["Smtp:From"]!, email, subject, token ?? subject);
        await smtp.SendMailAsync(message);
    }
}

public sealed class RecoveryOptions : DataProtectionTokenProviderOptions
{
    public RecoveryOptions()
    {
        Name = "Recuperacao";
        TokenLifespan = TimeSpan.FromMinutes(30);
    }
}

public sealed class RecoveryProvider(Microsoft.AspNetCore.DataProtection.IDataProtectionProvider protection,
    Microsoft.Extensions.Options.IOptions<RecoveryOptions> options, ILogger<DataProtectorTokenProvider<Usuario>> logger)
    : DataProtectorTokenProvider<Usuario>(protection, options, logger);

public sealed class Accounts(UserManager<Usuario> users, RoleManager<IdentityRole<Guid>> roles, SessionStore sessions,
    MeusVeiculosDbContext db, TimeProvider clock, Audit audit, Outbox outbox)
{
    const string Admin = "Administrador";
    static bool Valid(string? email) => email is { Length: > 0 and <= 256 } &&
        MailAddress.TryCreate(email, out var address) && address.Address == email;
    static IResult Invalid() => Results.BadRequest(new { erro = "Dados inválidos ou credencial expirada." });

    public async Task Bootstrap(string email, string password)
    {
        await using var tx = await db.Database.BeginTransactionAsync();
        await db.Database.ExecuteSqlRawAsync("SELECT pg_advisory_xact_lock(17387026)");
        if (await roles.RoleExistsAsync(Admin) && (await users.GetUsersInRoleAsync(Admin)).Count > 0) return;
        if (!await roles.RoleExistsAsync(Admin) &&
            !(await roles.CreateAsync(new IdentityRole<Guid>(Admin) { Id = Guid.CreateVersion7() })).Succeeded)
            throw new InvalidOperationException("Falha ao preparar perfil.");
        var user = new Usuario { UserName = email, Email = email, EmailConfirmed = true };
        if (!Valid(email) || !(await users.CreateAsync(user, password)).Succeeded ||
            !(await users.AddToRoleAsync(user, Admin)).Succeeded) throw new InvalidOperationException("Credenciais de bootstrap inválidas.");
        await audit.Write("bootstrap", "ok", user.Id);
        await tx.CommitAsync();
    }

    async Task<bool> IsAdmin(Current current) =>
        await users.FindByIdAsync(current.Owner.ToString()) is { } user && await users.IsInRoleAsync(user, Admin);

    public async Task<IResult> Invite(Endereco request, Current current)
    {
        if (!await IsAdmin(current)) return Results.Forbid();
        if (!Valid(request.Email)) return Invalid();
        var token = WebEncoders.Base64UrlEncode(RandomNumberGenerator.GetBytes(32));
        var invite = new Convite { Email = users.NormalizeEmail(request.Email)!, Hash = Convite.Digest(token),
            Expira = clock.GetUtcNow().AddHours(48) };
        await using var tx = await db.Database.BeginTransactionAsync();
        db.Convites.Add(invite);
        await audit.Write("convite.emitir", "ok", current.Id);
        await outbox.Enfileirar(request.Email, "Convite", token, TimeSpan.FromHours(48));
        await tx.CommitAsync();
        return Results.Ok(new ConviteDto(invite.Id, invite.Expira));
    }

    public async Task<IResult> Cancel(Guid id, Current current)
    {
        if (!await IsAdmin(current)) return Results.Forbid();
        var invite = await db.Convites.SingleOrDefaultAsync(i => i.Id == id && i.Encerrado == null);
        if (invite == null) return Results.NotFound();
        invite.Encerrado = clock.GetUtcNow();
        await audit.Write("convite.revogar", "ok", current.Id);
        return Results.NoContent();
    }

    public async Task<IResult> Accept(Aceite request)
    {
        if (!Valid(request.Email) || string.IsNullOrEmpty(request.Token) || string.IsNullOrEmpty(request.Senha)) return Invalid();
        var hash = Convite.Digest(request.Token);
        var now = clock.GetUtcNow();
        var email = users.NormalizeEmail(request.Email);
        await using var tx = await db.Database.BeginTransactionAsync();
        if (await db.Convites.Where(i => i.Hash == hash && i.Email == email && i.Encerrado == null && i.Expira > now)
            .ExecuteUpdateAsync(update => update.SetProperty(i => i.Encerrado, now)) != 1) return Invalid();
        var user = new Usuario { UserName = request.Email, Email = request.Email };
        if (!(await users.CreateAsync(user, request.Senha)).Succeeded) return Invalid();
        await audit.Write("convite.aceitar", "ok", user.Id);
        await outbox.Enfileirar(request.Email, "Confirmação", await users.GenerateEmailConfirmationTokenAsync(user), TimeSpan.FromHours(24));
        await tx.CommitAsync();
        return Results.NoContent();
    }

    public async Task<IResult> Confirm(Confirmacao input)
    {
        if (!Valid(input.Email) || string.IsNullOrEmpty(input.Token) ||
            await users.FindByEmailAsync(input.Email) is not { EmailConfirmed: false } user ||
            !(await users.ConfirmEmailAsync(user, input.Token)).Succeeded) return Invalid();
        await audit.Write("confirmacao", "ok", user.Id);
        return Results.NoContent();
    }

    public async Task Recover(string email)
    {
        if (Valid(email) && await users.FindByEmailAsync(email) is { EmailConfirmed: true } user)
            await outbox.Enfileirar(user.Email!, "Recuperação", await users.GeneratePasswordResetTokenAsync(user), TimeSpan.FromMinutes(30));
    }

    public async Task<IResult> Reset(Aceite input)
    {
        if (!Valid(input.Email) || string.IsNullOrEmpty(input.Senha) || string.IsNullOrEmpty(input.Token)) return Invalid();
        await using var tx = await db.Database.BeginTransactionAsync();
        var user = await users.FindByEmailAsync(input.Email);
        if (user == null || !user.EmailConfirmed || !(await users.ResetPasswordAsync(user, input.Token, input.Senha)).Succeeded)
            return Invalid();
        await sessions.Revogar(user.Id);
        await audit.Write("senha.redefinir", "ok", user.Id);
        await tx.CommitAsync();
        return Results.NoContent();
    }

    public async Task<IResult> Change(Troca input, Current current)
    {
        if (string.IsNullOrEmpty(input.SenhaAtual) || string.IsNullOrEmpty(input.NovaSenha)) return Invalid();
        await using var tx = await db.Database.BeginTransactionAsync();
        var user = await users.FindByIdAsync(current.Owner.ToString());
        if (user == null || !(await users.ChangePasswordAsync(user, input.SenhaAtual, input.NovaSenha)).Succeeded) return Invalid();
        await sessions.Revogar(user.Id);
        await audit.Write("senha.trocar", "ok", current.Id);
        await tx.CommitAsync();
        return Results.NoContent();
    }
}
