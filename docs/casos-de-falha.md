# Casos de falha: a origem da "trava do PO"

## Resumo
Uma correção tecnicamente correta pode estar **errada para o negócio**. A trava do PO é a regra que impede o orquestrador de planejar quando a issue tem cara de "mudança de regra disfarçada de bug". Ela nasceu de um caso real, contado aqui de forma genérica.

## A história
1. **A issue.** Uma issue pedia que, ao reduzir o período de uma agenda, o sistema removesse automaticamente os horários já gerados fora do novo período. O texto tratava o comportamento existente como defeito.
2. **A implementação.** Não havia regra escrita pelo PO. A mudança foi implementada como pedida: a cada "Gravar", o sistema passou a apagar sozinho os horários livres fora do período informado, e um caminho da pergunta de confirmação acabava excluindo também horários com pacientes.
3. **O problema no cliente.** O cliente abria a agenda aos poucos (um dia, um mês por vez). Ao gravar um período novo, perdia os horários já abertos de outras datas. Isso virou uma issue crítica, direto no cliente.
4. **A primeira correção não resolveu.** Ela só acrescentou perguntas antes da exclusão; a issue foi reaberta.
5. **A decisão.** O PO definiu que a issue original tinha sido um equívoco: **o sistema nunca deve alterar ou excluir horários fora da faixa informada pelo usuário.** A entrega final foi o desfazimento da mudança original, em outra issue.

## Onde o processo falhou
- **Abertura:** o comportamento antigo, estável havia anos, era o correto para o uso real do cliente.
- **Aval do PO:** a regra não foi validada antes do desenvolvimento.
- **Desenvolvimento:** uma exclusão automática, fora do que o usuário informou na tela, foi feita sem confirmação escrita.

## Custo
- dados apagados no cliente;
- uma issue crítica e uma reabertura;
- trabalho novo parado enquanto se corrigia o anterior;
- ao desfazer, saíram junto proteções úteis que a mudança original tinha trazido.

## A trava que ficou no orquestrador
Em **toda** demanda, antes de investigar a fundo e antes de planejar, o orquestrador compara a issue (e o resumo do `leitor-issue`) com os sinais de alerta de [`radar/casos-de-falha.md`](../radar/casos-de-falha.md):

1. apagar ou limpar dados automaticamente;
2. mudar comportamento antigo e estável;
3. agir além do que o usuário informou na tela (outras datas, períodos, registros);
4. issue sem regra de negócio escrita pelo PO;
5. "esperado" que contradiz o uso real do cliente.

Se um sinal bater, o orquestrador **para**: informa o caso relacionado, os sinais e o cenário concreto do que seria apagado ou mudado, e pede o retorno do PO **escrito na issue**. Aval verbal não basta. Quando o retorno chega, o comentário (autor e data) é citado na seção "Caso de falha relacionado" do planejamento. Se o usuário decidir seguir sem o PO, isso também fica registrado.

O `leitor-issue` ajuda: além do resumo, ele informa se há regra escrita pelo PO e marca, como fato, os sinais de alerta presentes no texto da issue.

## Por que isso é importante num orquestrador de agentes de IA
Agentes são bons em executar exatamente o que a issue pede. Esse é justamente o risco: a IA não questiona uma regra de negócio mal escrita. A trava transforma uma lição cara em uma verificação automática e barata, feita antes de qualquer linha de código.
