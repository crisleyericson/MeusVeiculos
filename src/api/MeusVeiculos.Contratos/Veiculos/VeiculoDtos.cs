using System.Text.Json.Serialization;

namespace MeusVeiculos.Contratos.Veiculos;

public sealed record CriarVeiculoRequest(string Placa, string Modelo, bool Principal = false, Guid? IdOffline = null);
public sealed record EditarVeiculoRequest(string Placa, string Modelo, [property: JsonNumberHandling(JsonNumberHandling.Strict)] long Versao);
public sealed record VeiculoResponse(Guid Id, Guid ProprietarioId, string Placa, string Modelo, bool Principal, bool Ativo, long Versao, Guid? IdOffline = null);
