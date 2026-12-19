using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace MeusVeiculos.Infraestrutura.Persistencia;

public sealed class DesignFactory : IDesignTimeDbContextFactory<MeusVeiculosDbContext>
{
    public MeusVeiculosDbContext CreateDbContext(string[] args) =>
        new(new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql().Options);
}
