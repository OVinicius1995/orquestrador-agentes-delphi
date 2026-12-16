# Testes unitarios de Service (obrigatorios)

Vale somente para desenvolvimento novo com ordem explicita do usuario (ver `SKILL.md`). Nesse caso, **todo Service novo entra com teste**.

Fontes: PDF `3 - Tutorial DUnitX com SpringMock.pdf` (base), PDF 2 sec. 5 (arrange/act/assert), PAM sec. 6 e 7.1, e o modelo real `modulo-b\teste\FiscalTestes.dpr`.

## 1. O que o PDF 3 define (e como fica no codigo real)
| PDF 3 | Codigo real / versao do Spring4D em `<resources>\Source` |
|-------|--------------------------------------------------------------------------|
| `uses DUnitX.TestFramework, Spring.Mocking;` | igual |
| `[TestFixture]`, `[Test]`, `[Setup]` (antes de cada teste), `[TearDown]` (depois de cada teste) | igual; `TDUnitX.RegisterTestFixture(...)` no `initialization` |
| `Mock<IMinhaInterface>` | igual (record); repo recria com `Mock<I>.Create` no `[Setup]` |
| `Setup.WillReturn(x).When.Metodo(args)` | **`WillReturn` nao existe** nesta versao: usar `Setup.Returns(x).When.Metodo(args)` ou `Setup.Returns<T>(x).When...` |
| `Received(Times.Once).Metodo(args)` | igual; tambem `Times.Never`, `Arg.IsAny<T>` |
| mock injetado por construtor: `TMeuServico.Create(Mock)` | igual (conversao implicita do `Mock<I>` para `I`) |
| `Assert.AreEqual`, `Assert.IsTrue`, `Assert.IsFalse` | igual; `Assert.WillRaise` quando o teste espera excecao |
| runner: `uses DUnitX.Loggers.Console, DUnitX.TestRunner`; TestInsight ou DUnitX Test Runner | `FiscalTestes.dpr` usa `DUnitX.Loggers.Console`, `DUnitX.Loggers.Xml.NUnit`, `DUnitX.TestFramework` (`TDUnitX.CreateRunner`), `{$IFDEF TESTINSIGHT}` |
| interface do exemplo sem `{$M+}` | `Mock<I>` exige RTTI de metodos: a interface precisa herdar `IInvokable` ou ter `{$M+}` (`IPagedRepository` e `IDbContext` ja tem) |

Outros comandos usados no repo: `Setup.Raises<Exception>('msg').When.Metodo(...)`, `Setup.Executes(...)`. Quando varios `Setup` casam com a mesma chamada, vale o ultimo (comentado em `TestServices.Fiscal.ExemploTributoService.pas`).

