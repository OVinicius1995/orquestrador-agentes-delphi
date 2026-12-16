# Orquestrador de agentes para manutenção de ERP Delphi legado

Orquestrador de agentes para o [Claude Code](https://docs.claude.com/en/docs/claude-code), montado por um desenvolvedor de uma equipe Delphi para o trabalho diário de manutenção de um **ERP hospitalar legado** (Delphi XE2 + Firebird). O **orquestrador** conversa com o usuário e delega a **8 subagentes especializados**, escolhendo o modelo pelo peso de cada tarefa, com **aprovação humana explícita** em cada etapa e **travas automáticas** (hooks) para o que não pode dar errado.

Autor: Vinícius Oliveira.

> Todo o conteúdo foi anonimizado: nomes de empresa, produto, telas, tabelas, issues, pessoas e infraestrutura foram substituídos por nomes genéricos. As regras e a lógica dos agentes são as usadas no dia a dia.

## Destaques

- **Aprovação humana por etapa.** Nenhuma linha de código muda sem um plano aprovado, e cada etapa para e espera o "ok" do usuário. Relatório de subagente nunca conta como aprovação.
- **Hooks de bloqueio.** Commit e push são do humano; arquivos Delphi só são editados preservando Windows-1252 e CRLF; escrita no banco pede confirmação e `UPDATE`/`DELETE` sem `WHERE` é barrado.
- **Trava do PO.** Nascida de um caso real em que uma correção apagou dados do cliente: se a issue tem cara de mudança de regra disfarçada de bug, o orquestrador para e exige o retorno do PO por escrito.
- **Mais barato e sem retrabalho.** Uma demanda orquestrada custa ~2,0 a 2,2 M tokens, contra ~3 a 5 M estimados em sessão única, e as entregas passam pela revisão sem apontamentos. Um relatório semanal acompanha o consumo por issue, modelo e agente.

## Sumário

[Problema](#problema) · [Solução](#solução) · [Equipe](#equipe) · [Regras e travas](#regras-e-travas) · [Radar de telas](#radar-de-telas) · [Controle de custo](#controle-de-custo) · [Resultados](#resultados) · [Estrutura](#estrutura) · [Como usar](#como-usar) · [Limites](#limites) · [English summary](#english-summary)

---

## Problema

- **Código legado grande e com duas arquiteturas convivendo.** Telas **Legacy** (queries direto no formulário) ao lado de código **Moderno** (Spring4D, ORM, repositories e services). Uma correção precisa seguir a arquitetura que já existe naquele trecho.
- **Encoding frágil.** Os fontes `.pas/.dfm` são Windows-1252 com CRLF. As ferramentas padrão de edição de um agente gravam UTF-8 e corrompem acentos em mensagens de tela, gerando diffs sujos e bugs visíveis ao usuário.
- **Regressões entre correções.** Telas críticas (como a agenda) recebem muitas issues ao longo dos anos; uma correção nova pode desfazer outra ou ferir uma regra que só existe na cabeça de quem mexeu antes.
- **Regra de negócio mal especificada.** Um agente executa exatamente o que a issue pede, inclusive quando a issue está errada. Um caso real (contado em [docs/casos-de-falha.md](docs/casos-de-falha.md)) apagou dados do cliente e precisou ser revertido.
- **Custo.** Usar o modelo mais forte para tudo, reprocessar contexto e despejar arquivos inteiros consome rápido o limite semanal do plano.

## Solução

Um plugin do Claude Code com:

- **orquestrador** que conduz o fluxo (entender → investigar → planejar → executar → validar → GAPs → documentos) e nunca edita código;
- **8 subagentes** com escopo, ferramentas e modelo próprios;
- **skills** com o conhecimento do projeto (regras, edição segura, boas práticas, padrões modernos, radar de telas, revisão gramatical);
- **hooks** que bloqueiam commit/push, edição insegura de arquivos Delphi e escrita perigosa no banco;
- **radar de telas** e **casos de falha** consultados antes de planejar.

```mermaid
flowchart TD
    U([Usuário]) <--> O[Orquestrador<br/>opus]

    O -->|issue| LI[leitor-issue<br/>haiku]
    LI --> TP{Sinal de alerta?<br/>trava do PO}
    TP -->|sim| PO([PARA: retorno do PO<br/>escrito na issue])
    TP -->|não| RD[Radar de telas<br/>+ casos de falha]

    RD --> IC[investigador-codigo<br/>sonnet]
    RD --> AC[analista-causa-raiz<br/>opus]
    O -.->|só se precisar de dados| CB[consultor-banco<br/>sonnet]

    IC --> PL[Dev em modo PLANEJAR<br/>planejamento-*.md]
    AC --> PL
    PL --> A1([Aprovação do plano])
    A1 --> EX[Dev em modo EXECUTAR ETAPA N<br/>backend / frontend]
    EX --> A2([Aprovação da etapa])
    A2 -->|próxima etapa| EX
    A2 -->|última etapa| RQ[revisor-qualidade<br/>opus]
    RQ -->|achados| EX
    RQ --> GP([Decisão dos GAPs])
    GP --> GD[gerador-documentos<br/>sonnet]
    GD --> RF[Relatório final]
    RF --> CM([Commit: só o usuário])

    classDef humano fill:#fff3cd,stroke:#b8860b,color:#000;
    class U,PO,A1,A2,GP,CM humano;
```

Os nós em amarelo são **pontos de decisão humana**. O detalhamento de cada passo está em [docs/fluxo.md](docs/fluxo.md).

### Um ciclo de etapa, com aprovação

```mermaid
sequenceDiagram
    autonumber
    actor U as Usuário
    participant O as Orquestrador
    participant D as Dev Delphi
    participant H as Hook guard.ps1
    participant R as Working directory

    U->>O: Aprova o plano
    O->>D: EXECUTAR ETAPA N (briefing completo)
    D->>H: Edit em TelaExemplo.pas
    H-->>D: BLOQUEADO, use Perl + iconv
    D->>R: Edição via Perl + iconv (Windows-1252, CRLF)
    D-->>O: Relatório da etapa com arquivo:linha
    O->>R: git diff --numstat e trecho alterado
    O-->>U: Resultado da etapa e pedido de aprovação
    alt Usuário aprova
        U->>O: ok
        O->>D: EXECUTAR ETAPA N+1
    else Usuário pede ajuste
        U->>O: Ajuste
        O->>D: Corrige a etapa N
    end
    Note over U,R: Commit e push ficam com o usuário (o hook bloqueia git commit e git push)
```

## Equipe

| Agente | Modelo / esforço | Uso |
|---|---|---|
| `orquestrador` | opus / high | Conduz o fluxo, delega, confere retornos, pede aprovações. Não edita código. |
| `leitor-issue` | haiku / low | Lê a issue no Jira (somente leitura) e devolve resumo estruturado, lacunas, regra do PO e sinais de alerta. |
| `investigador-codigo` | sonnet / medium | Mapeia onde está o código, usos, heranças, arquitetura (com evidência) e histórico git. Somente leitura. |
| `analista-causa-raiz` | opus / high | Causa raiz, impacto e GAPs, cruzando código e histórico anterior à branch. Somente leitura. |
| `dev-delphi-backend` | opus / high | Units, regras de negócio, queries Legacy/Moderna, stored procedures, scripts SQL. Planeja e executa uma etapa por vez. |
| `dev-delphi-frontend` | opus / high | Forms `.pas/.dfm`, componentes, heranças de forms, eventos, menus. Planeja e executa uma etapa por vez. |
| `revisor-qualidade` | opus / high | Revisão final do diff: regressão, encoding, escopo, boas práticas, reuso, gramática, regras do radar. Somente leitura. |
| `gerador-documentos` | sonnet / low | HTMLs de entrega (causa raiz, impacto, casos de teste) e atualização aprovada do radar. |
| `consultor-banco` | sonnet / low | SELECT e, com aprovação por SQL, DML no banco de **teste** informado pelo usuário. |

Em etapas mecânicas (trocas pontuais, liberar objetos, ajustes já especificados com `arquivo:linha`), o orquestrador chama o dev com `model: "sonnet"`; na dúvida, opus.

## Regras e travas

**Hooks** ([hooks/guard.ps1](hooks/guard.ps1), `PreToolUse`):
- bloqueia commit e push do git: **o commit é sempre do humano**;
- bloqueia Edit/Write em `.pas/.dfm/.dpr/.dpk/.inc/.fmx`: a edição é feita só via **Perl + iconv** (skill [`delphi-edicao-segura`](skills/delphi-edicao-segura/SKILL.md)), preservando Windows-1252 e CRLF;
- toda escrita no banco via CLI (`--writable`) pede confirmação; `UPDATE`/`DELETE` sem `WHERE` é bloqueado.

**Aprovação por etapa:** antes de qualquer mudança de código existe um `planejamento-*.md`; cada etapa é executada isoladamente e o orquestrador **para e pede aprovação** antes da próxima. Relatório de subagente ou notificação de sistema nunca conta como aprovação.

**Trava do PO** ([docs/casos-de-falha.md](docs/casos-de-falha.md)): se a issue pede para **apagar dados automaticamente**, **mudar comportamento antigo e estável**, **agir além do que o usuário informou na tela** ou **não tem regra escrita pelo PO**, o orquestrador **para** e exige o retorno do PO escrito na issue antes de planejar.

**Banco só quando necessário:** nada de consulta por rotina. Quando a análise exige dados, o usuário informa o banco. Leitura é livre nesse banco; **DML só em banco de teste e com aprovação de cada SQL** (SQL exato, contagem de linhas afetadas e SQL de desfazer). DDL nunca passa pela CLI: estrutura é validada em Firebird local descartável.

**Outras regras herdadas do projeto:** seguir a arquitetura existente (Legacy ou Moderna), sem comentários em código novo, não tocar em linhas legadas com acento fora do escopo, funções novas em classes genéricas (procurar e reutilizar antes de criar), textos novos revisados pela skill de português.

## Radar de telas

O [radar](radar/INDEX.md) é um mapa, por tela crítica, do que já foi alterado e do que não pode ser quebrado:
- **regras invioláveis** (com a issue de origem);
- **tree por área** com uma entrada por issue: sintoma, o que mudou, regra preservada, rotinas-chave para `grep`, risco de regressão e issues relacionadas;
- **conflitos e regressões conhecidas** e **branches abertos** que mexem nas mesmas rotinas.

O orquestrador consulta o radar **antes de planejar** quando a demanda toca uma tela mapeada e passa um "Parecer do radar" para investigador, analista, devs e revisor. O revisor trata como **CRÍTICO** qualquer hunk que desfaça uma regra do radar. O radar só é atualizado com aprovação do usuário, no formato de [`_modelo-entrada.md`](radar/_modelo-entrada.md). Neste repositório há apenas um [exemplo fictício](radar/exemplo/tela-exemplo.md).

## Controle de custo

- **Modelo por peso da tarefa:** haiku para leitura, sonnet para investigação, documentos e etapas mecânicas, opus para causa raiz, planejamento com regra de negócio e revisão.
- **Plano enxuto:** 4 a 6 etapas, agrupando mudanças pequenas do mesmo tipo e arquivo.
- **Saídas filtradas** em todos os briefings (`git diff --numstat`, `grep` com contexto, `sed -n`, `| head`).
- **Sessão limpa:** `/clear` entre issues.
- **Relatório semanal** ([relatorio-semanal/](relatorio-semanal/)): script PowerShell que lê as transcrições do Claude Code e o histórico do % de limite do plano e gera um HTML com consumo por issue, modelo, agente, dia e sessões orquestradas x normais.

<p align="center">
  <img src="docs/img/relatorio-semanal.png" alt="Prévia do relatório semanal: cards de resumo, % do limite por dia e consumo por modelo" width="900" />
  <br />
  <sub>Prévia gerada pelo próprio script com <strong>dados fictícios</strong>.</sub>
</p>

## Resultados

Custo de uma mesma demanda nos dois modos:

| Cenário | Tokens equivalentes |
|---|---|
| Sessão orquestrada (medido) | ~2,0 a 2,2 M |
| Sessão única (estimado) | ~3 a 5 M |

A sessão única sai de **1,4x a 2,5x mais cara**: o orquestrador economiza de **~27% a ~60%** por demanda, com modelo escolhido por etapa e plano enxuto.

O ganho maior veio na entrega:
- issues entregues completas, sem GAPs;
- sem apontamentos do CodeRabbit nem do tech lead;
- nenhuma liberação com "review failed";
- prazo de entrega menor.

Detalhes, a estimativa da sessão única e uma medição semanal anterior que não serve para comparar os dois modos estão em [docs/resultados.md](docs/resultados.md).

## Estrutura

```
orquestrador-agentes-delphi/
├── README.md
├── LICENSE
├── .claude-plugin/plugin.json      manifesto do plugin
├── agents/                         orquestrador + 8 subagentes
├── skills/
│   ├── data-bridge-consulta/       consulta/DML no banco de teste via CLI
│   ├── delphi-boas-praticas-revisao/
│   ├── delphi-edicao-segura/       Perl + iconv, Windows-1252 e CRLF
│   ├── delphi-regras-projeto/      mapa dos documentos e regras do projeto
│   ├── delphi-spring4d/            novos padrões (Entity, Repository, Service, Result Pattern, DI, testes)
│   │   └── referencias/
│   ├── radar-telas/
│   └── revisor-gramatical-ptbr/
├── hooks/                          guard.ps1 + hooks.json
├── radar/                          índice, modelo, casos de falha e exemplo fictício
├── relatorio-semanal/              scripts PowerShell + config.example.json
└── docs/                           fluxo, casos de falha e resultados
```

## Como usar

1. **Clone** este repositório em uma pasta fora do repositório do seu projeto (nada do orquestrador vai para o git do projeto), por exemplo `<pasta-do-orquestrador>`.
2. **Abra o Claude Code na raiz do projeto** carregando o plugin e o orquestrador como agente principal:
   ```
   cd <repo>
   claude --plugin-dir <pasta-do-orquestrador> --agent orquestrador-delphi:orquestrador
   ```
   Valide o plugin com `claude plugin validate <pasta-do-orquestrador>`.
3. **Ajustes necessários:**
   - os agentes esperam que o repositório do projeto tenha um `CLAUDE.md` e uma pasta de documentos de regras (`claude-code/targeting/` e `claude-code/rules/`, ver skill [`delphi-regras-projeto`](skills/delphi-regras-projeto/SKILL.md)); adapte os caminhos aos seus;
   - os documentos HTML usam skills do próprio projeto (`root-cause`, `analyze-impact`, `zephyr-html`); substitua pelas suas ou remova do `gerador-documentos`;
   - o `leitor-issue` usa um servidor MCP do Jira (`mcp__jira__*`);
   - configure a CLI de banco em [`data-bridge-consulta`](skills/data-bridge-consulta/SKILL.md) (placeholders `<java-home>`, `<host-de-teste>` etc.) ou remova o `consultor-banco`;
   - troque os placeholders `<pasta-do-orquestrador>`, `<repo>` e `<pasta-documentos>` pelos seus caminhos;
   - modelo e esforço de cada agente ficam no frontmatter (`model:`, `effort:`) dos arquivos em `agents/`;
   - relatório semanal: copie `relatorio-semanal/config.example.json` para `config.json`, ajuste as pastas e rode `.\Gerar-RelatorioSemanal.ps1 -Semana 2026-W47 -SemJira -Abrir`. O % do limite vem de um coletor externo que grava o histórico de uso em `uso-claude\historico` (não incluído aqui).
4. **Descreva a demanda** (ex.: "ISSUE-123, corrigir ..."). O orquestrador lê a issue, investiga, planeja, pede aprovação por etapa, valida, trata GAPs, gera os documentos e entrega o relatório. O commit é seu.

## Limites

- **Não faz commit nem push.** Tudo fica no working directory; o hook bloqueia.
- **Não decide regra de negócio.** GAPs e casos com sinal de alerta voltam para o usuário e, quando preciso, para o PO por escrito.
- **Depende de aprovação humana** a cada etapa; não roda de ponta a ponta sozinho.
- **Não compila sozinho em todos os projetos.** Onde o build automatizado não funciona, o usuário compila na IDE.
- **Não substitui teste manual nem code review humano**; o revisor automatizado reduz achados, não os elimina.
- **Específico para Delphi + Firebird** e para as convenções do projeto de origem; reaproveitar em outro contexto exige adaptar skills e regras.
- O radar e os casos de falha só são tão bons quanto o histórico registrado neles.
- O custo da sessão única é estimado, não medido lado a lado (ver [docs/resultados.md](docs/resultados.md)).

## English summary

This repository is an anonymized Claude Code plugin built by a developer on a Delphi team to maintain a legacy hospital ERP (Delphi XE2 + Firebird, Windows-1252 source files, with Legacy and Modern/Spring4D architectures side by side). An orchestrator agent talks to the developer and delegates to eight specialized subagents (issue reader, code investigator, root-cause analyst, backend and frontend Delphi developers, quality reviewer, document generator and database consultant), picking haiku, sonnet or opus according to the weight of each task.

Safety comes from explicit human approval at every step and from hooks: commits and pushes are blocked (humans commit), Delphi files can only be edited through Perl + iconv to preserve encoding, and database writes require per-statement approval on test databases only. A "screen radar" records the rules each critical screen must keep, and a "PO lock" stops the orchestrator whenever an issue asks to delete data automatically, change long-standing behavior, act beyond what the user entered, or lacks a written business rule from the product owner — a rule born from a real fix that deleted customer data and had to be reverted. A weekly PowerShell report tracks plan usage. An orchestrated session for one task used about 2.0–2.2 M equivalent tokens, while a single-agent session for the same task is estimated at 3–5 M (1.4x to 2.5x more), thanks to per-step model selection and lean planning. Tasks delivered with the orchestrator came out complete, passed CodeRabbit and tech lead review with no findings, never failed review, and shipped faster.
