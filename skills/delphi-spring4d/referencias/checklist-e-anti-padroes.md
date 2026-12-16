# Checklist de revisao, anti-padroes e divergencias conhecidas

Usado pelo `revisor-qualidade` e pelos devs antes de fechar cada etapa, **somente** em desenvolvimento novo feito com os novos padroes por ordem explicita do usuario. Complementa a skill `delphi-boas-praticas-revisao`.

## 0. Escopo (verificar primeiro)
- [ ] Ha ordem explicita do usuario para usar os novos padroes (registrada no planejamento).
- [ ] E desenvolvimento novo. Em manutencao/correcao a skill nao se aplica: o codigo segue o padrao existente (inclusive `raise`/`ExceptionsBase` onde ja for assim) e nada e "migrado" para Result Pattern.

## 1. Checklist por camada
**Entity**
- [ ] Gerada pelo ModelDB (Scope Name `Entidades.<Mod>.`, pasta `gen\Entidades\<Mod>\`); PK de um campo; PK composta/sem PK -> fallback `TRepositoryObjectLegado`.
- [ ] `[Entity]` + `[Table('TABELA', '')]`; todos os campos; `Nullable<T>` onde aceita NULL; tamanho nas strings.
- [ ] Herda `TEntityBase` quando usada por `TServiceBase` (sem `FID` duplicado); nomes do gerador intactos; `[Transient]` em propriedade nao persistida.

**DTO**
- [ ] Gerado pelo "Gerar Dto" em `gen\Dtos\<Mod>\`; `[Table]` sem `[Entity]`; campo chave `cpPrimaryKey`; aliases do SELECT = `[Column]`.

**Interfaces**
- [ ] GUID novo e unico; Repository herda `IPagedRepository<T, TId>` (ou `IRepositoryObjectLegado<T>` no fallback); Service com metodos de negocio devolvendo `IResult<...>`.

**Repository**
- [ ] So acesso a dados; SQL nativo, maiusculas, **parametrizado** (`:0`, `:1`); nada concatenado.
- [ ] Nao reimplementa metodos da base; tipo devolvido = tabela consultada ou DTO.
- [ ] Registro unico de `GetList`: `Count` checado e `ExtractAt(0)`; nunca `lLista[0]` devolvido.
- [ ] Sem transacao, validacao, regra de negocio ou `IResult`.

**Service**
- [ ] Herda `TServiceBase` (ou `TInterfacedObject` justificado: sem entidade `TEntityBase`).
- [ ] Validacao/regra -> `Exit(TResult<T>.Failure(TErro.Create('...')))`; sucesso -> `Success`; falha de outro result repassada com `.Erro`.
- [ ] Nenhum `raise` de validacao; `validatePersist`/`validateDelete` nao usados para regra de negocio.
- [ ] Excecao de infraestrutura capturada no Service: `rollbackTransaction()` + `Failure` com a mensagem.
- [ ] Gravacao composta em `startTransaction` / `commmitTransaction` / `rollbackTransaction` no mesmo metodo; dentro dela so operacoes de entidade unica.
- [ ] `Success(objeto)` so com objeto que o result pode liberar; senao `Success(objeto, False)` ou `IResult<Boolean>`.
- [ ] Usa o Service de outra entidade (tratando o `IResult` dele) e nao o Repository dela para gravar.

**DI / projeto**
- [ ] Repository e Service registrados antes do `Build`, na unit de DI existente do modulo, no estilo dela (com ou sem `.AsTransient()`); injecao por construtor.
- [ ] Units novas no `.dpr` e no `.dproj`; encoding dos dois preservado.

**Form**
- [ ] Herda `TFFormPadraoBase`; `inherited;`; Service resolvido no `FormCreate` em campo interface.
- [ ] Nenhum Repository, SQL ou regra de negocio; grava so por metodos `IResult`.
- [ ] Todo `IResult` testado com `IsFailure` antes de usar `Value`; mensagem com `Lib.Mensagens`.
- [ ] `TObjectDataSet.DataList := lista as IObjectList`; lista mantida em campo.
- [ ] Ajuste de colunas pelo `TfrmAjusteColunas`; layout via Service; chaves constantes.

**Testes**
- [ ] Teste do Service novo com sucesso (`IsSuccess`), validacao (`IsFailure` + mensagem) e rollback; sem banco; projeto de teste atualizado.

**Geral**
- [ ] Sem comentarios/codigo comentado/cabecalho pessoal em linhas novas; sem variavel global; nomes em portugues com verbo.
- [ ] Encoding/EOL: `git ls-files --eol` sem `w/mixed`; novos CP1252/CRLF; UTF-8 com BOM preservado; nenhum `Ã`, `Â`, `â€` no diff.
- [ ] Objetos criados liberados em `try..finally` (exceto os de `IList` com `OwnsObjects` ou de `IResult` com `AOwnObject`).

## 2. Anti-padroes (nao repetir)
1. **Usar os novos padroes em manutencao/correcao, ou sem ordem explicita do usuario** (inclui "migrar" service existente para Result Pattern fora do escopo).
2. **Validacao com `raise`** (`ECampoObrigatorio`, `Exception.Create`...) em vez de `TResult<T>.Failure(TErro.Create(...))`.
3. **Form ignorando `IsFailure`**: usa `Value` direto, ou descarta o result da gravacao.
4. **Form gravando por `save`/`delete` herdados** de `IServiceBase` (pula validacao e Result).
5. **Erro engolido**: `except` que nao devolve `Failure` nem relanca; `except` vazio; `except` usado como `finally`.
6. **Falha de infraestrutura sem rollback** (`Failure` devolvido com a transacao ainda aberta).
7. **Item de `IList` devolvido sem `ExtractAt`** (`Result := lLista[0]`/`First`): objeto liberado com a lista -> AV.
8. **`Success(objeto)` de objeto com outro dono** (item de lista, entidade do Form): double free pelo `AOwnObject = True`.
9. **Form acessando Repository** (`GlobalContainer.Resolve<I...Repository>`, campo `F...Repository`).
10. **SQL concatenado com valor** (`IntToStr`, `FloatToStr`, `QuotedStr`, `'''' + x + ''''`).
11. **Indexar `[0]` sem checar** `Assigned`/`Count`.
12. **"Anterior" atribuido depois de sobrescrever** (`lReg.Status := aNovo; lReg.Status_anterior := lReg.Status;`).
13. **Repository que consulta uma tabela e devolve entidade de outra**.
14. **Nomes copiados de outro service** sem ajuste (parametros, mensagens, SQL).
15. **Evento global sobrescrito sem restaurar** (`Application.OnMessage`...).
16. **Gravacao composta sem transacao** (ex.: `TRelacionamentoGruposModulosReferenciaService.Salvar` grava varias tabelas sem transacao) ou transacao aninhada (overload de lista, `saveCascade`, `save(x, False)` dentro de `startTransaction`).
17. **`TQueryLegada`/conexao Legacy dentro de Service Moderno**; classe `TObjectLegado` usada fora de um `TRepositoryObjectLegado`.
18. **Codigo comentado e cabecalhos pessoais**; **numeros magicos**.
19. **Usar o retorno de `TRepositoryObjectLegado.Save`** (a funcao nao atribui `Result`).

## 3. Divergencias conhecidas (PDF x PAM x codigo x decisao do usuario)
Ordem de prevalencia para desenvolvimento novo com os novos padroes: **decisao explicita do usuario > PDFs oficiais (mais recentes) > PAM/docs do repo > codigo existente**. Codigo existente nao e "corrigido" fora do escopo.

| Tema | PDFs oficiais | PAM / docs do repo | Codigo real | Como a skill trata |
|------|---------------|--------------------|-------------|--------------------|
| Retorno de erro do Service | PDF 5: `IResult<T>` / `TResult.Failure(TErro)` | PAM 4.1/4.2: excecoes especificas (`raise EArgumentNilException`); direcionamentos sec. 5: `ExceptionsBase` | `IResult` em Fiscal, Cirurgico, Tabelas (RelacionamentoGrupos), Esocial, Gestao, Comum; demais com `raise` | Decisao do usuario: Result Pattern; excecao so infraestrutura, capturada no Service com rollback -> `Failure` |
| `IResult` + `TServiceBase` | nao trata | nao trata | nenhum `TServiceBase` usa `IResult` (hooks sao procedures) | Proposta: validacoes `IResult` no metodo publico antes de gravar; hooks `validate*` nao usados para regra |
| Componente de mensagem | nao trata | direcionamentos nao define (so `ExceptionsBase`) | `Lib.Mensagens` (`MsgAlerta`, `NotificacaoAlerta`...); `UCadastroModuloReferencia` usa `Application.MessageBox` | `Lib.Mensagens` |
| Geracao de Entity/DTO | PDF 4: ModelDB, Scope Name, "Gerar Dto", PK de um campo | PAM 2: mapear manualmente | maioria gerada (`= class` com `FID`) | Gerar pela ferramenta; ajuste minimo para `TEntityBase` |
| Nome das propriedades | gerador | PascalCase (`IdadeInicial`) | `Id_coluna` / `FCOLUNA` | Nome do gerador |
| DTO | gerado com campo chave | POCO sem atributos (PAM 1.3) | `[Table]`/`[Column]` (92 de 94) | `[Table]` + `[Column]` + chave |
| PK composta / sem PK | fallback Gerador de Classes Firebird + `TRepositoryObjectLegado` | nao trata | base existe, nenhum repository concreto | Fallback do PDF, Service `TInterfacedObject` |
| Unit de `IPagedRepository` | `Spring.Persistence.Core.Interface` | `Spring.Persistence.Core.Interfaces` | `...Core.Interfaces` | `...Core.Interfaces` (erro de digitacao no PDF) |
| Classe base do Repository no exemplo | texto `TRepositoryBase`, exemplo `TRepository<...>` | `TRepositoryBase` | `TRepositoryBase` | `TRepositoryBase` |
| Registro unico | `ExtractAt(0)` | nao trata | `ExtractAt` em 3 repositories; outros `[0]` | `Count` + `ExtractAt(0)` |
| Classe base do Service | PDF 2: `TInterfacedObject` | `TInterfacedObject` + repo no construtor | `TServiceBase` em Prontuario/Atendimento/Tabelas/Exames; services `IResult` sao `TInterfacedObject` | Decisao do usuario: `TServiceBase`; `TInterfacedObject` sem entidade `TEntityBase` |
| Lifetime no DI | PDF 1: sem sufixo = transient; `.AsSingleton` quando necessario | `.AsTransient()` explicito | Exames sem sufixo; ModuloB com `.AsTransient()` | Equivalentes; seguir o estilo da unit de DI do modulo |
| Injecao | PDF 1: construtor preferido; `[Inject]` (Spring.Container.Common) possivel | construtor | construtor; `[Inject]` so no `TRepositoryBase.Create` | Construtor |
| Nome da unit de DI | nao trata | `[Modulo].DependecyInjection.pas` | `Exames.DependencyInjection.pas`, `Tabelas.DependecyInjection.pas`... | Unit existente do modulo |
| Local do `Build` | PDF 2: depois dos registros | fim da procedure | Exames: fim da procedure; Tabelas: no `.dpr` | Local que o modulo ja usa |
| Mock: configurar retorno | PDF 3: `Setup.WillReturn(x).When...` | `Setup.Returns(...)` | `Setup.Returns<T>(...)`; `WillReturn` nao existe no Spring4D de `resources` | `Returns` |
| Runner de teste | PDF 3: `DUnitX.Loggers.Console, DUnitX.TestRunner`; TestInsight | DUnit no exemplo (`TestFramework`, `TTestCase`) | `FiscalTestes.dpr`: `DUnitX.Loggers.Console`, `DUnitX.Loggers.Xml.NUnit`; varios projetos DUnit | DUnitX em projeto novo; manter framework de projeto existente |
| RTTI da interface mockada | PDF 3: interface sem `{$M+}` no exemplo | nao trata | `Mock<I>` exige `IInvokable`/`{$M+}`; `IServiceBase` nao tem | Interface mockada precisa de RTTI |
| Testabilidade do `TServiceBase` | PDF 1/3: injecao por construtor para mock | Mock do repository | cast `TRepositoryBase(fRepository)` quebra com `Mock<>` | Proposta: fake de `TRepositoryBase` + `Mock<IDbContext>` (a validar) |
| Pasta de testes | nao trata | `[modulo]/fontes/teste/` | `teste/` e `tests/` | Pasta existente do modulo; senao `fontes\teste\` |
| Comentarios | exemplos com `//` | Convencoes sec. 3 aceita `//` e XMLDoc | - | Regra do orquestrador: nenhum comentario em codigo novo |
| Encoding | nao trata | Windows-1252 | alguns UTF-8 com BOM (`ErpExames.dpr`, `ErpExames.dproj`, `ufrmAjusteDeColunas.pas`...) | Novo CP1252; existente preserva |
| Layout de colunas | nao trata | Form so fala com Service | forms do Exames chamam `ITBCampo_favoritoRepository.getAll` (SQL concatenado) | Codigo novo usa `IITBCampo_favoritoService`; correcao e duvida "c" |
| Transacao | nao trata | Convencoes 12: mesmo metodo | adapter UniDAC da rollback em transacao aninhada | So operacoes de entidade unica dentro da transacao |
