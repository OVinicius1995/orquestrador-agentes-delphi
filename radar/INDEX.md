# Radar de Telas - Índice

Registro do que já foi alterado em cada tela, para que uma nova correção não desfaça outra, não gere bug novo e não fira regra já estabelecida.

> No portfólio, o radar traz apenas um **exemplo fictício** de tela e o arquivo de casos de falha generalizado. No uso real, cada tela crítica ganha um arquivo próprio, populado a partir do histórico do git (no projeto original, ~2 anos retroativos e dezenas de entradas por tela).

## Casos de falha (consultar em TODA demanda, antes de planejar)
| Módulo | Arquivo | Casos |
|---|---|---|
| Agenda | [casos-de-falha.md](casos-de-falha.md) | CF-001: ISSUE-A → ISSUE-B (gravar a agenda apagava horários fora do período) |

Se a demanda bater com um dos "Sinais de alerta" do arquivo (apagar dados automaticamente, mudar comportamento antigo e estável, agir além do que o usuário informou, issue sem regra escrita pelo PO), **não planejar**. Avisar o usuário e aguardar o retorno do PO escrito na issue. Vale para qualquer tela, mapeada ou não.

## Quando consultar (obrigatório)
- Ao iniciar tarefa em tela listada abaixo.
- Quando o usuário pedir "compare com o radar" ou avisar que a tela já foi mexida.
- Ler o arquivo da tela inteiro: "Regras invioláveis", "Conflitos e regressões conhecidas" e a área da tree relacionada à tarefa.
- No planejamento, citar as entradas do radar relacionadas à tarefa.

## Como buscar
- Por issue: `grep -n "ISSUE-123" radar -r`
- Por rotina/unidade: `grep -n "NomeDaRotina" radar -r`
- Por área: abrir o arquivo da tela e ir à seção da tree.

## Mapa módulo > tela > arquivo

| Módulo | Tela | Radar | Unidades |
|---|---|---|---|
| Agenda (exemplo) | Agenda > Agendamento | [exemplo/tela-exemplo.md](exemplo/tela-exemplo.md) | `TelaAgendamento`, `TelaReagendamento`, `gen/classes/agenda/TabelaAgenda.pas` |

## Status dos arquivos do radar
| Arquivo | Situação |
|---|---|
| exemplo/tela-exemplo.md | exemplo fictício, só para ilustrar o formato |

## Análises de risco
Opcional: antes de liberar ou mesclar branches que toquem telas mapeadas, gerar uma análise de risco (hotspots, ordem de liberação, checklist de merge e de regressão) e registrar aqui.

## Manutenção do radar
- Ao concluir tarefa em tela mapeada, acrescentar a entrada (modelo em [_modelo-entrada.md](_modelo-entrada.md)).
- Atualizar o status (na master ou só em branch) quando o PR for mergeado.
- Se uma entrada for desfeita ou substituída por outra, registrar em "Conflitos e regressões conhecidas" em vez de apagar.
- Ao incluir tela nova, adicionar linha no mapa acima e criar o arquivo no padrão do modelo.
