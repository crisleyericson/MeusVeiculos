using MeusVeiculos.Dominio.Veiculos;
using MeusVeiculos.Dominio.Identidade;
using MeusVeiculos.Infraestrutura.Identidade;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace MeusVeiculos.Infraestrutura.Persistencia;

public sealed class MeusVeiculosDbContext(DbContextOptions<MeusVeiculosDbContext> options)
    : IdentityDbContext<Usuario, Microsoft.AspNetCore.Identity.IdentityRole<Guid>, Guid>(options)
{
    public DbSet<Veiculo> Veiculos => Set<Veiculo>();
    public DbSet<Sessao> Sessoes => Set<Sessao>();
    public DbSet<Convite> Convites => Set<Convite>();
    public DbSet<Evento> Eventos => Set<Evento>();
    public DbSet<MensagemOutbox> Outbox => Set<MensagemOutbox>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);
        modelBuilder.UseOpenIddict();
        var sessao = modelBuilder.Entity<Sessao>();
        sessao.HasKey(x => x.Id);
        sessao.Property(x => x.Dispositivo).HasMaxLength(120).IsRequired();
        sessao.Property(x => x.ReautenticadaEm);
        sessao.HasIndex(x => new { x.UsuarioId, x.RevogadaEm });
        sessao.HasIndex(x => x.Autorizacao).IsUnique();
        modelBuilder.Entity<Convite>().HasIndex(x => x.Hash).IsUnique();
        modelBuilder.Entity<Convite>().Property(x => x.Encerrado).IsConcurrencyToken();
        modelBuilder.Entity<Evento>().HasIndex(x => x.Instante);
        var veiculo = modelBuilder.Entity<Veiculo>();
        veiculo.HasIndex(x => new { x.ProprietarioId, x.IdOffline }).IsUnique();
        veiculo.HasKey(x => x.Id);
        veiculo.Property(x => x.Placa).HasMaxLength(10).IsRequired();
        veiculo.Property(x => x.Modelo).HasMaxLength(120).IsRequired();
        veiculo.Property(x => x.Versao).IsConcurrencyToken();
        veiculo.HasIndex(x => new { x.ProprietarioId, x.Placa }).IsUnique();
        veiculo.HasIndex(x => new { x.ProprietarioId, x.Principal }).IsUnique().HasFilter("\"Principal\" = TRUE");
    }
}
