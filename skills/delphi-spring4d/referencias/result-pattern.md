# Result Pattern (IResult<T>) no Service

Fonte oficial: `5 - Tutorial Result Pattern.pdf`. Implementacao real no repo (somente leitura):
- `gen\Interfaces\Gen.Interfaces.IResult.pas` (`IResult<T>`: `IsSuccess`, `IsFailure()`, `Erro: IErro`, `Value: T`).
- `gen\Gen.Result.pas` (`TResult<T>`: `Success(AValue; AOwnObject = True)`, `Failure(AFailure: IErro)`).
- `gen\Interfaces\Gen.Interfaces.IErro.pas` + `gen\Gen.Erro.pas` (`TErro.Create(AMensagem; AHttpCodigo = 0; ACodigoMensagem = 0; APossivelCorrecao = '')`; leitura por `Erro.Mensagem`, `Erro.CodigoMensagem`, `Erro.PossivelCorrecao`, `Erro.HttpCodigo`; constante `MENSAGEM_NAO_ENCONTRADO = 1`).
- Value Objects: `gen\ValueObjects\Gen.ValueObjects.Cpf.pas` (`TCpf.Builder(const ACpf: string): IResult<TCpf>`), `...Cnpj.pas`, `...CnpjCpf.pas`.

Services que ja usam (todos `TInterfacedObject`; nenhum `TServiceBase` usa IResult hoje):
- `gen\Services\Fiscal\Services.Fiscal.ExemploTributoService.pas` (**modelo**: validacao -> `Failure`, transacao com `IDbContext`, `except` -> `RollBack` + `Failure`).
- `gen\Services\Cirurgico\Services.Cirurgico.UsuarioExternoService.pas` (repasse `if liberarResult.IsFailure then Exit(TResult<Boolean>.Failure(liberarResult.Erro))`).
- `gen\Services\Tabelas\Services.Tabelas.RelacionamentoGruposModulosReferenciaService.pas` (validacoes `ValidaCampo*: IResult<Boolean>`; o `Salvar` grava varias tabelas **sem transacao**: nao copiar).
- Outros: `Services.Fiscal.FiscalConsultaLoteService.pas`, `Services.Fiscal.FiscalLimpezaService.pas`, `Services.Fiscal.FiscalParametrosService.pas`, `Services.Esocial.CadastroUsuarioCertificadoDigitalService.pas`, `Services.Gestao.MatrizRiscoService.pas`, `Services.Comum.EmailService.pas`.
- Form que consome: `tabelas\fontes\UCadastroModuloReferencia.pas` (`if Result.IsFailure then ... Result.Erro.Mensagem`).

## 1. Regras
1. Metodo publico do Service que valida entrada ou aplica regra de negocio devolve `IResult<T>`. Sem valor util: `IResult<Boolean>` com `Success(True)`.
2. Validacao/regra violada: `Exit(TResult<T>.Failure(TErro.Create('Mensagem em portugues correto.')))`. Nunca `raise` para isso.
3. Falha vinda de outro `IResult`: `Exit(TResult<T>.Failure(lOutroResult.Erro))` (repassa o mesmo `IErro`, como no PDF).
4. Excecao so para o inesperado/infraestrutura (banco, conexao, falha de gravacao). Ela e capturada **no Service**: `rollbackTransaction()` (se havia transacao) e `Exit(TResult<T>.Failure(TErro.Create('Nao foi possivel ...: ' + E.Message)))`. Nao relancar para o Form, nao engolir sem `Failure`. `ExceptionsBase` continua valido para classes de excecao de infraestrutura que o proprio Service/Repository precise lancar internamente.
5. O Form testa `IsFailure` e mostra `Erro.Mensagem`; so usa `Value` quando `IsSuccess`.
6. Variavel local de resultado: tipo interface (`IResult<T>`), nunca `TResult<T>`; nunca `Free`.

## 2. Armadilha de memoria: `AOwnObject`
`TResult<T>.Success(AValue; AOwnObject = True)`: quando `T` e classe, o destrutor do result **libera o `Value`**. Consequencias:
- `Success(lEntidade)` com entidade que pertence a uma `IList`, ao Form ou a outro dono -> double free. Use `Success(lEntidade, False)` ou devolva `IResult<Boolean>`.
- Com `AOwnObject = True` o objeto morre junto com o ultimo `IResult` que o referencia: o chamador deve guardar o result enquanto usar `Value`.
- `T` interface (`IList<TDto>`) ou primitivo: sem efeito, contagem de referencia normal. Preferir `IResult<IList<TDto>>` para listas.

