using MeusVeiculos.Dominio.Veiculos;

namespace MeusVeiculos.Aplicacao.Veiculos;

public interface IGarageStore
{
    Task<IReadOnlyList<Veiculo>> List(Guid owner);
    Task<Veiculo?> Find(Guid owner, Guid id);
    Task Create(Guid owner, Veiculo vehicle);
    Task<GarageUpdate> Update(Guid owner, Guid id, long version, Action<Veiculo> change, bool principal);
}

public enum GarageUpdateStatus { Updated, NotFound, Conflict, Invalid }
public sealed record GarageUpdate(GarageUpdateStatus Status, Veiculo? Vehicle = null);
