using Npgsql;

namespace MeusVeiculos.Testes;

public sealed class PostgresIntegrationTests
{
    [Fact]
    public async Task Postgres_local_responde_e_suporta_transacao()
    {
        await using var connection = new NpgsqlConnection(ApiFactory.Connection);
        await connection.OpenAsync();
        await using var transaction = await connection.BeginTransactionAsync();
        await using var command = new NpgsqlCommand("SELECT 1", connection, transaction);
        Assert.Equal(1, await command.ExecuteScalarAsync());
        await transaction.RollbackAsync();
    }
}
