# Modelo de arquivo de tela e de entrada

## Esqueleto do arquivo de tela

```markdown
# [Módulo] > [Menu] > [Tela]
**Unidades:** `TelaExemplo.pas/.dfm` (TFTelaExemplo) | classes: `gen/classes/.../Classe.pas`
**Cobertura:** de AAAA-MM-DD em diante | **Atualizado em:** AAAA-MM-DD

## Regras invioláveis
- [regra de negócio que nenhuma alteração pode quebrar] (origem: ISSUE-123)

## Tree por área
├─ [Área 1: ex. Gravação]
│   ├─ [entrada]
│   └─ [entrada]
├─ [Área 2: ex. Reagendamento]
└─ [Área n]

## Conflitos e regressões conhecidas
- ISSUE-A x ISSUE-B: [o que colide ou o que uma desfez da outra]

## Histórico cronológico
| Data | Issue | Autor | Commit | Status |
|---|---|---|---|---|
```

## Entrada (uma por issue, dentro da área da tree)

```markdown
├─ ISSUE-123 - [título curto]
│     Data/autor: AAAA-MM-DD | nome
│     Commit/branch: hash | hotfix/ISSUE-123 | PR #NNNNN
│     Status: na master | só em branch | rejeitada/substituída por ISSUE-X
│     Sintoma: [o que o cliente via]
│     O que mudou: [resumo técnico objetivo]
│     Regra preservada: [regra que a correção estabelece/mantém]
│     Rotinas-chave (grep): NomeRotina, NomeComponente, 'trecho de SQL'
│     Risco de regressão: [o que pode ser desfeito/quebrado por outra mudança]
│     Relacionadas: ISSUE-X, ISSUE-Y
```

## Regras de preenchimento
- Uma entrada por issue; issues que dividem branch ou código apontam umas para as outras em "Relacionadas".
- "Status" sempre reflete a master real (verificar com `git merge-base --is-ancestor`), não o status do Jira.
- "Rotinas-chave" deve permitir achar o trecho com grep; não colar código.
- Linguagem objetiva, sem opinião; fatos verificáveis no git ou no planejamento.
- Em conflito entre fontes (Jira x git x planejamento), registrar a divergência em "Conflitos e regressões conhecidas".
