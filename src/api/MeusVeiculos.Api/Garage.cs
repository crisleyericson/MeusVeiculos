using MeusVeiculos.Contratos.Veiculos;
using MeusVeiculos.Dominio.Veiculos;
using MeusVeiculos.Infraestrutura.Persistencia;
using Microsoft.EntityFrameworkCore;

public sealed class Garage(MeusVeiculosDbContext db, Current current)
{
    IQueryable<Veiculo> Owned => db.Veiculos.Where(v => v.ProprietarioId == current.Owner);
    static VeiculoResponse Dto(Veiculo v) => new(v.Id, v.ProprietarioId, v.Placa, v.Modelo, v.Principal, v.Ativo, v.Versao, v.IdOffline);

    public static void Map(RouteGroupBuilder api)
    {
        var routes = api.MapGroup("/veiculos").RequireAuthorization();
        routes.MapGet("", async (Garage g) => (await g.Owned.AsNoTracking().ToListAsync()).Select(Dto));
        routes.MapGet("/{id:guid}", async (Guid id, Garage g) =>
            await g.Owned.AsNoTracking().SingleOrDefaultAsync(v => v.Id == id) is { } v
            ? Results.Ok(Dto(v)) : Results.NotFound()).Produces<VeiculoResponse>();
        routes.MapPost("", (CriarVeiculoRequest input, Garage g) => g.Create(input)).Produces<VeiculoResponse>(201);
        routes.MapPut("/{id:guid}", (Guid id, EditarVeiculoRequest input, Garage g) =>
            g.Update(id, input.Versao, v => v.Editar(input.Placa, input.Modelo))).Produces<VeiculoResponse>();
        routes.MapPost("/{id:guid}/principal", (Guid id, long versao, Garage g) =>
            g.Update(id, versao, v => v.DefinirPrincipal(true), true)).Produces<VeiculoResponse>();
        routes.MapPost("/{id:guid}/inativar", (Guid id, long versao, Garage g) =>
            g.Update(id, versao, v => v.Inativar())).Produces<VeiculoResponse>();
        routes.MapPost("/{id:guid}/recuperar", (Guid id, long versao, Garage g) =>
            g.Update(id, versao, v => v.Recuperar())).Produces<VeiculoResponse>();
    }

    async Task ClearPrincipal(Guid target)
    {
        await Owned.Where(v => v.Principal && v.Id != target).ExecuteUpdateAsync(set => set
            .SetProperty(v => v.Principal, false).SetProperty(v => v.Versao, v => v.Versao + 1));
    }

    async Task<IResult> Create(CriarVeiculoRequest input)
    {
        Veiculo vehicle;
        try { vehicle = new(current.Owner, input.Placa, input.Modelo, input.Principal, input.IdOffline); }
        catch (ArgumentException) { return Results.BadRequest(); }
        await using var tx = await db.Database.BeginTransactionAsync();
        if (vehicle.Principal) await ClearPrincipal(vehicle.Id);
        db.Veiculos.Add(vehicle);
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return Results.Created($"/v1/veiculos/{vehicle.Id}", Dto(vehicle));
    }

    async Task<IResult> Update(Guid id, long version, Action<Veiculo> change, bool principal = false)
    {
        await using var tx = await db.Database.BeginTransactionAsync();
        var vehicle = await Owned.SingleOrDefaultAsync(v => v.Id == id);
        if (vehicle == null) return Results.NotFound();
        if (vehicle.Versao != version) return Results.Conflict();
        try { change(vehicle); }
        catch (ArgumentException) { return Results.BadRequest(); }
        if (principal) await ClearPrincipal(id);
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return Results.Ok(Dto(vehicle));
    }
}
