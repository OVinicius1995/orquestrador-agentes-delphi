---
name: radar-telas
description: Radar de historico das telas do ERP - o que ja foi alterado em cada tela, regras que nao podem ser quebradas, conflitos conhecidos e branches abertos. Consultar ANTES de planejar, analisar ou alterar qualquer tela mapeada (hoje modulo de agenda: Agendamento = TelaAgendamento e units auxiliares; Manutencao de agendas = TelaManutencaoAgenda) e sempre que o usuario disser "compare com o radar" ou "consulte o radar".
---

# Radar de telas

Objetivo: uma correcao nova nao pode desfazer outra, gerar bug novo nem ferir regra ja estabelecida na tela. O radar fica em `<pasta-do-orquestrador>\radar\` (fora do repositorio do projeto; nada dele vai para o git).

## Mapa rapido (confirme em `radar\INDEX.md`)
| Tela | Unidades | Arquivo |
|---|---|---|
| Agenda > Agendamento (exemplo ficticio) | TelaAgendamento, TelaReagendamento, `gen/classes/agenda/TabelaAgenda.pas` | `radar\exemplo\tela-exemplo.md` |

Rotinas e regras costumam ser duplicadas entre telas irmas (ex.: manutencao de agendas x agendamento): ao mexer em uma tela, consulte tambem o arquivo da outra.

## Casos de falha (sempre, mesmo em tela nao mapeada)
- Leia a secao "Casos de falha" do `radar\INDEX.md` e o arquivo de casos do modulo (hoje `radar\casos-de-falha.md`).
- Se a demanda bater com um "Sinal de alerta", o parecer comeca com **"BLOQUEIO: aguardar retorno do PO na issue"**, o caso (ex.: CF-001) e os sinais que bateram. Nenhum planejamento segue antes disso.
- Caso novo de falha (correcao que virou problema no cliente) so entra com ordem do usuario, no mesmo formato do CF-001.

## Quando consultar
- A demanda toca uma unidade ou tela do mapa (mesmo que o usuario nao avise).
- O usuario pede "compare com o radar", "consulte o radar" ou avisa que a tela ja foi mexida.
- Bug/regressao em tela mapeada: o radar mostra qual correcao anterior pode ter sido desfeita.

## Como consultar (leitura filtrada)
1. Leia `<pasta-do-orquestrador>\radar\INDEX.md` e confirme se a tela esta mapeada.
2. No arquivo da tela, localize as secoes com `Grep '^## '` e leia **por completo**, ate o inicio de "Tree por area": cobertura e data de atualizacao, "ATENCAO: branches abertos", "Regras invioláveis" e "Conflitos e regressoes conhecidas" (e, se houver, a secao de bug critico registrado no arquivo da tela).
3. Faca `Grep` pelo nome das rotinas, componentes, tabelas e issues que a tarefa vai tocar (em `<pasta-do-orquestrador>\radar`, `-r`) e leia as entradas encontradas (com `Read` e offset). Cada entrada traz sintoma, o que mudou, regra preservada, rotinas-chave, risco de regressao e issues relacionadas.
4. Confira o que e posterior ao radar: `git log --since=<data de "Atualizado em"> --no-merges --format="%h %ad %an %s" --date=short -- <unidades da tela>`. Commits novos nao registrados no radar devem ser lidos antes de alterar.
5. O radar e fonte secundaria: confirme no codigo atual (Grep no .pas) que a regra ainda esta la. Se divergir, registre a divergencia.

## Resultado esperado: "Parecer do radar"
Curto, em PORTUGUES, para entrar no briefing, no planejamento (secao "Radar consultado") e no relatorio:
- caso de falha relacionado (ou "nenhum") e, se houver, o BLOQUEIO ate o retorno do PO;
- entradas relacionadas (issue, status master/branch, regra que protege);
- regras invioláveis que a mudanca pode tocar;
- branches abertos que mexem nas mesmas rotinas (risco de conflito na integracao);
- conflitos conhecidos aplicaveis;
- riscos concretos para a mudanca proposta e como evita-los (ex.: manter `Trim`, filtro por tipo de agenda, ordem das validacoes);
- o que nao pode ser verificado ("nao determinado" no radar fica como esta).

## Atualizacao do radar (somente com aprovacao do usuario)
- Ao concluir uma tarefa em tela mapeada, redija a entrada no formato de `radar\_modelo-entrada.md` (sintoma, o que mudou, regra preservada, rotinas-chave, risco, relacionadas) e **apresente ao usuario**; so grave no radar depois do "ok".
- Ao gravar: insira a entrada na area correta da tree (e na lista da tree), acrescente linha no historico cronologico, ajuste "Regras invioláveis" e "Conflitos" se a tarefa criou ou desfez regra, atualize o status (master/branch) de entradas afetadas e a data de "Atualizado em".
- Nunca apague entrada desfeita ou substituida: registre em "Conflitos e regressoes conhecidas".
- Tela nova: so com ordem do usuario; criar arquivo no padrao do modelo e linha no mapa do `INDEX.md`.
- Status vem do git (`git merge-base --is-ancestor <commit> origin/master`), nao do Jira.
- Arquivos do radar sao UTF-8 (diferente dos .pas, que sao Windows-1252).
