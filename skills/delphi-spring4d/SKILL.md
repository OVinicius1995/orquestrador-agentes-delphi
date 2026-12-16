---
name: delphi-spring4d
description: Novos padroes Spring4D do ERP (Entity/DTO gerados pelo Spring4D Generator ModelDB, Repository TRepositoryBase, Service TServiceBase com Result Pattern IResult<T>, DI GlobalContainer, tela com TObjectDataSet, testes DUnitX + Spring.Mocking). USAR SOMENTE em desenvolvimento NOVO e SOMENTE quando o usuario disser explicitamente para usar os novos padroes. NAO acionar automaticamente por aparecer Entity, Repository, Spring4D, IResult ou GlobalContainer na tarefa, e NUNCA em manutencao/correcao (nem em codigo ja Moderno, que segue o padrao do codigo existente e os docs do repo).
---

# Novos padroes Spring4D (desenvolvimento novo)

> **RESTRICAO INEGOCIAVEL**
> 1. Vale **somente** para desenvolvimento **novo** (tela, service, repository, entidade que ainda nao existem).
> 2. Vale **somente** quando o usuario disser **explicitamente** para usar os novos padroes (ex.: "use os novos padroes", "use a skill delphi-spring4d"). Escolher "arquitetura Moderna" ou citar Spring4D **nao** basta: na duvida, pergunte.
> 3. **Nunca** em manutencao/correcao, mesmo em codigo ja Moderno: manutencao segue o padrao do codigo existente e `padroes-arquitetura-moderna.md` / `padroes-arquitetura-legacy.md`. Nao "migrar" codigo existente para Result Pattern ou para estes esqueletos fora de uma ordem explicita.

Esta skill e o "como fazer" pratico. Nao substitui os documentos da empresa. Divergencias conhecidas (PDF x PAM x codigo) e como tratar: `referencias/checklist-e-anti-padroes.md` sec. 3.

## Quando NAO usar
- Qualquer manutencao, correcao de bug ou ajuste em codigo existente (Legacy ou Moderno).
- Codigo Legacy (`TQueryLegada`, `Sql` no form, `TTB*` de `gen/classes`).
- Desenvolvimento novo sem ordem explicita do usuario para usar os novos padroes: siga o fluxo normal do `CLAUDE.md` (perguntar Legacy/Moderna) e os docs do repo.

## Documentos obrigatorios (ler por completo antes de planejar)
**Fontes oficiais dos novos padroes** (mais recentes; prevalecem sobre o PAM onde divergirem), em `<pasta-pdfs-novos-padroes>` (se o Read do PDF falhar: `pdftotext -enc UTF-8 arquivo.pdf saida.txt` gravando no scratchpad):
1. `1 - Tutorial Spring4D - Instalação e Uso.pdf` (DI, ciclo de vida, injecao por construtor, `[Inject]`). Ha uma copia `(1)` com o mesmo texto.
2. `2 - Tutorial Delphi - Interfaces.pdf` (GUID unico, `TInterfacedObject`, interface sem `Free`).
3. `3 - Tutorial DUnitX com SpringMock.pdf` (fixtures, `Mock<I>`, `Received`, runner).
4. `4 - Tutorial Repositories.pdf` (ModelDB, Scope Name, pastas, "Gerar Dto", `IPagedRepository`, `TRepositoryBase`, `ExtractAt(0)`, fallback `TRepositoryObjectLegado`).
5. `5 - Tutorial Result Pattern.pdf` (`IResult<T>`, `TResult<T>.Success/Failure`, `TErro`).

