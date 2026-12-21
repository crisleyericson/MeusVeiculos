using MeusVeiculos.Contratos;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace MeusVeiculos.Api.Pages.Account;

public sealed class RedefinirModel(Accounts contas) : PageModel
{
    [BindProperty] public string Email { get; set; } = "";
    [BindProperty] public string Codigo { get; set; } = "";
    [BindProperty] public string Senha { get; set; } = "";
    [BindProperty(SupportsGet = true)] public string? ReturnUrl { get; set; }
    [BindProperty(SupportsGet = true)] public bool Concluido { get; set; }

    public async Task<IActionResult> OnPostAsync()
    {
        // O código costuma ser colado do e-mail com espaços ou quebras de linha.
        var codigo = string.Concat((Codigo ?? "").Where(c => !char.IsWhiteSpace(c)));
        if (ModelState.IsValid &&
            await contas.Reset(new Aceite(Email, codigo, Senha)) is IStatusCodeHttpResult { StatusCode: 204 })
            return RedirectToPage(new { concluido = true, returnUrl = Retorno.Validar(Url, ReturnUrl) });
        ModelState.AddModelError(string.Empty, "Dados inválidos ou credencial expirada.");
        return Page();
    }
}
