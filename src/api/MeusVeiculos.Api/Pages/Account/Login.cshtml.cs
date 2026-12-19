using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using MeusVeiculos.Infraestrutura.Identidade;

namespace MeusVeiculos.Api.Pages.Account;

public sealed class LoginModel(SignInManager<Usuario> login, Audit audit) : PageModel
{
    [BindProperty] public string Email { get; set; } = "";
    [BindProperty] public string Password { get; set; } = "";

    public async Task<IActionResult> OnPostAsync(string? returnUrl = null)
    {
        if (!Url.IsLocalUrl(returnUrl) || !returnUrl!.StartsWith("/connect/authorize?", StringComparison.OrdinalIgnoreCase))
            return BadRequest();
        var user = ModelState.IsValid ? await login.UserManager.FindByEmailAsync(Email) : null;
        if (user == null || !(await login.CheckPasswordSignInAsync(user, Password, true)).Succeeded)
        {
            await audit.Write("login", "negado");
            ModelState.AddModelError(string.Empty, "Credenciais inválidas.");
            return Page();
        }
        await audit.Write("login", "ok", user.Id);
        var properties = new AuthenticationProperties();
        properties.Items["flow"] = Convite.Digest(returnUrl);
        await login.SignInAsync(user, properties);
        return LocalRedirect(returnUrl);
    }
}
