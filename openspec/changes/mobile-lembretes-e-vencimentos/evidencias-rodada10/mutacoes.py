#!/usr/bin/env python3
"""Mutações da Rodada 10 (bloqueio persistente de restauração) — reproduzível.

Uso, a partir de `src/mobile` (Windows; Python 3.12+):

    python ../../openspec/changes/mobile-lembretes-e-vencimentos/evidencias-rodada10/mutacoes.py [--so M10-K1 M10-D2 ...]

Melhorias em relação à Rodada 9 (achado do Codex):
  * captura os resultados REAIS de compilação/análise e de execução de testes
    (comando, código de saída, saída integral em `logs/<id>.log`);
  * uma mutação só é DETECTADA se o código compilou/analisou sem erro, a suíte
    executou e algum teste FALHOU (erro de compilação nunca conta como detecção);
  * a linha de base (sem mutação) precisa passar antes de qualquer mutação;
  * verifica a INTEGRIDADE DE TODOS os arquivos do catálogo (SHA-256 antes e
    depois de cada mutação e ao final), não só os da última mutação;
  * cada mutação gera `patches/<id>.patch` (diff unificado a partir da raiz do
    repositório) validado com `git apply --check` (aplica no estado limpo) e
    `git apply --check -R` (o patch é exatamente a mutação aplicada).
Reaplicar manualmente: `git apply patches/<id>.patch` (raiz do repositório) e
`git apply -R patches/<id>.patch` para desfazer.
"""
import difflib
import hashlib
import pathlib
import re
import subprocess
import sys
import time

sys.stdout.reconfigure(encoding='utf-8')

AQUI = pathlib.Path(__file__).resolve().parent
MOBILE = pathlib.Path.cwd().resolve()
RAIZ = pathlib.Path(subprocess.run(['git', 'rev-parse', '--show-toplevel'], capture_output=True, text=True,
                                   cwd=MOBILE).stdout.strip())
PATCHES = AQUI / 'patches'
LOGS = AQUI / 'logs'

SVC = 'lib/funcionalidades/lembretes/dados/notificacoes_lembretes.dart'
BKP = 'lib/funcionalidades/backup/dados/backup_local.dart'
BCO = 'lib/nucleo/armazenamento/banco_local.dart'
KT = 'android/app/src/main/kotlin/com/meusveiculos/meus_veiculos/'
STORE = KT + 'NotificacoesLembretesStore.kt'
MGR = KT + 'NotificacoesLembretesManager.kt'

CMD_DART_ANALISE = 'flutter analyze --no-pub'
CMD_DART_TESTE = 'flutter test --no-pub -r expanded test/funcionalidades/lembretes/protocolo_restauracao_test.dart'
CMD_KT_TESTE = ('.\\gradlew.bat :app:testDebugUnitTest --console=plain '
                '--tests com.meusveiculos.meus_veiculos.NotificacoesLembretesRestauracaoNativeTest')

