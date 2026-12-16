# Agenda > Agendamento (EXEMPLO FICTÍCIO)
**Unidades:** `TelaAgendamento.pas/.dfm`, `TelaReagendamento.pas/.dfm` | classes: `gen/classes/agenda/TabelaAgenda.pas`
**Cobertura:** de 2025-01-01 em diante | **Atualizado em:** 2025-06-30

> Arquivo ilustrativo: nomes, issues, datas e commits são inventados. Mostra o formato que o orquestrador e os agentes consultam antes de planejar.

## ATENÇÃO: branches abertos
- `hotfix/ISSUE-130` altera `GravarHorarios` (risco de conflito com qualquer mudança na gravação).

## Regras invioláveis
- Gravar a agenda só mexe no período informado pelo usuário (origem: CF-001, ISSUE-B).
- Busca de horários sempre filtra pelo tipo de agenda, nunca por existência de registro em outra tabela (origem: ISSUE-101).
- Código do paciente comparado com `Trim` dos dois lados (origem: ISSUE-115).

## Tree por área
├─ Gravação
│   └─ ISSUE-101 - Horários de outro tipo de agenda apareciam na grade
│         Data/autor: 2025-02-10 | dev-a
│         Commit/branch: abc1234 | hotfix/ISSUE-101 | PR #101
│         Status: na master
│         Sintoma: a grade mostrava horários de outro tipo de agenda.
│         O que mudou: filtro por tipo de agenda na query de carga da grade.
│         Regra preservada: a grade só mostra horários do tipo selecionado.
│         Rotinas-chave (grep): CarregarGrade, 'TP_AGENDA = :TP'
│         Risco de regressão: trocar o filtro por EXISTS em outra tabela volta o bug.
│         Relacionadas: ISSUE-115
├─ Reagendamento
│   └─ ISSUE-115 - Paciente não encontrado ao reagendar
│         Data/autor: 2025-04-03 | dev-b
│         Commit/branch: def5678 | hotfix/ISSUE-115 | PR #115
│         Status: na master
│         Sintoma: reagendamento falhava para códigos com espaço à direita.
│         O que mudou: comparação com Trim no código do paciente.
│         Regra preservada: comparação de código sempre com Trim.
│         Rotinas-chave (grep): LocalizarPaciente, Trim(
│         Risco de regressão: remover o Trim em refatoração.
│         Relacionadas: ISSUE-101
└─ Exclusão de horários
    └─ (sem entradas)

## Conflitos e regressões conhecidas
- ISSUE-A x ISSUE-B: a exclusão automática fora do período (ISSUE-A) foi desfeita pela ISSUE-B; ver CF-001.

## Histórico cronológico
| Data | Issue | Autor | Commit | Status |
|---|---|---|---|---|
| 2025-02-10 | ISSUE-101 | dev-a | abc1234 | na master |
| 2025-04-03 | ISSUE-115 | dev-b | def5678 | na master |
