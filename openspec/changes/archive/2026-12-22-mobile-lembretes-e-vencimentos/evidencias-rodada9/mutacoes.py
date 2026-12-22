#!/usr/bin/env python3
"""Mutações da Rodada 9 (reproduzível). Uso, a partir de src/mobile:

    python ../../openspec/changes/mobile-lembretes-e-vencimentos/evidencias-rodada9/mutacoes.py

Para cada mutação: aplica a substituição exata (falha se o trecho não ocorrer
exatamente o número esperado de vezes), grava o patch em patches/, executa os
testes dirigidos e exige FALHA DE TESTE (não de compilação/análise). O arquivo
original é restaurado sempre (try/finally) e a identidade final é verificada.
"""
import difflib, pathlib, re, subprocess, sys

sys.stdout.reconfigure(encoding='utf-8')

SVC = 'lib/funcionalidades/lembretes/dados/notificacoes_lembretes.dart'
LOC = 'lib/funcionalidades/lembretes/dados/lembretes_locais.dart'
TESTES = [
    'test/funcionalidades/lembretes/protocolo_falhas_cas_test.dart',
    'test/funcionalidades/lembretes/lembretes_falhas_ui_test.dart',
    'test/funcionalidades/lembretes/protocolo_revisao_test.dart',
]
UPD_REV = 'revisaoCriterios.equals(linha.revisaoCriterios) &'
PRE = 'if (revisaoEsperada != null && linha.revisaoCriterios != revisaoEsperada) {\n      throw const ConflitoRevisaoLembrete();\n    }'

# (id, descrição, arquivo, [(antigo, novo, ocorrências)])
MUTACOES = [
    ('M1', 'Reintroduz o fallback direto para o Drift quando o coordenador devolve null', SVC, [(
        'throw const FalhaProtocoloLembrete(\n        MotivoFalhaProtocolo.sessaoIndisponivel,\n      );\n    }\n    return resultado;',
        'return drift((await _lembretes.lerVigencia(lembreteId))?.lembrete.revisaoCriterios);\n    }\n    return resultado;', 1)]),
    ('M2a', 'Remove a condição de revisão dos UPDATEs (concluir/excluir/desfazer/salvar)', None, [
        (LOC, 't.revisaoCriterios.equals(linha.revisaoCriterios) &', '', 3),
        (LOC, 't.revisaoCriterios.equals(anterior!.revisaoCriterios) &', '', 1)]),
    ('M2b', 'Remove a verificação da revisão esperada na leitura (concluir/excluir/desfazer)', LOC, [(PRE, '', 3)]),
    ('M2c', 'O serviço deixa de propagar a revisão esperada ao Drift', SVC, [
        ('resultado = await drift(atual?.revisaoCriterios);', 'resultado = await drift(null);', 1)]),
    ('M3a', 'Ignora a falha de N1 (autorização nativa não fechada)', SVC, [
        ('if (!fechou) throw const FalhaProtocoloLembrete();', 'if (!fechou) {}', 1)]),
    ('M3b', 'Ignora a invalidação da sessão ocorrida após N1', SVC, [
        ('if (!aindaValido()) {\n          // Sessão invalidada durante N1', 'if (false) {\n          // Sessão invalidada durante N1', 1)]),
    ('M3c', 'Ignora a falha de autorização do coordenador (null) devolvendo sucesso silencioso', SVC, [
        ('throw const FalhaProtocoloLembrete(\n        MotivoFalhaProtocolo.sessaoIndisponivel,\n      );\n    }\n    return resultado;',
         'return null as T;\n    }\n    return resultado;', 1)]),
    ('M4a', 'Trata CAS malsucedido (0 linhas) como sucesso na camada de dados', None, [
        (LOC, 'if (concluidas != 1) throw const ConflitoRevisaoLembrete();', '', 1),
        (LOC, 'if (excluidas != 1) throw const ConflitoRevisaoLembrete();', '', 1),
        (LOC, 'if (reativadas != 1) throw const ConflitoRevisaoLembrete();', '', 1),
        (LOC, 'if (alteradas != 1) throw const ConflitoRevisaoLembrete();', '', 1)]),
    ('M4b', 'O protocolo engole ConflitoRevisaoLembrete e devolve sucesso', SVC, [
        ('          if (transicaoAberta && aindaValido()) {\n            await _resolverTransicao(lembreteId, escopoNativo);\n          }\n          rethrow;',
         '          if (transicaoAberta && aindaValido()) {\n            await _resolverTransicao(lembreteId, escopoNativo);\n          }\n          return true;', 1)]),
]

def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, shell=True, encoding='utf-8', errors='replace')

def main():
    base = pathlib.Path('.')
    out = pathlib.Path('../../openspec/changes/mobile-lembretes-e-vencimentos/evidencias-rodada9/patches')
    out.mkdir(parents=True, exist_ok=True)
    ok_total = True
    resumo = []
    for mid, desc, arq, trocas in MUTACOES:
        alvos = {}
        for t in trocas:
            if len(t) == 3:
                f, (a, n, q) = arq, t
            else:
                f, a, n, q = t
            alvos.setdefault(f, []).append((a, n, q))
        originais = {f: (base / f).read_text(encoding='utf-8') for f in alvos}
        try:
            patch = []
            for f, lista in alvos.items():
                novo = originais[f]
                for a, n, q in lista:
                    assert novo.count(a) == q, f'{mid}: {a[:50]!r} ocorre {novo.count(a)}x (esperado {q})'
                    novo = novo.replace(a, n)
                (base / f).write_text(novo, encoding='utf-8')
                patch += difflib.unified_diff(originais[f].splitlines(True), novo.splitlines(True), f'a/{f}', f'b/{f}')
            (out / f'{mid}.patch').write_text(''.join(patch), encoding='utf-8')
            an = run('flutter analyze --no-pub')
            compilou = 'error •' not in an.stdout and ' error - ' not in an.stdout
            r = run('flutter test --no-pub ' + ' '.join(TESTES))
            falhas = len(set(re.findall(r'^\d+:\d+ \+\d+ -\d+: (.*) \[E\]$', r.stdout, re.M)))
            detectada = compilou and r.returncode != 0 and falhas > 0
            ok_total &= detectada
            resumo.append((mid, desc, 'compila' if compilou else 'NÃO COMPILA', falhas, 'DETECTADA' if detectada else 'SOBREVIVEU/INVÁLIDA'))
        finally:
            for f, txt in originais.items():
                (base / f).write_text(txt, encoding='utf-8')
    for linha in resumo:
        print(' | '.join(map(str, linha)))
    print('restaurado: ' + ('sim' if all((base / f).read_text(encoding='utf-8') == originais[f] for f in originais) else 'NÃO'))
    sys.exit(0 if ok_total else 1)

main()