# (id, descrição, tipo, [(arquivo, antigo, novo, ocorrências)])
MUTACOES = [
    ('M10-D1', 'Ignora a falha de persistência do bloqueio (R1) e segue para o Drift', 'dart',
     [(SVC, '      if (r1 != ResultadoProtocoloRestauracao.ok) {', '      if (false) {', 1)]),
    ('M10-D2', 'Recuperação nunca cancela uma restauração não confirmada (Drift == g)', 'dart',
     [(SVC, '        if (dg == g) {\n          // Restauração NÃO confirmada', '        if (false) {\n          // Restauração NÃO confirmada', 1)]),
    ('M10-D3', 'Confirma com contador inesperado (remove a exatidão de g + 1)', 'dart',
     [(SVC, '        if (dg != g + 1) return false;\n        if (!await operar(_agendador.confirmarRestauracao)) return false;',
       '        if (!await operar(_agendador.confirmarRestauracao)) return false;', 1)]),
    ('M10-D4', 'A preparação avança geracao_reconciliada artificialmente', 'dart',
     [(SVC, '      if (modo != _ModoReconciliacao.preparar &&\n          precisaReconstruir &&', '      if (precisaReconstruir &&', 1)]),
    ('M10-D5', 'Libera o bloqueio mesmo quando a preparação falhou', 'dart',
     [(SVC, '        if (!await _executarReconciliacao(\n          aindaValido,\n          geracao,\n          escopoNativo,\n          _ModoReconciliacao.preparar,\n        )) {\n          return false;\n        }',
       '        await _executarReconciliacao(\n          aindaValido,\n          geracao,\n          escopoNativo,\n          _ModoReconciliacao.preparar,\n        );', 1)]),
    ('M10-D6', 'Remove a recuperação da restauração pendente da reconciliação', 'dart',
     [(SVC, '        if (!await _resolverRestauracaoPendente(\n          aindaValido,\n          geracao,\n          escopoNativo,\n        )) {\n          return;\n        }\n        if (!aindaValido()) return;\n        await _executarReconciliacao(',
       '        await _executarReconciliacao(', 1)]),
    ('M10-D7', 'Ignora estado incerto (divergência memória/disco) do registro nativo', 'dart',
     [(SVC, '      if (reg.incerto) {', '      if (false) {', 1)]),
    ('M10-D8', 'A preparação passa a publicar lembretes por odômetro', 'dart',
     [(SVC, 'modo == _ModoReconciliacao.preparar\n              ? const <String>{}\n              : veiculosComKm', 'veiculosComKm', 1)]),
    ('M10-D9', 'Compare-and-set do contador sempre bem-sucedido', 'dart',
     [(BCO, '    return afetadas == 1;', '    return true;', 1)]),
    ('M10-D10', 'A transação de restauração deixa de validar a geração esperada', 'dart',
     [(BKP, 'esperada: geracaoEsperada,', 'esperada: null,', 1)]),
    ('M10-K1', 'Remove a verificação do bloqueio no receiver (processarAlarmeRecebido)', 'kotlin',
     [(MGR, '            if (store.bloqueioRestauracaoAtivo(escopo)) {\n                // Restauração pendente: nenhuma publicação',
       '            if (false) {\n                // Restauração pendente: nenhuma publicação', 1)]),
    ('M10-K2', 'Remove o bloqueio de podeEntregar (defesa em profundidade)', 'kotlin',
     [(STORE, '        if (bloqueioRestauracaoAtivo(escopoConta)) return false\n        if (!prefs',
       '        if (!prefs', 1)]),
    ('M10-K3', 'R2 (confirmar) deixa de revogar as autorizações anteriores', 'kotlin',
     [(STORE, 'gravarRestauracoes(mapa) { it.putString(KEY_AUTORIZACOES, restantes.toString()) }', 'gravarRestauracoes(mapa)', 1)]),
    ('M10-K4', 'O logout (invalidarSessao) apaga a referência durável da restauração', 'kotlin',
     [(STORE, '            .putString(KEY_IDS_PENDENTES_LIMPEZA, listaIds.joinToString(","))\n            .commit()',
       '            .putString(KEY_IDS_PENDENTES_LIMPEZA, listaIds.joinToString(","))\n            .remove(KEY_RESTAURACOES)\n            .commit()', 1)]),
    ('M10-K5', 'Aceita token ausente/inválido nas operações de restauração', 'kotlin',
     [(STORE, 'if (token.isBlank() || obj.optString("token") != token) {', 'if (false) {', 1)]),
    ('M10-K6', 'Aceita callbacks de sessão anterior (sem validar escopo/geração)', 'kotlin',
     [(STORE, '        if (!sessaoCoerente(escopoConta, geracaoSessao)) {\n            return Pair(null, ResultadoRestauracao.SESSAO_INVALIDA)',
       '        if (false) {\n            return Pair(null, ResultadoRestauracao.SESSAO_INVALIDA)', 1)]),
    ('M10-K7', 'Permite liberar a partir de PREPARADA (pula R2)', 'kotlin',
     [(STORE, '            FASE_CONFIRMADA -> Unit', '            FASE_CONFIRMADA, FASE_PREPARADA -> Unit', 1)]),
    ('M10-K8', 'Cancelar a restauração deixa de rearmar os alarmes retidos (supressão)', 'kotlin',
     [(MGR, 'val resultado = store.cancelarRestauracao(escopoConta, geracaoSessao, token)\n        if (resultado == NotificacoesLembretesStore.ResultadoRestauracao.OK) {\n            retomarPendenciasInterno(context, store)\n        }',
       'val resultado = store.cancelarRestauracao(escopoConta, geracaoSessao, token)', 1)]),
    ('M10-K9', 'Rearme na sincronização deixa de ser adiado sob bloqueio (ciclo de retenção)', 'kotlin',
     [(MGR, 'if ((reg.retido || reg.esgotado) && !store.bloqueioRestauracaoAtivo(escopoConta)) {', 'if (reg.retido || reg.esgotado) {', 1)]),
    ('M10-K10', 'O boot rearma alarmes retidos sob restauração pendente', 'kotlin',
     [(MGR, '            if ((reg.retido || reg.esgotado) && store.bloqueioRestauracaoAtivo(escopoAtual)) continue\n', '', 1)]),
    ('M10-K11', 'resolverIntencao deixa de respeitar o bloqueio', 'kotlin',
     [(MGR, '            if (store.bloqueioRestauracaoAtivo(intencao.escopoConta)) {', '            if (false) {', 1)]),
    ('M10-K12', 'Falha de commit do registro deixa de sinalizar divergência memória/disco', 'kotlin',
     [(STORE, '        restauracaoDivergente = !ok', '        restauracaoDivergente = false', 1)]),
    ('M10-K13', 'iniciarTransicao (edição) deixa de respeitar o bloqueio', 'kotlin',
     [(STORE, '            if (bloqueioRestauracaoAtivo(escopoConta)) return false\n            if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false',
       '            if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false', 1)]),
    ('M10-K14', 'exibirAgora deixa de recusar publicação sob restauração pendente', 'kotlin',
     [(STORE, '        if (bloqueioRestauracaoAtivo(escopoConta)) return DiagnosticoExibicao.RESTAURACAO_PENDENTE\n', '', 1)]),
    ('M10-K15', 'R2 libera a publicação em vez de manter o bloqueio (fase PUBLICANDO)', 'kotlin',
     [(STORE, '        obj.put("fase", FASE_CONFIRMADA)', '        obj.put("fase", FASE_PUBLICANDO)', 1)]),
]