## 3. Esqueleto (Service `TServiceBase` com hooks) - PROPOSTA
Os hooks `preparePersist`/`validatePersist`/`prepareDelete`/`validateDelete` do `TServiceBase` sao **procedures** chamadas dentro de `save`/`insert`/`delete`: so conseguem sinalizar erro com `raise`. Nao ha precedente de `TServiceBase` com `IResult` no repo. Forma proposta, coerente com a base e com o modelo `Fiscal`:
- Regra de negocio em funcoes privadas `validar<Algo>(...): IResult<Boolean>`, chamadas pelo metodo publico **antes** de abrir transacao/gravar.
- `validatePersist`/`validateDelete` **nao** sao sobrescritos para regra de negocio (ficariam como `raise`). `preparePersist`/`prepareDelete` continuam para preencher dados automaticos.
- Gravacao pelo metodo publico `IResult` (`gravar`, `gravarLote`, `excluir`), que chama os `save`/`insert`/`delete` herdados (os hooks `prepare*` rodam).
- O Form **nao** chama `save`/`delete` herdados de `IServiceBase` (pulam o Result); so os metodos `IResult`.

```pascal
unit Services.Exames.SIExemploService;

interface

uses
  System.SysUtils,
  Spring.Collections,
  Gen.Result,
  Gen.Erro,
  Gen.Interfaces.IResult,
  UprUTCServer,
  Services.ServiceBase,
  Entidades.Exames.SIExemplo,
  Dtos.Exames.AmostraPendenteDto,
  Interfaces.Exames.ISIExemploRepository,
  Interfaces.Exames.ISIExemploService;

type
  TSIExemploService = class(TServiceBase<TSIExemplo, Integer, ISIExemploRepository>, ISIExemploService)
  private
    function validarEntidade(const aEntidade: TSIExemplo): IResult<Boolean>;
  protected
    procedure preparePersist(const aEntidade: TSIExemplo); overload; override;
  public
    function buscarPendentes(const aIdModalidade: Integer): IResult<IList<TAmostraPendenteDto>>;
    function gravar(const aEntidade: TSIExemplo): IResult<Boolean>;
    function gravarLote(const aLista: IList<TSIExemplo>): IResult<Boolean>;
    function excluir(const aId: Integer): IResult<Boolean>;
  end;

implementation

procedure TSIExemploService.preparePersist(const aEntidade: TSIExemplo);
begin
  if not aEntidade.Data_hora_inclusao.HasValue then
    aEntidade.Data_hora_inclusao := UTCServer.DataHoraAtual;
end;

function TSIExemploService.validarEntidade(const aEntidade: TSIExemplo): IResult<Boolean>;
begin
  if not Assigned(aEntidade) then
    Exit(TResult<Boolean>.Failure(TErro.Create('Informe o registro.')));

  if aEntidade.Id_sicontrole_amostra <= 0 then
    Exit(TResult<Boolean>.Failure(TErro.Create('Informe a amostra.')));

  if Trim(aEntidade.Id_tbusers) = '' then
    Exit(TResult<Boolean>.Failure(TErro.Create('Informe o usuario.')));

  Result := TResult<Boolean>.Success(True);
end;

function TSIExemploService.buscarPendentes(const aIdModalidade: Integer): IResult<IList<TAmostraPendenteDto>>;
begin
  if aIdModalidade <= 0 then
    Exit(TResult<IList<TAmostraPendenteDto>>.Failure(TErro.Create('Informe a modalidade.')));

  Result := TResult<IList<TAmostraPendenteDto>>.Success(fRepository.buscarPendentes(aIdModalidade));
end;

function TSIExemploService.gravar(const aEntidade: TSIExemplo): IResult<Boolean>;
var
  lValidacao: IResult<Boolean>;
begin
  lValidacao := validarEntidade(aEntidade);
  if lValidacao.IsFailure then
    Exit(TResult<Boolean>.Failure(lValidacao.Erro));

  try
    save(aEntidade);
  except
    on E: Exception do
      Exit(TResult<Boolean>.Failure(TErro.Create('Nao foi possivel gravar o registro: ' + E.Message)));
  end;

  Result := TResult<Boolean>.Success(True);
end;

function TSIExemploService.gravarLote(const aLista: IList<TSIExemplo>): IResult<Boolean>;
var
  lEntidade: TSIExemplo;
  lValidacao: IResult<Boolean>;
begin
  if (not Assigned(aLista)) or (aLista.Count = 0) then
    Exit(TResult<Boolean>.Failure(TErro.Create('Informe ao menos um registro para gravar.')));

  for lEntidade in aLista do
  begin
    lValidacao := validarEntidade(lEntidade);
    if lValidacao.IsFailure then
      Exit(TResult<Boolean>.Failure(lValidacao.Erro));
  end;

  startTransaction();
  try
    for lEntidade in aLista do
      save(lEntidade);
    commmitTransaction();
  except
    on E: Exception do
    begin
      rollbackTransaction();
      Exit(TResult<Boolean>.Failure(TErro.Create('Nao foi possivel gravar os registros: ' + E.Message)));
    end;
  end;

  Result := TResult<Boolean>.Success(True);
end;

function TSIExemploService.excluir(const aId: Integer): IResult<Boolean>;
var
  lEntidade: TSIExemplo;
begin
  if aId <= 0 then
    Exit(TResult<Boolean>.Failure(TErro.Create('Registro invalido para exclusao.')));

  lEntidade := findById(aId);
  if not Assigned(lEntidade) then
    Exit(TResult<Boolean>.Failure(TErro.Create('Registro nao encontrado.')));

  try
    try
      delete(lEntidade);
    except
      on E: Exception do
        Exit(TResult<Boolean>.Failure(TErro.Create('Nao foi possivel excluir o registro: ' + E.Message)));
    end;
  finally
    FreeAndNil(lEntidade);
  end;

  Result := TResult<Boolean>.Success(True);
end;

end.
```
Observacoes:
- Mensagens sem acento so porque este arquivo e ASCII; no codigo real use portugues correto ("usuário", "não", "exclusão") e o arquivo final em Windows-1252.
- `save(aEntidade)` simples (sem transacao propria) no `gravar`: e uma unica entidade. Para gravar uma unica entidade com transacao explicita use o mesmo bloco do `gravarLote`.
- `Exit` dentro de `try..except` e permitido; dentro de `try..finally` o `finally` executa antes de sair (por isso o `FreeAndNil` do `excluir` fica no `finally`).
- Lista vazia em consulta de tela: proposta `Success` com lista vazia (grid vazia); confirmar com o usuario (duvida "d" do SKILL.md).
- Interface do Service declara os mesmos metodos com `IResult<...>`; uses `Gen.Interfaces.IResult`.

