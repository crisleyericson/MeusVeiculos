using MeusVeiculos.Contratos;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace MeusVeiculos.Api.Pages.Account;

public sealed class RecuperarModel(RecoveryQueue fila) : PageModel
{
    [BindProperty] public string Email { get; set; } = "";
    [BindProperty(SupportsGet = true)] public string? ReturnUrl { get; set; }
    [BindProperty(SupportsGet = true)] public bool Enviado { get; set; }

    public async Task<IActionResult> OnPostAsync()
    {
        if (ModelState.IsValid && await fila.Schedule(new Endereco(Email)) is IStatusCodeHttpResult { StatusCode: 202 })
            return RedirectToPage(new { enviado = true, returnUrl = Retorno.Validar(Url, ReturnUrl) });
        ModelState.AddModelError(string.Empty, "E-mail inválido.");
        return Page();
    }
}