**Documentos do repo** (caminhos relativos a `<repo>\`):
6. `CLAUDE.md` e a skill `delphi-regras-projeto`.
7. `claude-code/targeting/padroes-arquitetura-moderna.md` (PAM), sec. 1 a 8.
8. `claude-code/targeting/direcionamentos-componentes.md` sec. 3 (`TFFormPadraoBase`) e 5 (`ExceptionsBase`).
9. `claude-code/rules/Convencoes de codigo Delphi.md` e `Exemplo Convencoes Delphi.md`.
10. `claude-code/rules/Regras-Encoding-Delphi-XE2.md` + skill `delphi-edicao-segura`.
11. `claude-code/targeting/regras-planejamento.md` sec. 2 e 3. Modulo de prontuario: `claude-code/targeting/Prontuario/regras-gerais-prontuario.md`.

## Fluxo (ordem das etapas do planejamento)
Antes de criar qualquer classe, procure se ja existe (Glob/Grep em `gen/`) e reutilize.

| # | Etapa | Referencia |
|---|-------|-----------|
| 1 | **Entity** gerada pelo Spring4D Generator ModelDB (PK de um campo); PK composta/sem PK: fallback `TRepositoryObjectLegado` | `referencias/geracao-modelos.md`, `camadas-e-esqueletos.md` sec. 2 |
| 2 | **DTO** pelo botao "Gerar Dto" (`[Table]` + `[Column]`, campo chave) | `geracao-modelos.md` sec. 2, `camadas-e-esqueletos.md` sec. 3 |
| 3 | **Interfaces** do Repository (`IPagedRepository<T, TId>`) e do Service, GUID novo cada | `camadas-e-esqueletos.md` sec. 4 |
| 4 | **Repository** (`TRepositoryBase<T, TId>`), SQL parametrizado, `ExtractAt(0)` p/ registro unico | `camadas-e-esqueletos.md` sec. 5 |
| 5 | **Service** (`TServiceBase`) com **Result Pattern** e transacao | `referencias/result-pattern.md`, `camadas-e-esqueletos.md` sec. 6 |
| 6 | **Registro DI** na unit de DI do modulo | `referencias/injecao-dependencia-e-registro.md` |
| 7 | **.dpr / .dproj** (uses + `DCCReference`) | `injecao-dependencia-e-registro.md` sec. 3 |
| 8 | **Form** (`TFFormPadraoBase`, so Service, `IsFailure` -> mensagem, `TObjectDataSet`, ajuste de colunas) | `referencias/tela-objectdataset-e-ajuste-colunas.md` |
| 9 | **Testes unitarios** do Service (obrigatorios): sucesso, Failure de validacao, rollback | `referencias/testes-unitarios.md` |

## Regras obrigatorias (resumo)
1. **Camadas**: Form -> Service -> Repository -> `Context.Session`. Form nunca resolve/declara/chama Repository; SQL so no Repository; regra de negocio so no Service.
2. **Uma classe por arquivo**; pastas e units: `gen\Entidades\<Mod>\Entidades.<Mod>.<Tabela>.pas` (Scope Name `Entidades.<Mod>.`), `gen\Dtos\<Mod>\Dtos.<Mod>.<X>Dto.pas`, `gen\Interfaces\<Mod>\...`, `gen\Repositories\<Mod>\Repositories.<Mod>.<X>Repository.pas`, `gen\Services\<Mod>\Services.<Mod>.<X>Service.pas`.
3. **Entity/DTO gerados**: nao renomear o que o gerador produziu (`Id_sicontrole_amostra` / `FID_SICONTROLE_AMOSTRA`); mapear todos os campos; `Nullable<T>` em coluna sem `NOT NULL`; `[Transient]` em propriedade nao persistida. Ajuste minimo permitido: herdar `TEntityBase` (PK `ID`) para usar `TServiceBase`.
4. **DTO de consulta**: `[Table]` sem `[Entity]`, `[Column]` = alias do SELECT, um campo chave (`cpPrimaryKey`); lido por `Context.Session.GetList<TDto>(sql, [params])` no Repository.
5. **Repository**: interface herda `IPagedRepository<T, TId>` (unit real `Spring.Persistence.Core.Interfaces`), classe herda `TRepositoryBase<T, TId>`; nao reimplementar `FindOne/FindAll/FindByField/Insert/Save/Delete`. Registro unico vindo de `GetList`: checar `Count` e devolver `lLista.ExtractAt(0)` (a `IList` libera os itens ao sair do metodo). Nunca indexar `[0]` sem checar.
6. **SQL**: nativo, maiusculas, **sempre parametrizado** (`:0`, `:1` no array). Nunca concatenar valor (`IntToStr`, `QuotedStr`...).
7. **Service**: herda `TServiceBase<T, TID, IRepository>` com entidade `TEntityBase`; `TInterfacedObject` + construtor so quando nao houver entidade.
8. **Result Pattern** (decisao do usuario): todo metodo publico do Service que valida ou aplica regra de negocio devolve `IResult<T>`. Validacao/regra violada -> `Exit(TResult<T>.Failure(TErro.Create('mensagem')))`; sucesso -> `TResult<T>.Success(valor)`; resultado de outro `IResult` em falha -> `Exit(TResult<T>.Failure(lOutro.Erro))`. **Nao** usar `raise` para validacao. Excecao so para erro inesperado/infraestrutura (banco, conexao): capturada no Service, `rollbackTransaction()` e devolvida como `Failure` (precedente `TExemploTributoService.Vincular`). Cuidado: `Success(objeto)` libera o objeto junto com o result (`AOwnObject = True` por padrao). Detalhes: `referencias/result-pattern.md`.
9. **Transacao**: gravacao composta no Service, num unico metodo: `startTransaction(); try ... commmitTransaction(); except on E: Exception do begin rollbackTransaction(); Exit(Failure) end; end;` (nome real com **tres "m"**). Dentro dela so operacoes de entidade unica: overloads de lista, `saveCascade`, `deleteAll` e `save(x, False)` abrem transacao propria e o adapter UniDAC da **rollback** na transacao aberta (`camadas-e-esqueletos.md` sec. 6.3).
10. **DI**: `RegisterType<I, T>` (transient por padrao); `.AsSingleton` so quando necessario (`IDbContext`, ja registrado); `Build` depois de todos os registros; injecao por **construtor** (preferida; `[Inject]` so quando inevitavel). Use a unit de DI ja existente do modulo e o estilo dela (com ou sem `.AsTransient()`).
11. **Form**: herda `TFFormPadraoBase`; Service resolvido no `FormCreate` em campo de interface; grava/valida so por metodos `IResult` do Service; `if lResult.IsFailure then MsgAlerta(lResult.Erro.Mensagem)` (unit `Lib.Mensagens`); grid via `TObjectDataSet`.
12. **Testes obrigatorios** em todo desenvolvimento novo com estes padroes: DUnitX + `Spring.Mocking`, AAA, mock injetado por construtor, cenarios `IsSuccess`, `IsFailure` com a mensagem esperada e rollback.
13. **Codigo novo sem comentarios**, sem cabecalho pessoal, sem variavel global; locais `l`, parametros `a`, constantes `ALL_CAPS`, metodos em portugues com verbo; mensagens em portugues correto (skill `revisor-gramatical-ptbr`).
14. **Encoding**: arquivo novo CP1252 + CRLF; existente preserva o que tem (alguns sao UTF-8 com BOM). Edicao **somente** via skill `delphi-edicao-segura`; nunca Edit/Write em .pas/.dfm/.dpr/.dproj.

## Checklist rapido (bloqueia a entrega)
Completo: `referencias/checklist-e-anti-padroes.md`.
- [ ] Skill usada em manutencao ou sem ordem explicita do usuario.
- [ ] Form usa Repository, ou ignora `IsFailure` / chama `save` herdado em vez do metodo `IResult`.
- [ ] Validacao/regra de negocio com `raise` em vez de `Failure`; `except` vazio; erro engolido sem `Failure`.
- [ ] Gravacao composta sem transacao/rollback, ou operacao de lista/`saveCascade` dentro dela.
- [ ] SQL concatenado ou fora do Repository; `[0]`/item de `IList` devolvido sem `ExtractAt`.
- [ ] `Success(objeto)` com objeto que pertence a outra lista/variavel (double free).
- [ ] Entity incompleta ou renomeada; unit fora do `.dpr`/`.dproj`/DI; registro depois do `Build`.
- [ ] Sem teste do Service ou sem os tres cenarios.
- [ ] Comentario em linha nova; encoding/EOL alterado.

## Integracao com o orquestrador
- Planejamento `planejamento-[YYYY-MM-DD]-[resumo].md` com as etapas da tabela; **uma etapa por vez** e aprovacao explicita antes da proxima.
- Sem commit/push (nem oferecer). O agente nao compila: o usuario compila e roda os testes na IDE, uma vez, apos os casos de teste. Nunca DCC32.
- Banco: so quando necessario e somente leitura (skill `data-bridge-consulta`).
- Script SQL de estrutura: `claude-code/rules/Boas Práticas de Banco de Dados.md`.
- Duvida que muda arquitetura: registrar no planejamento e perguntar.

## Duvidas em aberto (perguntar ao usuario quando o caso aparecer)
a. Aceitar como padrao de teste de `TServiceBase` o Repository fake herdando `TRepositoryBase` + `Mock<IDbContext>` (proposta; sem precedente no repo).
b. Nome e pasta do projeto de teste do modulo Exames (nao existe projeto ativo).
c. Corrigir em alguma sprint o service/repository de campo favorito (`getAll` com SQL concatenado; `FindByUsuarioGridModuloFormulario` sem ordenacao).
d. Consulta de tela sem registros: `Success` com lista vazia (proposta da skill) ou `Failure`.
e. Passos visuais do Spring4D Generator ModelDB e do Gerador de Classes Firebird (telas do PDF sao imagens nao lidas): confirmar com o usuario.