## 2. Projetos de teste existentes
| Projeto | Framework | Observacao |
|---------|-----------|-----------|
| `modulo-b\teste\FiscalTestes.dpr` (`TestServices.Fiscal.*.pas`) | DUnitX + Spring.Mocking | **Modelo**. Services `TInterfacedObject` com `IResult<T>`; `Mock<IDbContext>` verifica `StartTransaction/Commit/RollBack`; asserts em `IsSuccess`/`IsFailure`/`Erro.Mensagem` |
| `cirurgico\fontes\tests\Services\Test.Cirurgico.Services.UsuarioExternoServiceTest.pas` | DUnitX + Spring.Mocking | service com `IResult` |
| `tabelas\fontes\teste\TestServices.Tabelas.RelacionamentoGruposModulosReferenciaService.pas`, `modulo-c\fontes\teste\TestServices.Gestao.MatrizRiscoService.pas`, `e-social\teste\TestServices.Esocial.CadastroUsuarioCertificadoDigitalService.pas` | DUnit (`TestFramework`) + Spring.Mocking | services com `IResult` |
| `prontuario\fontes\tests\Prontuario.UnitTests.dpr` | DUnitX + Spring.Mocking | services `TInterfacedObject` |
| `modulo-a\fontes\teste\`, `e-social\teste\` | DUnit (`TestFramework`, `TTestCase`) | estilo do PAM 6.1 |
| `gen\formularios\AJusteColunas\ErpAjusteColunas.UnitTests.dpr` | DUnitX | desatualizado (aponta para units inexistentes); nao usar |

- Nenhum teste de Service que herde `TServiceBase` no repo; o Exames nao tem projeto de teste ativo (duvida "b" do `SKILL.md`).
- DUnitX em `<resources>\dunitX` (`$(DUnitX)` no `DCC_UnitSearchPath`); Spring4D em `<resources>\Source`.
- Projeto de teste com framework diferente ja existente no modulo: manter o do projeto. Projeto novo: DUnitX (PDF 3).

## 3. Onde colocar e como montar
- Pasta de testes existente do modulo (`modulo-b\teste\`, `tabelas\fontes\teste\`, `prontuario\fontes\tests\`...); senao `<modulo>\fontes\teste\` (PAM 1.2).
- Unit `TestServices.<MOD>.<X>Service.pas`, uma fixture por Service.
- `.dpr` console DUnitX copiando a estrutura de `modulo-b\teste\FiscalTestes.dpr` (`{$APPTYPE CONSOLE}` fora do TestInsight, `{$STRONGLINKTYPES ON}`, `TDUnitX.CreateRunner`, `TDUnitXConsoleLogger`, `TDUnitXXMLNUnitFileLogger`, `System.ExitCode := EXIT_ERRORS`). Units do Service, interfaces, entidades, DTOs, `Gen.Result`, `Gen.Erro`, `Gen.Interfaces.IResult`, `Gen.Interfaces.IErro` no `.dpr`/`.dproj` ou no `DCC_UnitSearchPath`.
- Criar projeto de teste novo e etapa propria do planejamento, com aprovacao.
- O usuario compila e roda (console, IDE/TestInsight). O agente nao compila nem executa.
- **Sem banco**: nada de `PConnectionDados`, `TDbContext` real, `ConnectTestDatabase`, `UTCServer` (nil no runner: preencha os dados para o `preparePersist` nao chama-lo).

## 4. Isolar dependencias
- **Repository** (`IPagedRepository` herda `IInvokable`): `Mock<I...Repository>` funciona.
- **`TInterfacedObject` com `IDbContext` injetado** (modelo `modulo-b`): `Mock<IDbContext>` direto.
- **Service que herda `TServiceBase`** (achado de testabilidade): o construtor faz `fRepositoryBase := TRepositoryBase<T, TID>(fRepository)`. Com `Mock<>` no lugar do Repository esse cast nao aponta para um `TRepositoryBase` valido e `save`, `insert`, `delete`, `findById`, `startTransaction`/`commmitTransaction`/`rollbackTransaction` falham (AV). **Proposta a validar** (duvida "a"): Repository **fake** herdando `TRepositoryBase<T, Integer>`, sobrescrevendo os metodos virtuais usados (sem Session), construido com `Mock<IDbContext>`; a transacao fica verificavel no mock do contexto.
- **Service dependente** cuja interface herda `IServiceBase`: `IServiceBase` nao herda `IInvokable` nem tem `{$M+}`, entao `Mock<IOutroService>` provavelmente falha por falta de RTTI. Usar o service real com Repository fake, ou declarar a interface do Service novo herdando tambem de `IInvokable` se o usuario aprovar. Confirmar compilando.

## 5. Esqueleto (Service de `result-pattern.md` sec. 3) - PROPOSTA
Cenarios obrigatorios: **sucesso** (`IsSuccess`, commit), **validacao** (`IsFailure` com a mensagem esperada, sem transacao, nada gravado), **infraestrutura** (excecao no repositorio -> `IsFailure`, rollback, sem commit). Padrao AAA; nomes `Test<Metodo>_quando<Condicao>_deve<Resultado>`.

```pascal
unit TestServices.Exames.SIExemploService;

interface

uses
  DUnitX.TestFramework,
  System.SysUtils,
  Spring.Mocking,
  Spring.Collections,
  Gen.Interfaces.IResult,
  Gen.Interfaces.IDbContext,
  Repositories.RepositoryBase,
  Entidades.Exames.SIExemplo,
  Dtos.Exames.AmostraPendenteDto,
  Interfaces.Exames.ISIExemploRepository,
  Interfaces.Exames.ISIExemploService,
  Services.Exames.SIExemploService;

