import 'package:flutter/material.dart';

import '../../../nucleo/identidade/conta_servico.dart';
import '../../../nucleo/visual/tema.dart';

class PaginaConta extends StatelessWidget {
  const PaginaConta({super.key, required this.titulo, required this.filho});
  final String titulo;
  final Widget filho;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ExcludeSemantics(
                child: Image.asset(
                  'assets/images/estrada-azul.png',
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),
          ),

          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Visual.margem,
              8,
              Visual.margem,
              24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Visual.azul.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(Visual.raio),
                        ),
                        child: Icon(
                          titulo.contains('senha')
                              ? Icons.lock_outline
                              : Icons.person_outline,
                          color: Visual.azulClaro,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      titulo,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    filho,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

enum CampoConta { email, token, senha, senhaAtual, novaSenha }

class FormularioConta extends StatefulWidget {
  const FormularioConta({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.campos,
    required this.botao,
    required this.sucesso,
    required this.enviar,
    this.acaoExtra,
  });
  final String titulo, descricao, botao, sucesso;
  final List<CampoConta> campos;
  final Future<ResultadoConta> Function(Map<CampoConta, String>) enviar;
  final Widget? acaoExtra;
  @override
  State<FormularioConta> createState() => _FormularioContaState();
}

class _FormularioContaState extends State<FormularioConta> {
  final _form = GlobalKey<FormState>();
  final _valores = <CampoConta, String>{};
  bool _carregando = false;
  String? _mensagem;
  bool _sucesso = false;
  final _visiveis = <CampoConta>{};

  String _rotulo(CampoConta campo) => switch (campo) {
    CampoConta.email => 'E-mail',
    CampoConta.token => 'Código recebido',
    CampoConta.senha => 'Senha',
    CampoConta.senhaAtual => 'Senha atual',
    CampoConta.novaSenha => 'Nova senha',
  };

  String? _validar(CampoConta campo, String? valor) {
    final texto = valor ?? '';
    if (texto.trim().isEmpty) return 'Preencha este campo.';
    if (campo == CampoConta.email &&
        (texto.length > 256 ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(texto.trim()))) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  Future<void> _enviar() async {
    if (_carregando || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _carregando = true;
      _mensagem = null;
    });
    ResultadoConta resultado;
    try {
      resultado = await widget.enviar(Map.unmodifiable(_valores));
    } catch (_) {
      resultado = ResultadoConta.indisponivel;
    }
    if (!mounted) return;
    setState(() {
      _carregando = false;
      _sucesso = resultado == ResultadoConta.sucesso;
      _mensagem = switch (resultado) {
        ResultadoConta.sucesso => widget.sucesso,
        ResultadoConta.invalido =>
          'Dados inválidos ou código expirado. Confira e tente novamente.',
        ResultadoConta.naoAutorizado =>
          'Sua sessão não permite esta operação. Entre novamente.',
        ResultadoConta.indisponivel =>
          'Serviço indisponível. Tente novamente mais tarde.',
        ResultadoConta.conectividade => 'Não foi possível estabelecer conexão segura. Verifique sua conexão e tente novamente.',
      };
    });
  }

  @override
  Widget build(BuildContext context) => PaginaConta(
    titulo: widget.titulo,
    filho: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.descricao, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          for (final campo in widget.campos) ...[
            Text(
              _rotulo(campo),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Semantics(
              label: _rotulo(campo),
              child: TextFormField(
                key: ValueKey(campo.name),
                decoration: InputDecoration(
                  prefixIcon: Icon(
                    campo == CampoConta.email
                        ? Icons.mail_outline
                        : campo == CampoConta.token
                        ? Icons.key_outlined
                        : Icons.lock_outline,
                  ),
                  hintText: campo == CampoConta.email ? 'seu@email.com' : null,
                  suffixIcon:
                      campo == CampoConta.senha ||
                          campo == CampoConta.senhaAtual ||
                          campo == CampoConta.novaSenha
                      ? IconButton(
                          tooltip: _visiveis.contains(campo)
                              ? 'Ocultar senha'
                              : 'Mostrar senha',
                          icon: Icon(
                            _visiveis.contains(campo)
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () => setState(() {
                            if (!_visiveis.add(campo)) _visiveis.remove(campo);
                          }),
                        )
                      : null,
                ),
                enabled: !_carregando && !_sucesso,
                keyboardType: campo == CampoConta.email
                    ? TextInputType.emailAddress
                    : TextInputType.text,
                autofillHints: campo == CampoConta.email
                    ? const [AutofillHints.email]
                    : null,
                obscureText:
                    (campo == CampoConta.senha ||
                        campo == CampoConta.senhaAtual ||
                        campo == CampoConta.novaSenha) &&
                    !_visiveis.contains(campo),
                autocorrect: false,
                validator: (v) => _validar(campo, v),
                onSaved: (v) => _valores[campo] = campo == CampoConta.email
                    ? v!.trim()
                    : v!,
              ),
            ),
            if (campo == CampoConta.senha || campo == CampoConta.novaSenha)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Use pelo menos 15 caracteres e evite senhas comuns. Máximo de 256 unidades de texto.',
                  style: TextStyle(color: Visual.secundario),
                ),
              ),
            const SizedBox(height: 16),
          ],
          if (_mensagem != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _mensagem!,
                style: TextStyle(
                  color: _sucesso
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.error,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          FilledButton(
            onPressed: _carregando || _sucesso ? null : _enviar,
            child: _carregando
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.botao),
          ),
          if (widget.acaoExtra != null) widget.acaoExtra!,
        ],
      ),
    ),
  );
}