def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def run(cmd, cwd=MOBILE):
    t0 = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True, shell=True, encoding='utf-8', errors='replace', cwd=cwd)
    return r, round(time.time() - t0, 1)


def kt_cmd():
    return CMD_KT_TESTE


def executar(tipo):
    """Roda análise/compilação e testes; devolve (compilou, rodou, falhas, log)."""
    log = []
    if tipo == 'dart':
        a, ta = run(CMD_DART_ANALISE)
        log.append(f'$ {CMD_DART_ANALISE}\n[exit {a.returncode}] [{ta}s]\n{a.stdout}{a.stderr}')
        compilou = ' error - ' not in a.stdout and 'error •' not in a.stdout
        if not compilou:
            return False, False, 0, '\n'.join(log), -1
        t, tt = run(CMD_DART_TESTE)
        log.append(f'$ {CMD_DART_TESTE}\n[exit {t.returncode}] [{tt}s]\n{t.stdout}{t.stderr}')
        falhas = len(set(re.findall(r'^\d+:\d+ \+\d+ -\d+: (.*) \[E\]$', t.stdout, re.M)))
        rodou = bool(re.search(r'^\d+:\d+ \+\d+', t.stdout, re.M))
        return True, rodou and t.returncode != 0, falhas, '\n'.join(log), t.returncode
    t, tt = run(kt_cmd(), cwd=MOBILE / 'android')
    saida = t.stdout + t.stderr
    log.append(f'$ {kt_cmd()}\n[exit {t.returncode}] [{tt}s]\n{saida}')
    compilou = not re.search(r'^e: file:', saida, re.M) and 'Compilation error' not in saida
    falhas = len(set(re.findall(r'^(\S+ > \S+) FAILED$', saida, re.M)))
    rodou = ('tests completed' in saida) or ('BUILD SUCCESSFUL' in saida)
    return compilou, compilou and rodou and t.returncode != 0, falhas, '\n'.join(log), t.returncode


