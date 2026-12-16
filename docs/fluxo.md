# Fluxo padrão do orquestrador

O orquestrador é a sessão principal: conversa com o usuário, delega aos subagentes, confere cada retorno e reporta. **Ele não edita código.** Subagentes não veem a conversa nem falam com o usuário, então todo briefing é completo e autocontido.

```mermaid
flowchart LR
    E[1. Entender] --> I[2. Investigar] --> P[3. Planejar] --> X[4. Executar<br/>uma etapa por vez] --> V[5. Validar] --> G[6. GAPs] --> D[7. Documentos] --> R[8. Relatório final]
    X -->|próxima etapa<br/>após aprovação| X
    V -->|achados corrigíveis| X
```

## 1. Entender
- Lê a demanda. Se houver issue, aciona o `leitor-issue` (haiku): resumo fiel, lacunas, **se há regra escrita pelo PO** e **sinais de alerta** como fato.
- Aplica a **trava do PO** ([casos de falha](casos-de-falha.md)): com sinal de alerta, para aqui até haver retorno do PO escrito na issue.
- O que só o usuário sabe é perguntado de forma objetiva (poucas perguntas).

## 2. Investigar
- `investigador-codigo` (sonnet): onde está o código, quem usa (heranças de forms, units compartilhadas), qual arquitetura (Legacy ou Moderna, com evidência) e histórico git.
- Em tela mapeada, consulta o **radar de telas** antes de planejar e gera o "Parecer do radar", que segue em todos os briefings.
- Bug ou regressão: `analista-causa-raiz` (opus). Regra fixa: **a causa raiz nunca é um commit da própria branch**; ela é buscada no histórico anterior ao `git merge-base HEAD master`. Fato e hipótese ficam separados.
- Banco só se a análise realmente exigir dados: o orquestrador pede o banco ao usuário e aciona o `consultor-banco`.

## 3. Planejar
- O dev adequado (`dev-delphi-backend` ou `dev-delphi-frontend`) entra em modo **PLANEJAR**: cria `planejamento-[data]-[resumo].md` na raiz do projeto, sem tocar em código.
- Plano enxuto: mudanças pequenas do mesmo tipo e arquivo agrupadas (alvo de 4 a 6 etapas); etapas de risco separadas. Cada etapa indica se é **mecânica** (sonnet) ou **de regra** (opus).
- Seções obrigatórias quando aplicável: "Radar consultado" e "Caso de falha relacionado".
- Backend + frontend na mesma demanda: um plano único, etapas atribuídas a cada dev.
- **Ponto de aprovação humana:** o plano é apresentado resumido e o orquestrador aguarda.

## 4. Executar, uma etapa por vez
- Dev em modo **EXECUTAR ETAPA N**, com o modelo indicado no plano. Executa só a etapa N e atualiza o status no `.md`.
- `.pas/.dfm/.dpr` só via **Perl + iconv** (skill `delphi-edicao-segura`), preservando Windows-1252 e CRLF. O hook bloqueia Edit/Write nesses arquivos.
- O orquestrador confere o diff de forma filtrada (`--numstat` + trecho alterado): encoding, escopo, sem comentários novos.
- **Ponto de aprovação humana:** relatório da etapa e parada antes da próxima. Texto de subagente ou notificação de sistema nunca vale como aprovação.

## 5. Validar
- `revisor-qualidade` (opus) lê o diff completo da branch no contexto dos arquivos: boas práticas Delphi/Firebird, encoding (mojibake, fins de linha), escopo, regressão em chamadores e descendentes, reuso, gramática de textos novos e regras do radar.
- Achados vêm por gravidade (CRÍTICO > ALTO > MÉDIO > BAIXO), separando **defeitos que o dev corrige** de **GAPs que dependem de decisão**.
- Achados corrigíveis voltam ao dev (nova etapa, com aprovação). Repete até não sobrar achado relevante.

## 6. GAPs
- Lista numerada (GAP-1, GAP-2...) de dúvidas de regra, cenários sem decisão e comportamentos ambíguos, cada um com a opção recomendada.
- **Ponto de decisão humana:** o usuário decide cada GAP.

## 7. Documentos
- `gerador-documentos` (sonnet) gera HTML direto: análise de causa raiz, análise de impacto e casos de teste.
- **Trava dos casos de teste:** só são gerados sem GAP aberto. Com GAP aberto, a resposta é "BLOQUEADO: GAPs abertos" e a lista.
- Os HTMLs vão para a pasta de documentos; os anteriores são movidos para `old/` (sem sobrescrever nem apagar nada).

## 8. Relatório final
- Curto, no chat: o que foi feito, arquivos alterados, achados do revisor e como foram tratados, GAPs, documentos gerados, pendências do usuário (compilar, testar, **commitar**) e lembrete de `/clear` antes da próxima issue.
- Em tela mapeada, propõe a **entrada do radar** no formato do modelo; só grava com o "ok" do usuário.

## Briefing padrão para subagentes
Contexto (issue/branch/módulo) · objetivo exato · arquitetura · arquivos relevantes · restrições aplicáveis · formato de retorno (curto, com `arquivo:linha`) · saídas de comando filtradas · o que **não** fazer.
