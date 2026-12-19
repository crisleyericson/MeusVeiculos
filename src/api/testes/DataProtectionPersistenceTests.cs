using System.Security.Cryptography;
using Microsoft.AspNetCore.DataProtection;

namespace MeusVeiculos.Testes;

public class DataProtectionPersistenceTests
{
    private const string Purpose = "MeusVeiculos.Outbox.Email.v1";

    [Fact]
    public void Chaves_persistidas_permite_recuperar_conteudo_com_novo_provedor()
    {
        var directory = new DirectoryInfo(Path.Combine(Path.GetTempPath(), "mv-keys-" + Guid.NewGuid().ToString("N")));
        try
        {
            var first = DataProtectionProvider.Create(directory, b => b.SetApplicationName("MeusVeiculos.Testes"));
            var encrypted = first.CreateProtector(Purpose).Protect("conteudo de teste");
            Assert.NotEmpty(directory.GetFiles("*.xml"));

            var restarted = DataProtectionProvider.Create(directory, b => b.SetApplicationName("MeusVeiculos.Testes"));
            Assert.Equal("conteudo de teste", restarted.CreateProtector(Purpose).Unprotect(encrypted));
        }
        finally { if (directory.Exists) directory.Delete(true); }
    }

    [Fact]
    public void Chave_indisponivel_impede_recuperacao_do_conteudo()
    {
        var firstDirectory = new DirectoryInfo(Path.Combine(Path.GetTempPath(), "mv-keys-" + Guid.NewGuid().ToString("N")));
        var secondDirectory = new DirectoryInfo(Path.Combine(Path.GetTempPath(), "mv-keys-" + Guid.NewGuid().ToString("N")));
        try
        {
            var first = DataProtectionProvider.Create(firstDirectory, b => b.SetApplicationName("MeusVeiculos.Testes"));
            var encrypted = first.CreateProtector(Purpose).Protect("conteudo de teste");
            var withoutKey = DataProtectionProvider.Create(secondDirectory, b => b.SetApplicationName("MeusVeiculos.Testes"));
            Assert.Throws<CryptographicException>(() => withoutKey.CreateProtector(Purpose).Unprotect(encrypted));
        }
        finally
        {
            if (firstDirectory.Exists) firstDirectory.Delete(true);
            if (secondDirectory.Exists) secondDirectory.Delete(true);
        }
    }
}