type
  TSIExemploRepositoryFake = class(TRepositoryBase<TSIExemplo, Integer>, ISIExemploRepository)
  private
    FFalharAoSalvar: Boolean;
    FQuantidadeSalvos: Integer;
  public
    function Save(const entity: TSIExemplo): TSIExemplo; overload; override;
    function buscarPorAmostra(const aIdAmostra: Integer): IList<TSIExemplo>;
    function buscarPendentes(const aIdModalidade: Integer): IList<TAmostraPendenteDto>;
    function buscarPendentePorId(const aIdAmostra: Integer): TAmostraPendenteDto;
    property FalharAoSalvar: Boolean read FFalharAoSalvar write FFalharAoSalvar;
    property QuantidadeSalvos: Integer read FQuantidadeSalvos;
  end;

  [TestFixture]
  TestTSIExemploService = class
  strict private
    FDbContext: Mock<IDbContext>;
    FRepositorioFake: TSIExemploRepositoryFake;
    FRepositorio: ISIExemploRepository;
    FService: ISIExemploService;
    function novaListaValida(const aQuantidade: Integer): IList<TSIExemplo>;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;
    [Test]
    procedure TestGravarLote_quandoValido_deveRetornarSucessoECommitar;
    [Test]
    procedure TestGravarLote_quandoAmostraNaoInformada_deveRetornarFalhaSemAbrirTransacao;
    [Test]
    procedure TestGravarLote_quandoRepositorioFalha_deveRetornarFalhaEFazerRollback;
    [Test]
    procedure TestBuscarPendentes_quandoModalidadeInvalida_deveRetornarFalha;
  end;

implementation

function TSIExemploRepositoryFake.Save(const entity: TSIExemplo): TSIExemplo;
begin
  if FFalharAoSalvar then
    raise Exception.Create('Falha simulada no banco');
  Inc(FQuantidadeSalvos);
  Result := entity;
end;

function TSIExemploRepositoryFake.buscarPorAmostra(const aIdAmostra: Integer): IList<TSIExemplo>;
begin
  Result := TCollections.CreateObjectList<TSIExemplo>(True);
end;

function TSIExemploRepositoryFake.buscarPendentes(const aIdModalidade: Integer): IList<TAmostraPendenteDto>;
begin
  Result := TCollections.CreateObjectList<TAmostraPendenteDto>(True);
end;

function TSIExemploRepositoryFake.buscarPendentePorId(const aIdAmostra: Integer): TAmostraPendenteDto;
begin
  Result := nil;
end;

procedure TestTSIExemploService.Preparar;
begin
  FDbContext := Mock<IDbContext>.Create;
  FRepositorioFake := TSIExemploRepositoryFake.Create(FDbContext);
  FRepositorio := FRepositorioFake;
  FService := TSIExemploService.Create(FRepositorio);
end;

procedure TestTSIExemploService.Limpar;
begin
  FService := nil;
  FRepositorio := nil;
  FRepositorioFake := nil;
end;

function TestTSIExemploService.novaListaValida(const aQuantidade: Integer): IList<TSIExemplo>;
var
  i: Integer;
  lEntidade: TSIExemplo;
begin
  Result := TCollections.CreateObjectList<TSIExemplo>(True);
  for i := 1 to aQuantidade do
  begin
    lEntidade := TSIExemplo.Create;
    lEntidade.Id_sicontrole_amostra := i;
    lEntidade.Id_tbusers := 'USUARIO';
    lEntidade.Data_hora_inclusao := EncodeDate(2026, 1, 1);
    Result.Add(lEntidade);
  end;
end;

procedure TestTSIExemploService.TestGravarLote_quandoValido_deveRetornarSucessoECommitar;
var
  lLista: IList<TSIExemplo>;
  lResultado: IResult<Boolean>;
