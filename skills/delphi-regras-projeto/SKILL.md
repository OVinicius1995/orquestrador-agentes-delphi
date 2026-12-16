---
name: delphi-regras-projeto
description: Mapa das regras e documentos obrigatorios do projeto ERP (Delphi XE2) - o que ler, em que ordem e quais restricoes valem. Pre-carregada pelos agentes de codigo.
---

# Regras do projeto ERP (Delphi XE2)

Os documentos vivem no repositorio (raiz do projeto, pasta `claude-code/`). Leia **por completo** com a ferramenta Read, nao confie em resumo.

## Leitura obrigatoria antes de modificar codigo
1. `CLAUDE.md` (raiz)
2. `claude-code/targeting/regras-planejamento.md` (CRITICO)
3. `claude-code/rules/Convencoes de codigo Delphi.md`
4. `claude-code/rules/Exemplo Convencoes Delphi.md`
5. `claude-code/rules/Regras-Encoding-Delphi-XE2.md` (CRITICO antes de tocar .pas/.dfm/.dpr)
6. Arquitetura: **Legacy** -> `claude-code/targeting/padroes-arquitetura-legacy.md`; **Moderna** -> `padroes-arquitetura-moderna.md`. Mais `direcionamentos-componentes.md`.
7. Script SQL/banco -> `claude-code/rules/Boas Práticas de Banco de Dados.md` (o nome tem acento e travessao; use Glob para localizar)
8. Modulo de prontuario -> `claude-code/targeting/Prontuario/regras-gerais-prontuario.md` (+ `como-adicionar-opcao-menu.md` so para menus; `como-criar-tela-lancamento.md` so para tela nova)

## Como identificar a arquitetura
- Legacy: TQueryLegada ou `Sql` no formulario.
- Moderna: atributos `[Entity]`, `[Table]`, Spring4D.
- Manutencao: siga a arquitetura existente. Implementacao nova: o orquestrador pergunta ao usuario.

## Funcoes reutilizaveis: classes genericas primeiro
- **Toda funcao/procedure nova que nao dependa de uma tela vai para uma classe generica**, nao para o form. Antes de criar, procure se ja existe algo equivalente e **reutilize**; se faltar, crie **uma unica** funcao generica (parametrizada) em vez de varias parecidas.
- Modulo de agenda: `exames/fontes/uFuncoesHelper.pas` (`TFuncoesHelper`, class functions/procedures; ja esta no `ErpExames.dpr`). Hoje oferece, entre outras: `PermitirSomenteNumeros`, `PermitirSomenteNumerosNegativos`, `PermitirSomenteLetrasNumerosEspaco` (filtros de OnKeyPress), `DesabilitarCampos/HabilitarCampos/LimparDadosDosCampos`, `CentralizarBotoesEmPanel`, `CountChecked`.
- Outros modulos/gerais: `gen/classes/utils/Funcoes*.pas` (regras no cabecalho: class function, sem SQL, sem variavel global, ordem alfabetica) e helpers por modulo.
- Ao incluir funcao no helper: so o que for realmente generico; assinaturas com parametros `A...`; sem SQL de tela; arquivo em Windows-1252/CRLF (skill `delphi-edicao-segura`); incluir a unit no `uses` do form que a usar.
- Handlers de evento (OnExit, OnKeyPress etc.) continuam no form, mas **delegam** a logica ao helper.
- Mensagens e textos novos: skill `revisor-gramatical-ptbr`.

## Restricoes fixas
- Planejamento `planejamento-[data]-[resumo].md`, uma etapa por vez, aprovacao explicita do usuario entre etapas.
- Encoding Windows-1252: edicao so por Perl (+ iconv); ver skill `delphi-edicao-segura`.
- Sem comentarios no codigo .pas novo; nunca "corrigir" encoding/acentos de linhas legadas fora do escopo.
- Commits/push somente pelo usuario.
- Build de projeto sem build automatizado: o usuario compila na IDE. Nunca DCC32.
- Banco de dados somente quando necessario e somente leitura; o banco e informado pelo usuario.
