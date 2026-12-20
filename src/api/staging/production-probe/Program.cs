using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.Configuration;
using System.Security.Cryptography.X509Certificates;
using System.Reflection;

var certificate = X509CertificateLoader.LoadPkcs12FromFile("/certs/encrypt.pfx", File.ReadAllText("/run/secrets/encryption_password").Trim(), X509KeyStorageFlags.EphemeralKeySet);
var provider = DataProtectionProvider.Create(new DirectoryInfo("/app/keys"), b => b.SetApplicationName("MeusVeiculos.Api").ProtectKeysWithCertificate(certificate));
var protector = provider.CreateProtector("MeusVeiculos.Outbox.Email.v1");
if (args[0] == "protect") Console.Write(protector.Protect("conteudo-temporario"));
else if (args[0] == "unprotect") { if (protector.Unprotect(Console.ReadLine()!) != "conteudo-temporario") throw new Exception("Recovery failed"); Console.WriteLine("Recovery verified"); }
else if (args[0] == "smtp")
{
    var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string,string?> {
        ["Smtp:Host"] = "test-smtp", ["Smtp:Port"] = "2525", ["Smtp:From"] = "sender@example.invalid",
        ["Smtp:User"] = "temporary", ["Smtp:Password"] = "temporary" }).Build();
    var type = Assembly.LoadFrom("/app/MeusVeiculos.Api.dll").GetType("SmtpTls", true)!;
    var instance = Activator.CreateInstance(type, config)!;
    await (Task)type.GetMethod("Send")!.Invoke(instance, new object?[] { "recipient@example.invalid", "validation", "temporary" })!;
    Console.WriteLine("SMTP adapter completed");
}