begin
  lLista := novaListaValida(2);

  lResultado := FService.gravarLote(lLista);

  Assert.IsTrue(lResultado.IsSuccess);
  Assert.AreEqual(2, FRepositorioFake.QuantidadeSalvos);
  FDbContext.Received(Times.Once).StartTransaction;
  FDbContext.Received(Times.Once).Commit;
  FDbContext.Received(Times.Never).RollBack;
end;

procedure TestTSIExemploService.TestGravarLote_quandoAmostraNaoInformada_deveRetornarFalhaSemAbrirTransacao;
var
  lLista: IList<TSIExemplo>;
  lResultado: IResult<Boolean>;
begin
  lLista := novaListaValida(1);
  lLista[0].Id_sicontrole_amostra := 0;

  lResultado := FService.gravarLote(lLista);

  Assert.IsTrue(lResultado.IsFailure);
  Assert.AreEqual('Informe a amostra.', lResultado.Erro.Mensagem);
  Assert.AreEqual(0, FRepositorioFake.QuantidadeSalvos);
  FDbContext.Received(Times.Never).StartTransaction;
end;

procedure TestTSIExemploService.TestGravarLote_quandoRepositorioFalha_deveRetornarFalhaEFazerRollback;
var
  lLista: IList<TSIExemplo>;
  lResultado: IResult<Boolean>;
begin
  lLista := novaListaValida(2);
  FRepositorioFake.FalharAoSalvar := True;

  lResultado := FService.gravarLote(lLista);

  Assert.IsTrue(lResultado.IsFailure);
  Assert.IsTrue(Pos('Falha simulada no banco', lResultado.Erro.Mensagem) > 0);
  FDbContext.Received(Times.Once).StartTransaction;
  FDbContext.Received(Times.Once).RollBack;
  FDbContext.Received(Times.Never).Commit;
end;

procedure TestTSIExemploService.TestBuscarPendentes_quandoModalidadeInvalida_deveRetornarFalha;
var
  lResultado: IResult<IList<TAmostraPendenteDto>>;
begin
  lResultado := FService.buscarPendentes(0);

  Assert.IsTrue(lResultado.IsFailure);
  Assert.AreEqual('Informe a modalidade.', lResultado.Erro.Mensagem);
end;

initialization
  TDUnitX.RegisterTestFixture(TestTSIExemploService);

end.
```
Notas:
- `FRepositorioFake` e so referencia de leitura; quem mantem o objeto vivo e a interface. Nunca `Free`.
- Mensagens esperadas iguais as do Service (no codigo real, com acento e arquivo CP1252).
- Sem precedente de teste de `TServiceBase`: na primeira vez, o usuario compila e roda antes de replicar; se o fake nao compilar (ex.: overload de `Save`), registrar o erro e perguntar.

## 6. Service `TInterfacedObject` (mock direto, modelo `modulo-b`)
```pascal
FRepositorio := Mock<ISIExemploRepository>.Create;
FDbContext := Mock<IDbContext>.Create;
FRepositorio.Setup.Returns<IList<TAmostraPendenteDto>>(lLista).When.buscarPendentes(Arg.IsAny<Integer>);
FRepositorio.Setup.Raises<Exception>('Falha simulada no banco').When.Save(Arg.IsAny<TSIExemplo>);
FService := TAmostraPendenteConsultaService.Create(FRepositorio, FDbContext);
...
Assert.IsTrue(lResultado.IsFailure);
FDbContext.Received(Times.Once).RollBack;
FRepositorio.Received(Times.Once).buscarPendentes(3);
```
Recriar os mocks no `[Setup]` (a fixture do DUnitX e reaproveitada entre os testes).

## 7. Checklist do teste
- [ ] Um teste por regra de validacao relevante: `IsFailure` + `Erro.Mensagem` esperada.
- [ ] Sucesso: `IsSuccess`, o que foi gravado/devolvido e `Commit` uma vez.
- [ ] Falha de infraestrutura no meio da gravacao composta: `IsFailure`, `RollBack` uma vez, `Commit` nunca.
- [ ] Validacao que falha antes de gravar: `StartTransaction` nunca.
- [ ] Sem banco, `UTCServer`, form ou `Sleep`; fixture registrada no `initialization`.
- [ ] Sem comentarios no codigo de teste novo.
