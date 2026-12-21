// Melhorias progressivas: os formulários funcionam sem este arquivo.
for (const botao of document.querySelectorAll('[data-ver]')) {
    const campo = document.getElementById(botao.dataset.ver);
    const definir = visivel => {
        campo.type = visivel ? 'text' : 'password';
        botao.setAttribute('aria-pressed', visivel);
        botao.setAttribute('aria-label', visivel ? 'Ocultar senha' : 'Mostrar senha');
    };
    botao.hidden = false;
    botao.addEventListener('click', () => definir(campo.type === 'password'));
    // Volta a ocultar no envio para o gerenciador de senhas reconhecer o campo.
    campo.form.addEventListener('submit', () => definir(false));
}

for (const formulario of document.querySelectorAll('form')) {
    const botao = formulario.querySelector('[data-enviando]');
    const texto = botao.querySelector('span');
    const original = texto.textContent;
    const carregar = ativo => {
        botao.disabled = ativo;
        botao.classList.toggle('enviando', ativo);
        formulario.setAttribute('aria-busy', ativo);
        texto.textContent = ativo ? botao.dataset.enviando : original;
    };
    formulario.addEventListener('submit', evento => {
        if (botao.disabled) return evento.preventDefault();
        // O erro da tentativa anterior não vale para a que está sendo enviada.
        document.querySelector('.aviso.erro')?.remove();
        formulario.classList.remove('com-erro');
        carregar(true);
    });
    // Restaura o botão quando a página volta pelo histórico.
    window.addEventListener('pageshow', () => carregar(false));
}

// Reaproveita o e-mail entre login, pedido de código e redefinição. Fica só nesta aba
// (nunca na URL) e o campo continua editável.
const email = document.getElementById('Email');
if (email) {
    try {
        if (!email.value) email.value = sessionStorage.getItem('mv-email') ?? '';
        const guardar = () => sessionStorage.setItem('mv-email', email.value);
        email.addEventListener('input', guardar);
        email.form.addEventListener('submit', guardar);
    } catch { /* armazenamento bloqueado: o campo só não vem preenchido */ }
}

// Navegadores que não redimensionam o conteúdo ao abrir o teclado (iOS).
window.visualViewport?.addEventListener('resize', () =>
    document.documentElement.classList.toggle('teclado', window.visualViewport.height < window.innerHeight * 0.75));
