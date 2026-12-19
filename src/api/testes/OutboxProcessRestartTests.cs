using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using Microsoft.AspNetCore.DataProtection;
using Npgsql;

namespace MeusVeiculos.Testes;

public class OutboxProcessRestartTests
{
    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task Reinicio_recupera_mensagem_com_chave_persistente_ou_falha_controladamente_sem_chave(bool mesmaChave)
    {
        var root = Path.Combine(Path.GetTempPath(), "mv-restart-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        var keys = Directory.CreateDirectory(Path.Combine(root, "keys"));
        var otherKeys = Directory.CreateDirectory(Path.Combine(root, "other-keys"));
        const string password = "temporary-test-certificate";
        var signingPath = Path.Combine(root, "signing.pfx");
        var encryptionPath = Path.Combine(root, "encryption.pfx");
        using var signing = Certificate("signing");
        using var encryption = Certificate("encryption");
        await File.WriteAllBytesAsync(signingPath, signing.Export(X509ContentType.Pfx, password));
        await File.WriteAllBytesAsync(encryptionPath, encryption.Export(X509ContentType.Pfx, password));
        var connection = new NpgsqlConnectionStringBuilder
        {
            Host = "127.0.0.1", Port = int.Parse(Environment.GetEnvironmentVariable("PG_PORT") ?? "54329"),
            Database = "mv_test_" + Guid.NewGuid().ToString("N"), Username = "meusveiculos",
            Password = Environment.GetEnvironmentVariable("POSTGRES_PASSWORD") ?? throw new InvalidOperationException("Configure PostgreSQL local.")
        }.ConnectionString;
        try
        {
            await using (var db = Context(connection)) await db.Database.MigrateAsync();
            var protection = DataProtectionProvider.Create(keys, b => b.SetApplicationName("MeusVeiculos.Api").ProtectKeysWithCertificate(encryption));
            var email = Guid.NewGuid().ToString("N") + "@example.test";
            Guid id;
            await using (var db = Context(connection))
            {
                await new Outbox(db, protection, TimeProvider.System).Enfileirar(email, "reinicio", "token-teste", TimeSpan.FromMinutes(5));
                id = db.Outbox.Local.Single().Id;
            }
            // The first application process cannot reach SMTP, so its committed message survives shutdown.
            using (var first = Start(connection, keys.FullName, signingPath, encryptionPath, password, 1, 5))
            {
                try
                {
                    var retry = await WaitFor(connection, id, m => m.Tentativas == 1, first);
                    Assert.Equal("Pendente", retry.Estado);
                }
                finally { await Stop(first); }
            }
            using (var restarted = Start(connection, mesmaChave ? keys.FullName : otherKeys.FullName, signingPath, encryptionPath, password,
                       int.Parse(Environment.GetEnvironmentVariable("SMTP_PORT") ?? "1025"), mesmaChave ? 5 : 2))
            {
                try
                {
                    var result = await WaitFor(connection, id, m => m.Estado != "Pendente", restarted);
                    Assert.Equal(mesmaChave ? "Enviada" : "Falha", result.Estado);
                    Assert.Equal("", result.Conteudo);
                    Assert.NotNull(result.FinalizadaEm);
                    if (mesmaChave) Assert.Equal("token-teste", await Flow.Message(email, "reinicio"));
                    else Assert.Equal(2, result.Tentativas);
                }
                finally { await Stop(restarted); }
            }
        }
        finally
        {
            await using var db = Context(connection);
            await db.Database.EnsureDeletedAsync();
            Directory.Delete(root, true);
        }
    }

    private static X509Certificate2 Certificate(string name)
    {
        using var rsa = RSA.Create(2048);
        var request = new CertificateRequest("CN=" + name, rsa, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
        return request.CreateSelfSigned(DateTimeOffset.UtcNow.AddDays(-1), DateTimeOffset.UtcNow.AddDays(1));
    }

    private static MeusVeiculosDbContext Context(string connection) => new(
        new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(connection).Options);

    private static Process Start(string connection, string keys, string signing, string encryption, string password, int smtpPort, int maxAttempts)
    {
        var listener = new TcpListener(IPAddress.Loopback, 0);
        listener.Start();
        var port = ((IPEndPoint)listener.LocalEndpoint).Port;
        listener.Stop();
        var start = new ProcessStartInfo("dotnet") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true };
        start.ArgumentList.Add(typeof(Program).Assembly.Location);
        start.Environment["ASPNETCORE_ENVIRONMENT"] = "Development";
        start.Environment["ASPNETCORE_URLS"] = $"http://127.0.0.1:{port}";
        start.Environment["ConnectionStrings__DefaultConnection"] = connection;
        start.Environment["Keys__Directory"] = keys;
        start.Environment["Keys__Signing"] = signing;
        start.Environment["Keys__SigningPassword"] = password;
        start.Environment["Keys__Encryption"] = encryption;
        start.Environment["Keys__EncryptionPassword"] = password;
        start.Environment["Issuer"] = "https://localhost/";
        start.Environment["Mailpit__Port"] = smtpPort.ToString();
        start.Environment["Outbox__MaxTentativas"] = maxAttempts.ToString();
        start.Environment["Outbox__BackoffSegundos"] = "1";
        var process = Process.Start(start) ?? throw new InvalidOperationException("Falha ao iniciar API.");
        process.BeginOutputReadLine();
        process.BeginErrorReadLine();
        return process;
    }

    private static async Task<MensagemOutbox> WaitFor(string connection, Guid id, Func<MensagemOutbox, bool> predicate, Process process)
    {
        for (var i = 0; i < 200; i++)
        {
            if (process.HasExited) throw new InvalidOperationException($"API terminou antes do processamento: {process.ExitCode}.");
            await using var db = Context(connection);
            var row = await db.Outbox.AsNoTracking().SingleAsync(x => x.Id == id);
            if (predicate(row)) return row;
            await Task.Delay(100);
        }
        throw new TimeoutException("Outbox não atingiu o estado esperado.");
    }

    private static async Task Stop(Process process)
    {
        if (!process.HasExited) process.Kill(entireProcessTree: true);
        await process.WaitForExitAsync();
    }
}
