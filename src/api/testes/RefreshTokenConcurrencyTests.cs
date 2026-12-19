using Npgsql;
using MeusVeiculos.Infraestrutura.Identidade;

namespace MeusVeiculos.Testes;

public sealed class RefreshTokenConcurrencyTests : IClassFixture<ApiFactory>
{
    private readonly ApiFactory factory;
    public RefreshTokenConcurrencyTests(ApiFactory factory) => this.factory = factory;

    [Fact]
    public async Task Renovacoes_concorrentes_revogam_familia_sem_afetar_sessao_independente()
    {
        var flow = new Flow(factory);
        await flow.Create();
        var first = await flow.Login();
        var independent = await flow.Login();

        await using var blocker = new NpgsqlConnection(ApiFactory.Connection);
        await blocker.OpenAsync();
        await using var transaction = await blocker.BeginTransactionAsync();
        await using var acquire = new NpgsqlCommand("SELECT pg_advisory_xact_lock(hashtextextended(@key, 0))", blocker, transaction);
        acquire.Parameters.AddWithValue("key", Convite.Digest(first.Refresh));
        await acquire.ExecuteNonQueryAsync();

        var requests = new[] { flow.Refresh(first.Refresh), flow.Refresh(first.Refresh) };
        try
        {
            await using var monitor = new NpgsqlConnection(ApiFactory.Connection);
            await monitor.OpenAsync();
            await using var waiting = new NpgsqlCommand("WITH RECURSIVE blocked(pid) AS (SELECT @pid UNION SELECT a.pid FROM pg_stat_activity a JOIN blocked b ON b.pid = ANY(pg_blocking_pids(a.pid))) SELECT count(*) FROM blocked WHERE pid <> @pid", monitor);
            waiting.Parameters.AddWithValue("pid", blocker.ProcessID);
            var deadline = DateTime.UtcNow.AddSeconds(15);
            long blocked;
            do
            {
                blocked = (long)(await waiting.ExecuteScalarAsync())!;
                if (blocked >= 2) break;
                await Task.Delay(50);
            } while (DateTime.UtcNow < deadline);
            Assert.True(blocked >= 2, $"Esperadas duas renovações bloqueadas; observadas {blocked}.");
        }
        finally
        {
            await transaction.RollbackAsync();
        }

        var responses = await Task.WhenAll(requests).WaitAsync(TimeSpan.FromSeconds(15));
        Assert.Single(responses, response => response.IsSuccessStatusCode);
        Assert.Single(responses, response => response.StatusCode == System.Net.HttpStatusCode.BadRequest);
        var rotated = await Flow.Next(responses.Single(response => response.IsSuccessStatusCode));
        Assert.Equal(System.Net.HttpStatusCode.BadRequest, (await flow.Refresh(rotated)).StatusCode);
        Assert.Equal(System.Net.HttpStatusCode.Unauthorized, (await first.Api.GetAsync("/v1/sessoes")).StatusCode);
        Assert.Equal(System.Net.HttpStatusCode.OK, (await independent.Api.GetAsync("/v1/sessoes")).StatusCode);
        Assert.True((await flow.Refresh(independent.Refresh)).IsSuccessStatusCode);
        using var scope = factory.Services.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<MeusVeiculosDbContext>();
        Assert.True(await db.Eventos.AnyAsync(x => x.Tipo == "refresh.reuso"));
    }

    [Fact]
    public async Task PostgreSQL_aplica_transacao_concorrente_com_lock()
    {
        await using var connection = new NpgsqlConnection(ApiFactory.Connection);
        await connection.OpenAsync();
        await using var transaction = await connection.BeginTransactionAsync();
        await using var lockCommand = new NpgsqlCommand("SELECT pg_advisory_xact_lock(991337)", connection, transaction);
        await lockCommand.ExecuteNonQueryAsync();
        await using var command = new NpgsqlCommand("SELECT 1", connection, transaction);
        Assert.Equal(1, await command.ExecuteScalarAsync());
        await transaction.RollbackAsync();
    }
}
