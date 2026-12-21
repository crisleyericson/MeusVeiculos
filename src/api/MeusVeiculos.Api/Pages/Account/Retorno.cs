using Microsoft.AspNetCore.Mvc;

namespace MeusVeiculos.Api.Pages.Account;

public static class Retorno
{
    // Mesma regra do login: só a tentativa de autorização local pode virar link de volta.
    public static string? Validar(IUrlHelper url, string? returnUrl) =>
        url.IsLocalUrl(returnUrl) && returnUrl!.StartsWith("/connect/authorize?", StringComparison.OrdinalIgnoreCase)
            ? returnUrl : null;
}
