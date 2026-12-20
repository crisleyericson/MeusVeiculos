global using Microsoft.Extensions.DependencyInjection;
global using Microsoft.EntityFrameworkCore;
global using MeusVeiculos.Infraestrutura.Persistencia;
global using System.Net.Http.Json;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using Microsoft.Extensions.Configuration;
using Microsoft.AspNetCore.Mvc.Testing;
using Npgsql;

namespace MeusVeiculos.Testes;

public class ApiFactory : WebApplicationFactory<Program>
{
    // Cria um banco Postgres novo (nome único) e já migrado. Reaproveitado pelo `Database`
    // estático abaixo (compartilhado pelo processo de teste, como antes) e por qualquer
    // subclasse que precise de um banco isolado e exclusivo (ex.: BootstrapFactory).
    protected static string CreateDatabase()
    {
        var connection = new NpgsqlConnectionStringBuilder
        {
            Host = Environment.GetEnvironmentVariable("TEST_PG_HOST") ?? "127.0.0.1", Port = int.Parse(Environment.GetEnvironmentVariable("PG_PORT") ?? "54329"),
            Database = "mv_test_" + Guid.NewGuid().ToString("N"), Username = Environment.GetEnvironmentVariable("TEST_PG_USER") ?? "meusveiculos",
            Password = Environment.GetEnvironmentVariable("POSTGRES_PASSWORD") ?? throw new InvalidOperationException("Configure PostgreSQL local.")
        };
        using var db = new MeusVeiculosDbContext(new DbContextOptionsBuilder<MeusVeiculosDbContext>().UseNpgsql(connection.ConnectionString).Options);
        db.Database.Migrate();
        return connection.ConnectionString;
    }
    static readonly Lazy<string> Database = new(CreateDatabase);
    static readonly IDataProtectionProvider TestProtection = new EphemeralDataProtectionProvider();
    public static string Connection => Database.Value;
    public static int MailPort => int.Parse(Environment.GetEnvironmentVariable("MAIL_PORT") ?? "8025");

    public ApiFactory() => ClientOptions.BaseAddress = new Uri("https://localhost");

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing").UseSetting("ConnectionStrings:DefaultConnection", Connection)
            .UseSetting("Mailpit:Port", Environment.GetEnvironmentVariable("SMTP_PORT") ?? "1025");
        if (Environment.GetEnvironmentVariable("TEST_SECURE_SMTP") == "1")
        {
            builder.ConfigureServices(services => services.Replace(ServiceDescriptor.Scoped<IMail>(_ =>
                new SmtpTls(new Microsoft.Extensions.Configuration.ConfigurationBuilder().AddInMemoryCollection(
                    new Dictionary<string, string?> {
                        ["Smtp:Host"] = "mailpit", ["Smtp:Port"] = "1025", ["Smtp:From"] = "test@example.invalid",
                        ["Smtp:User"] = "test", ["Smtp:Password"] = File.ReadAllText("/run/secrets/smtp_password").Trim()
                    }).Build()))));
        }
        builder.ConfigureServices(services =>
            services.Replace(ServiceDescriptor.Singleton<IDataProtectionProvider>(TestProtection)));
    }
}
