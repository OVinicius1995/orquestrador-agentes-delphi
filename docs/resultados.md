# Resultados: orquestração x agente único

Medição simples, feita no dia a dia de manutenção do ERP legado, para responder uma pergunta prática: **trabalhar com o orquestrador e subagentes compensa em custo, comparado a um único agente na sessão principal?**

## Como foi medido
- **Métrica:** % do limite semanal do plano do Claude ("Weekly · all models") consumido na semana, lido pouco antes do reset semanal.
- **Unidade de trabalho:** "demanda" = uma branch de issue em que houve trabalho na semana, contada pelo `git reflog` (checkouts de passagem descartados).
- **Custo por demanda:** % semanal ÷ número de demandas.
- **Duas semanas seguidas, mesmo desenvolvedor, mesmo repositório:**
  - **Semana A:** só orquestração (orquestrador + subagentes especializados).
  - **Semana B:** só agente único (sem workflows nem subagentes).

## Números

| | Semana A: orquestração | Semana B: agente único |
|---|---|---|
| % do limite semanal | 69% | 52% |
| Demandas na semana | 8 | 12 |
| % por demanda | ~8,6% | ~4,3% |
| Razão B ÷ A (custo por demanda) | 1,00 | **~0,50** |

Antes da medição, a estimativa era a oposta: uma sessão orquestrada de uma demanda tinha consumido cerca de 2 M tokens equivalentes, e uma sessão única com a mesma precisão foi **estimada** (não medida) em 1,5x a 2,5x mais cara. A medição semanal não confirmou essa estimativa: na semana com agente único, o custo por demanda ficou em torno da **metade**.

## Limites da comparação (leia antes de concluir)
- **Amostra pequena:** uma semana de cada lado.
- **Demandas diferentes:** as issues de cada semana não eram as mesmas nem tinham a mesma complexidade.
- **Contagem por reflog:** o número de demandas é inferido dos checkouts de branch e não foi conferido item a item. Com uma demanda a menos na semana B, a razão vai de ~0,50 para ~0,55.
- **Efeito aprendizado:** a semana B veio depois da A; parte do contexto (regras, telas, radar) já estava pronta.
- **Qualidade não medida aqui:** o número compara custo, não regressões evitadas, retrabalho ou achados de revisão.

## O que foi aprendido
1. **Orquestração não é automaticamente mais barata.** Cada subagente começa do zero: o briefing, a releitura de regras e de arquivos e o retorno são reprocessados. Em demandas pequenas, esse custo fixo domina.
2. **O custo vem do contexto reprocessado, não do "tamanho" do modelo.** Por isso o orquestrador ganhou regras explícitas de controle de custo:
   - **modelo por etapa:** opus só em análise, planejamento, regra de negócio e revisão; sonnet em etapas mecânicas (trocas pontuais, liberar objetos, ajustes já especificados com `arquivo:linha`); haiku em leitura de issue;
   - **plano enxuto:** agrupar mudanças pequenas do mesmo tipo e arquivo (alvo de 4 a 6 etapas), mantendo separadas as de risco;
   - **saídas filtradas:** `git diff --numstat`, `grep` com contexto, `sed -n` em faixa, nada de despejar arquivos inteiros;
   - **sessão limpa:** `/clear` entre uma issue e outra.
3. **Usar orquestração onde ela agrega.** O valor dos subagentes está em isolar raciocínio pesado (causa raiz, revisão independente) e tarefas paralelas, não em delegar toda e qualquer leitura.
4. **Medir em vez de estimar.** A estimativa inicial apontava o contrário do resultado. O [relatório semanal](../relatorio-semanal/) existe para acompanhar isso de forma contínua (consumo por issue, por modelo, por agente e orquestrado x não orquestrado).

## Próximo passo
Repetir a comparação com as regras de controle de custo ativas e com mais semanas, separando demandas por porte (pequena, média, grande).