## 4. Consumo no Form
```pascal
procedure TSFExemplo.btnGravarClick(Sender: TObject);
var
  lResultado: IResult<Boolean>;
begin
  lResultado := FSIExemploService.gravar(FEntidadeAtual);
  if lResultado.IsFailure then
  begin
    MsgAlerta(lResultado.Erro.Mensagem);
    Exit;
  end;
  NotificacaoSucesso('Registro gravado com sucesso.');
end;
```
- `direcionamentos-componentes.md` nao define componente de mensagem (so `ExceptionsBase`, sec. 5). Usar `Lib.Mensagens` (`<resources>\delphi-design`): `MsgAlerta(ARotulo)`, `MsgErro(ARotulo, ADetalhes)`, `MsgInformacao`, `MsgSucesso`, `NotificacaoAlerta/Erro/Sucesso/Informacao(ARotulo)`. O form legado `UCadastroModuloReferencia.pas` usa `Application.MessageBox`: nao copiar.
- Excecao que ainda chegue ao Form (bug, falha fora do Service) segue o tratamento global; nao criar `except` vazio.

## 5. Teste
Ver `testes-unitarios.md` sec. 4: `Assert.IsTrue(lResultado.IsSuccess)`, `Assert.IsTrue(lResultado.IsFailure)` + `Assert.AreEqual('mensagem', lResultado.Erro.Mensagem)`, e rollback com `Mock<IDbContext>`.
