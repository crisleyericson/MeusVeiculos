using Npgsql;
using System.Net;
using System.Text.Json;
using System.Security.Cryptography;
using System.Text;

namespace MeusVeiculos.Testes;

public sealed class HttpRefreshIntegrationTests : IClassFixture<ApiFactory>
{
    private readonly ApiFactory _factory;
    public HttpRefreshIntegrationTests(ApiFactory factory) => _factory = factory;

    [Fact]
    public async Task Mesmo_refresh_persistido_e_rejeitado_sem_sessao_autenticada()
    {
        var flow = new Flow(_factory);
        await flow.Create();
        var valor = Convert.ToBase64String(RandomNumberGenerator.GetBytes(32));
        var hash = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(valor)));
        await using var db = new NpgsqlConnection(ApiFactory.Connection);
        await db.OpenAsync();
        await using var insert = new NpgsqlCommand("INSERT INTO \"RefreshTokensLegado\" (\"Id\",\"UsuarioId\",\"SessaoId\",\"FamiliaId\",\"Hash\",\"CriadoEm\",\"ExpiraEm\",\"LimiteAbsoluto\",\"Revogado\") VALUES (@id,@u,@s,@id,@hash,now(),now()+interval '30 days',now()+interval '90 days',false)", db);
        insert.Parameters.AddWithValue("id", Guid.NewGuid()); insert.Parameters.AddWithValue("u", Guid.NewGuid()); insert.Parameters.AddWithValue("s", Guid.NewGuid()); insert.Parameters.AddWithValue("hash", hash); await insert.ExecuteNonQueryAsync();
        var results = await Task.WhenAll(Enumerable.Range(0, 2).Select(_ => flow.Refresh(valor)));
        foreach (var response in results)
        {
            using (response)
            {
                Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
                var body = await response.Content.ReadFromJsonAsync<JsonElement>();
                Assert.Equal("invalid_grant", body.GetProperty("error").GetString());
            }
        }
    }
}
