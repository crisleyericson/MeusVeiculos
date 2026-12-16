---
quick_id: 261215-rra
status: complete
phase: 03-edicao-e-veiculo-principal
commits: 1
key_files:
  modified:
    - src/mobile/lib/funcionalidades/veiculos/apresentacao/detalhes_veiculo_page.dart
    - src/mobile/test/funcionalidades/veiculos/detalhes_veiculo_page_test.dart
actuals:
  tasks: 1
  commits: 1
---

# Quick Task 261215-rra Summary

Corrigida a mensagem inalcançável de substituição do veículo principal, distinguindo a existência de outro principal antes de abrir a confirmação.

## Implementação

- A ação continua disponível somente para veículo ativo não principal.
- A confirmação consulta os veículos ativos e exibe `Substituir veículo principal?` somente quando há outro principal.
- Decisões D-13/D-14/D-21 e o fluxo existente de cancelar/confirmar foram preservados.
- Nenhuma alteração em STATE.md ou ROADMAP.md.

## Verificação

- `cd src/mobile && flutter test test/funcionalidades/veiculos/detalhes_veiculo_page_test.dart`: PASS (2 testes).
- O teste widget cobre mensagem de substituição, cancelamento sem chamada e confirmação com chamada.

## Deviations from Plan

None — correção restrita ao achado confirmado.

## Self-Check: PASSED

- Commit da correção contém os dois arquivos de código/teste.
- Summary registrado no mesmo commit atômico.
