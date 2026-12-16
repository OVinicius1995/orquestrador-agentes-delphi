# Resultados: orquestração x agente único

Registro feito no dia a dia de manutenção do ERP legado, para responder uma pergunta prática: **trabalhar com o orquestrador e subagentes compensa, comparado a um único agente na sessão principal?**

## Custo por demanda

| Cenário | Tokens equivalentes |
|---|---|
| Sessão orquestrada (medido) | ~2,0 a 2,2 M |
| Sessão única, mesma demanda (estimado) | ~3 a 5 M |

Com esses números, a sessão única sai de **1,4x a 2,5x mais cara**, ou seja, o orquestrador economiza de **~27% a ~60%** por demanda.

- O consumo da sessão orquestrada foi medido.
- O da sessão única é uma **estimativa** para a mesma demanda com a mesma precisão; ela não foi executada lado a lado.

## Qualidade e prazo

Além do custo, o ganho mais visível foi na entrega:

- **Issue entregue completa:** o fluxo de investigação, plano aprovado e revisão final fecha os GAPs antes do commit.
- **Sem apontamentos na revisão:** as entregas feitas com o orquestrador passaram pela revisão automatizada (CodeRabbit) e pelo tech lead sem apontamentos.
- **Nenhum "review failed":** nenhuma liberação feita com o orquestrador voltou reprovada na revisão.
- **Prazo de entrega menor:** menos idas e vindas de revisão e de retrabalho.

Esses pontos vêm do acompanhamento das entregas, sem uma contagem formal publicada aqui.

## Medição inicial por semana (não comparável)

Antes do registro por demanda, houve uma comparação pelo % do limite semanal do plano ("Weekly · all models"), lido pouco antes do reset, com as demandas contadas pelo `git reflog`:

| | Semana A: orquestração | Semana B: agente único |
|---|---|---|
| % do limite semanal | 69% | 52% |
| Demandas na semana | 8 | 12 |
| % por demanda | ~8,6% | ~4,3% |

Essa medição **não serve para comparar** os dois modos:
- **Volume e porte diferentes:** a semana A teve muita demanda pesada; na semana B já não havia demandas pendentes do mesmo nível de trabalho.
- **Unidade fraca:** "demanda" contada por checkout de branch trata uma correção de uma linha e uma issue de vários dias como iguais.
- **Amostra pequena:** uma semana de cada lado, em sequência, com efeito aprendizado (a semana B herdou regras, telas e radar já prontos).

Por isso o registro passou a ser feito **por demanda**, comparando o mesmo trabalho.

## O que foi aprendido
1. **O custo vem do contexto reprocessado, não do "tamanho" do modelo.** Cada subagente começa do zero: briefing, releitura de regras e de arquivos e retorno são reprocessados. Por isso o orquestrador tem regras explícitas de controle de custo:
   - **modelo por etapa:** opus só em análise, planejamento, regra de negócio e revisão; sonnet em etapas mecânicas (trocas pontuais, liberar objetos, ajustes já especificados com `arquivo:linha`); haiku em leitura de issue;
   - **plano enxuto:** agrupar mudanças pequenas do mesmo tipo e arquivo (alvo de 4 a 6 etapas), mantendo separadas as de risco;
   - **saídas filtradas:** `git diff --numstat`, `grep` com contexto, `sed -n` em faixa, nada de despejar arquivos inteiros;
   - **sessão limpa:** `/clear` entre uma issue e outra.
2. **Usar orquestração onde ela agrega.** O valor dos subagentes está em isolar raciocínio pesado (causa raiz, revisão independente) e tarefas paralelas, não em delegar toda e qualquer leitura.
3. **Comparar o mesmo trabalho.** Medir por semana mistura demandas de porte diferente; a comparação útil é por demanda. O [relatório semanal](../relatorio-semanal/) acompanha o consumo por issue, por modelo, por agente e orquestrado x não orquestrado.

## Próximo passo
Executar a mesma demanda nos dois modos para trocar a estimativa da sessão única por uma medição, e registrar mais demandas separadas por porte (pequena, média, grande).
