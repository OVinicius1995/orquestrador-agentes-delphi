# Casos de falha
**Objetivo:** registrar correções que viraram problema no cliente, para que uma demanda parecida seja barrada antes de planejar.

## Regra geral (vale para qualquer issue)
Se a demanda bater com **um ou mais** dos sinais abaixo, **não planejar nem alterar código**. Avisar o usuário, citar o caso de falha e aguardar o retorno do PO **escrito na issue**. Só seguir depois desse comentário. Aval verbal ou só o status da issue não bastam.

### Sinais de alerta
1. **Apagar ou limpar dados automaticamente**, principalmente sem pergunta ao usuário.
2. **Mudar um comportamento antigo e estável.** Exemplo: código de anos sem reclamação, ou regra igual em tela equivalente.
3. **Agir além do que o usuário informou na tela**, como em outras datas, outros períodos, outras agendas ou outros registros.
4. **Issue aberta sem regra de negócio escrita pelo PO**, ou com o "esperado" vindo só da interpretação de quem abriu.
5. **O "esperado" contradiz o uso real do cliente.** Exemplo: agendas abertas aos poucos, mês a mês.

### O que registrar quando um sinal bater
- No planejamento: seção "Caso de falha relacionado", com o CF e os sinais que bateram.
- Na issue (pelo usuário): pedido de confirmação ao PO com o cenário concreto do que será apagado ou mudado.
- Depois do retorno do PO: citar o comentário (autor e data) no planejamento.

## Casos

### CF-001 - ISSUE-A → ISSUE-B (Agenda: gravar apagava horários fora do período)
- **Tela:** Agenda > Manutenção de agendas e Agendamento.
- **Linha do tempo:**
  - A ISSUE-A pedia que, ao reduzir o período da agenda, o sistema removesse as datas já geradas fora do novo período.
  - A issue foi implementada sem regra escrita pelo PO. A cada Gravar, o sistema passou a apagar sozinho os horários livres fora do período informado; fechar a pergunta pelo X excluía também os pacientes.
  - Semanas depois, o cliente (que abria a agenda aos poucos, um dia ou um mês por vez) perdeu horários já abertos de outras datas. Isso gerou a **ISSUE-B**, crítica, direto no cliente.
  - A 1ª correção da ISSUE-B só colocou perguntas antes da exclusão, e a issue foi reaberta.
  - O PO definiu que a ISSUE-A foi um equívoco e que **"o sistema nunca deve alterar ou excluir horários fora da faixa informada pelo usuário"**. Foi entregue só o desfazimento da ISSUE-A.
- **Onde falhou:**
  - **Abertura:** o comportamento antigo (estável havia anos) era o correto para o uso do cliente, e a issue o tratou como bug.
  - **Aval do PO:** a regra de negócio não foi validada antes do desenvolvimento.
  - **Desenvolvimento:** a mudança foi executada sem confirmar com o PO uma exclusão automática fora do que o usuário informou (sinais 1, 2, 3 e 4).
- **Custo:**
  - impacto direto no cliente, com horários apagados;
  - uma issue crítica e uma reabertura;
  - um fluxo novo pedido pelo PO ficou parado;
  - ao desfazer, saíram também as proteções úteis que a ISSUE-A tinha trazido.
- **Regra que ficou:** gravar a agenda só mexe no período informado. Abrir o ano seguinte não pode alterar o ano atual.
- **Como evitar:** qualquer demanda que apague horários, pacientes ou a grade da agenda fora do período informado, ou que mude a regra de gravação ou exclusão da agenda, só segue com o retorno do PO na issue.
