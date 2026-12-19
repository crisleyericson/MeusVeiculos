using System.Security.Cryptography;
using System.Text.Json;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.EntityFrameworkCore;

public sealed record EmailOutbox(string Email, string Assunto, string? Token);

public sealed class Outbox(MeusVeiculosDbContext db, IDataProtectionProvider protection, TimeProvider clock)
{
    public async Task Enfileirar(string email, string assunto, string? token, TimeSpan validade)
    {
        var now = clock.GetUtcNow();
        db.Outbox.Add(new MensagemOutbox
        {
            Conteudo = protection.CreateProtector("MeusVeiculos.Outbox.Email.v1").Protect(
                JsonSerializer.Serialize(new EmailOutbox(email, assunto, token))),
            CriadaEm = now, ExpiraEm = now.Add(validade), ProximaTentativa = now
        });
        await db.SaveChangesAsync();
    }
}

public sealed class OutboxWorker(IServiceScopeFactory scopes, IConfiguration configuration, ILogger<OutboxWorker> logger) : BackgroundService
{
    public static async Task<int> Expurgar(MeusVeiculosDbContext db, IConfiguration configuration, DateTimeOffset now, CancellationToken cancellationToken = default)
    {
        var entregues = now.AddDays(-Math.Clamp(configuration.GetValue("Outbox:RetencaoEnviadasDias", 7), 1, 36500));
        var falhas = now.AddDays(-Math.Clamp(configuration.GetValue("Outbox:RetencaoFalhasDias", 30), 1, 36500));
        var lote = Math.Clamp(configuration.GetValue("Outbox:ExpurgoLote", 100), 1, 1000);
        return await db.Database.ExecuteSqlInterpolatedAsync($"DELETE FROM \"Outbox\" WHERE \"Id\" IN (SELECT \"Id\" FROM \"Outbox\" WHERE \"FinalizadaEm\" IS NOT NULL AND ((\"Estado\" = 'Enviada' AND \"FinalizadaEm\" <= {entregues}) OR (\"Estado\" IN ('Falha', 'Expirada') AND \"FinalizadaEm\" <= {falhas})) ORDER BY \"FinalizadaEm\", \"Id\" LIMIT {lote} FOR UPDATE SKIP LOCKED)", cancellationToken);
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var proximaLimpeza = DateTimeOffset.MinValue;
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopes.CreateScope();
                var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
                var clock = scope.ServiceProvider.GetRequiredService<TimeProvider>();
                var mail = scope.ServiceProvider.GetRequiredService<IMail>();
                var protector = scope.ServiceProvider.GetRequiredService<IDataProtectionProvider>().CreateProtector("MeusVeiculos.Outbox.Email.v1");
                var now = clock.GetUtcNow();
                if (now >= proximaLimpeza)
                {
                    await Expurgar(db, configuration, now, stoppingToken);
                    proximaLimpeza = now.AddMinutes(1);
                }
                await using var tx = await db.Database.BeginTransactionAsync(stoppingToken);
                var messages = await db.Outbox.FromSqlInterpolated($"SELECT * FROM \"Outbox\" WHERE \"Estado\" = 'Pendente' AND (\"ProximaTentativa\" <= {now} OR \"ExpiraEm\" <= {now}) ORDER BY \"CriadaEm\" LIMIT 1 FOR UPDATE SKIP LOCKED").ToListAsync(stoppingToken);
                var message = messages.SingleOrDefault();
                if (message != null)
                {
                    if (message.ExpiraEm <= now)
                    {
                        message.Estado = "Expirada";
                        message.Conteudo = "";
                    }
                    else
                    {
                        await tx.CreateSavepointAsync("antes_envio", stoppingToken);
                        try
                        {
                            var email = JsonSerializer.Deserialize<EmailOutbox>(protector.Unprotect(message.Conteudo))!;
                            if (email.Assunto == "__recuperacao__")
                                await scope.ServiceProvider.GetRequiredService<Accounts>().Recover(email.Email);
                            else
                                await mail.Send(email.Email, email.Assunto, email.Token);
                            message.Estado = "Enviada";
                            message.Conteudo = "";
                        }
                        catch (Exception ex) when (ex is not OperationCanceledException)
                        {
                            await tx.RollbackToSavepointAsync("antes_envio", stoppingToken);
                            db.ChangeTracker.Clear();
                            db.Outbox.Attach(message);
                            message.Tentativas++;
                            if (message.Tentativas >= Math.Clamp(configuration.GetValue("Outbox:MaxTentativas", 5), 1, 100))
                            {
                                message.Estado = "Falha";
                                message.Conteudo = "";
                            }
                            else
                            {
                                var seconds = Math.Min(3600, Math.Pow(2, Math.Min(message.Tentativas, 11)) * Math.Max(1, configuration.GetValue("Outbox:BackoffSegundos", 5)));
                                message.ProximaTentativa = now.AddSeconds(seconds + Random.Shared.NextDouble() * seconds * 0.25);
                            }
                            logger.LogWarning("Falha ao processar mensagem outbox {Id}, tentativa {Tentativa}", message.Id, message.Tentativas);
                        }
                    }
                    if (message.Estado != "Pendente") message.FinalizadaEm = clock.GetUtcNow();
                    await db.SaveChangesAsync(stoppingToken);
                    await tx.CommitAsync(stoppingToken);
                }
                else
                {
                    await tx.CommitAsync(stoppingToken);
                    await Task.Delay(TimeSpan.FromSeconds(2), stoppingToken);
                }
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested) { break; }
            catch (Exception ex)
            {
                logger.LogError("Falha no processamento da outbox: {Tipo}", ex.GetType().Name);
                await Task.Delay(TimeSpan.FromSeconds(5), stoppingToken);
            }
        }
    }
}