def main():
    so = set(sys.argv[sys.argv.index('--so') + 1:]) if '--so' in sys.argv else None
    PATCHES.mkdir(parents=True, exist_ok=True)
    LOGS.mkdir(parents=True, exist_ok=True)

    arquivos = sorted({f for _, _, _, trocas in MUTACOES for f, _, _, _ in trocas})
    base = {f: (MOBILE / f).read_bytes() for f in arquivos}
    hashes = {f: sha(MOBILE / f) for f in arquivos}
    integridade = ['# SHA-256 dos arquivos do catálogo (linha de base)'] + [f'{h}  {f}' for f, h in hashes.items()]

    def verificar(contexto):
        for f in arquivos:
            if sha(MOBILE / f) != hashes[f]:
                raise SystemExit(f'INTEGRIDADE VIOLADA ({contexto}): {f}')

    # Pré-validação: todos os trechos existem exatamente o número esperado de vezes.
    for mid, _, _, trocas in MUTACOES:
        for f, a, _, q in trocas:
            txt = base[f].decode('utf-8').replace('\r\n', '\n')
            if txt.count(a) != q:
                raise SystemExit(f'{mid}: trecho ocorre {txt.count(a)}x (esperado {q}) em {f}: {a[:60]!r}')

    cab = [f'# Mutações da Rodada 10 — {time.strftime("%Y-%m-%d %H:%M:%S")}',
           f'comando dart (análise): {CMD_DART_ANALISE}', f'comando dart (testes): {CMD_DART_TESTE}',
           f'comando kotlin (em src/mobile/android): {CMD_KT_TESTE}', '']

    # Linha de base: precisa passar.
    for tipo in ('dart', 'kotlin'):
        res = executar(tipo)
        compilou, _, falhas, log, codigo = res[0], res[1], res[2], res[3], res[4]
        (LOGS / f'baseline-{tipo}.log').write_text(log, encoding='utf-8')
        if not compilou or codigo != 0:
            raise SystemExit(f'LINHA DE BASE {tipo} falhou (exit {codigo}); ver logs/baseline-{tipo}.log')
        cab.append(f'baseline {tipo}: compila, exit {codigo}, falhas {falhas}')
    verificar('após baseline')

    resumo, ok_total = [], True
    for mid, desc, tipo, trocas in MUTACOES:
        if so and mid not in so:
            continue
        verificar(f'antes de {mid}')
        novos, patch = {}, []
        for f, a, n, q in trocas:
            orig = base[f].decode('utf-8')
            crlf = '\r\n' in orig
            txt = novos.get(f, orig.replace('\r\n', '\n'))
            txt = txt.replace(a, n)
            novos[f] = txt
        for f, txt in novos.items():
            novo = txt.replace('\n', '\r\n') if b'\r\n' in base[f] else txt
            rel = (MOBILE / f).relative_to(RAIZ).as_posix()
            patch += difflib.unified_diff(base[f].decode('utf-8').splitlines(True), novo.splitlines(True),
                                          f'a/{rel}', f'b/{rel}')
            novos[f] = novo
        pf = PATCHES / f'{mid}.patch'
        pf.write_text(''.join(patch), encoding='utf-8', newline='')
        chk = subprocess.run(['git', 'apply', '--check', str(pf)], cwd=RAIZ, capture_output=True, text=True)
        try:
            for f, novo in novos.items():
                (MOBILE / f).write_bytes(novo.encode('utf-8'))
            rev = subprocess.run(['git', 'apply', '--check', '-R', str(pf)], cwd=RAIZ, capture_output=True, text=True)
            res = executar(tipo)
            compilou, detectada_bruta, falhas, log, codigo = res[0], res[1], res[2], res[3], res[4]
        finally:
            for f in novos:
                (MOBILE / f).write_bytes(base[f])
        verificar(f'após {mid}')  # TODOS os arquivos do catálogo, não só os da mutação
        (LOGS / f'{mid}.log').write_text(
            f'# {mid}: {desc}\npatch aplicável ao estado limpo (git apply --check): {"sim" if chk.returncode == 0 else "NÃO " + chk.stderr}\n'
            f'patch reversível sobre a mutação (git apply --check -R): {"sim" if rev.returncode == 0 else "NÃO " + rev.stderr}\n\n{log}',
            encoding='utf-8')
        reprodutivel = chk.returncode == 0 and rev.returncode == 0
        detectada = detectada_bruta and falhas > 0 and reprodutivel
        ok_total &= detectada
        resumo.append(f'{mid} | {tipo} | {desc} | {"compila" if compilou else "NÃO COMPILA"} | exit {codigo} | '
                      f'falhas {falhas} | patch {"ok" if reprodutivel else "INVÁLIDO"} | '
                      f'{"DETECTADA" if detectada else "SOBREVIVEU/INVÁLIDA"}')
        print(resumo[-1], flush=True)

    integridade.append('')
    integridade.append('# Verificação final: todos os arquivos do catálogo idênticos à linha de base')
    verificar('final')
    integridade += [f'{sha(MOBILE / f)}  {f}  OK' for f in arquivos]
    (AQUI / 'integridade.txt').write_text('\n'.join(integridade) + '\n', encoding='utf-8')
    (AQUI / 'resultado-mutacoes.txt').write_text('\n'.join(cab + resumo + ['', 'restaurado: sim (SHA-256 conferido)']) + '\n',
                                                 encoding='utf-8')
    print('restaurado: sim')
    sys.exit(0 if ok_total else 1)


main()
