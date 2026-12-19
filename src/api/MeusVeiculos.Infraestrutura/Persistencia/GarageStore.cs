using MeusVeiculos.Aplicacao.Veiculos;
using MeusVeiculos.Dominio.Veiculos;
using Microsoft.EntityFrameworkCore;

namespace MeusVeiculos.Infraestrutura.Persistencia;

public sealed class GarageStore(MeusVeiculosDbContext db) : IGarageStore
{
    IQueryable<Veiculo> Owned(Guid owner) => db.Veiculos.Where(v => v.ProprietarioId == owner);

    public async Task<IReadOnlyList<Veiculo>> List(Guid owner) => await Owned(owner).AsNoTracking().ToListAsync();
    public Task<Veiculo?> Find(Guid owner, Guid id) => Owned(owner).AsNoTracking().SingleOrDefaultAsync(v => v.Id == id);

    async Task ClearPrincipal(Guid owner, Guid target) => await Owned(owner).Where(v => v.Principal && v.Id != target)
        .ExecuteUpdateAsync(set => set.SetProperty(v => v.Principal, false).SetProperty(v => v.Versao, v => v.Versao + 1));

    public async Task Create(Guid owner, Veiculo vehicle)
    {
        await using var tx = await db.Database.BeginTransactionAsync();
        if (vehicle.Principal) await ClearPrincipal(owner, vehicle.Id);
        db.Veiculos.Add(vehicle);
        await db.SaveChangesAsync();
        await tx.CommitAsync();
    }

    public async Task<GarageUpdate> Update(Guid owner, Guid id, long version, Action<Veiculo> change, bool principal)
    {
        await using var tx = await db.Database.BeginTransactionAsync();
        var vehicle = await Owned(owner).SingleOrDefaultAsync(v => v.Id == id);
        if (vehicle == null) return new(GarageUpdateStatus.NotFound);
        if (vehicle.Versao != version) return new(GarageUpdateStatus.Conflict);
        try { change(vehicle); }
        catch (ArgumentException) { return new(GarageUpdateStatus.Invalid); }
        if (principal) await ClearPrincipal(owner, id);
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return new(GarageUpdateStatus.Updated, vehicle);
    }
}
