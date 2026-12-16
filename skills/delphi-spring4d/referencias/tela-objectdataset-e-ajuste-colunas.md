# Tela Moderna: Form + Service + TObjectDataSet + ajuste de colunas

Vale somente para desenvolvimento novo com ordem explicita do usuario (ver `SKILL.md`). Base obrigatoria: `direcionamentos-componentes.md` sec. 3 (herdar `TFFormPadraoBase`; Prontuario: `Prontuario/regras-gerais-prontuario.md`), PAM 4.2 (logica so no Service), `Convencoes` sec. 5 (prefixos VCL) e skill `revisor-gramatical-ptbr` para textos de tela.

## 1. Regras da tela
- Herda `TFFormPadraoBase` (unit `UFFormPadraoBase`, `gen\formularios\Repository\UFFormPadraoBase.pas`). Nos eventos que a base tambem trata (`FormCreate`, `FormShow`, `FormClose`) chame `inherited;` primeiro.
- O Form fala **somente com Service(s)**: campo `F<X>Service: I<X>Service` resolvido uma vez no `FormCreate`. Nenhum `uses Interfaces...Repository`, nenhum campo `F...Repository`.
- O Form nao valida regra de negocio nem monta SQL: chama metodos `IResult` do Service, testa `IsFailure` e mostra `Erro.Mensagem`; so usa `Value` quando `IsSuccess` (`result-pattern.md` sec. 4). Nao grava pelos `save`/`delete` herdados de `IServiceBase`.
- Prefixos: `ods` (TObjectDataSet), `dts` (TDataSource), `grd`/`dbgrd` (TDBGrid), `btn`, `edt`, `pnl`... Locais `l`, sem variavel global (remova o `var SFExemplo: TSFExemplo;` gerado pela IDE se o form for criado sob demanda e ninguem usar a variavel).
- Evento global (`Application.OnMessage`, `Application.OnIdle`, `Screen.OnActiveFormChange`): se precisar, guarde o handler anterior no `FormCreate`/`FormShow` e restaure no `FormClose`/`FormDestroy`. Melhor ainda: evite.
- Mensagens ao usuario: `direcionamentos-componentes.md` nao define componente de mensagem (so `ExceptionsBase`, sec. 5). Usar `Lib.Mensagens` (`<resources>\delphi-design\Lib.Mensagens.pas`): `MsgAlerta(ARotulo)`, `MsgErro(ARotulo, ADetalhes)`, `MsgInformacao`, `MsgSucesso`, `NotificacaoAlerta/Erro/Sucesso/Informacao(ARotulo)`. Atencao: o `MsgErro(E, ...)` muito usado no repo e o de `FGen` (Legacy), com outra assinatura.

## 2. Esqueleto do Form (.pas)
```pascal
unit SIExemplo;

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  Vcl.Grids,
  Vcl.DBGrids,
  Data.DB,
  Spring.Collections,
  Spring.Container,
  Spring.Data.ObjectDataSet,
  Gen.Interfaces.IResult,
  Lib.Mensagens,
  UFFormPadraoBase,
  Dtos.Exames.AmostraPendenteDto,
  Interfaces.Exames.ISIExemploService;

type
  TSFExemplo = class(TFFormPadraoBase)
    pnlFiltro: TPanel;
    edtModalidade: TEdit;
    btnPesquisar: TButton;
    grdAmostras: TDBGrid;
    odsAmostras: TObjectDataSet;
    dtsAmostras: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure btnPesquisarClick(Sender: TObject);
  private
    FSIExemploService: ISIExemploService;
    FListaAmostras: IList<TAmostraPendenteDto>;
    procedure carregarGrid(const aLista: IList<TAmostraPendenteDto>);
  end;

implementation

{$R *.dfm}

procedure TSFExemplo.FormCreate(Sender: TObject);
begin
  inherited;
  FSIExemploService := GlobalContainer.Resolve<ISIExemploService>;
end;

procedure TSFExemplo.btnPesquisarClick(Sender: TObject);
var
  lResultado: IResult<IList<TAmostraPendenteDto>>;
begin
  lResultado := FSIExemploService.buscarPendentes(StrToIntDef(edtModalidade.Text, 0));
  if lResultado.IsFailure then
  begin
    MsgAlerta(lResultado.Erro.Mensagem);
    Exit;
  end;
  carregarGrid(lResultado.Value);
end;

procedure TSFExemplo.carregarGrid(const aLista: IList<TAmostraPendenteDto>);
begin
  FListaAmostras := aLista;
  odsAmostras.Close;
  odsAmostras.DataList := FListaAmostras as IObjectList;
  odsAmostras.Open;
end;

end.
```
- Falha de validacao/regra chega como `IsFailure` (nao como excecao): o Form nao precisa de `try..except` para isso. Excecao inesperada segue o tratamento global. Nunca `except` vazio.
- A lista fica num campo (`FListaAmostras`) enquanto a grid estiver aberta: o `TObjectDataSet` le os objetos dela.
- Registro corrente: `odsAmostras.GetCurrentModel<TAmostraPendenteDto>` (devolve o objeto do DTO; nao libere).
- Gravar: montar/alterar a entidade e chamar o metodo `IResult` do Service (`gravar`, `gravarLote`, `excluir`), tratando `IsFailure`. O Form nao abre transacao nem chama `save` herdado.
- Precedente real do padrao `DataList`: `exames\fontes\TelaMonitorAmostras.pas` (`getDados`, linhas ~1262-1281 e ~1183). Esse form tambem resolve `ITBCampo_favoritoRepository` direto (linha ~604): **nao copie** essa parte.

## 3. .dfm
- `TObjectDataSet` (`odsAmostras`) + `TDataSource` (`dtsAmostras.DataSet = odsAmostras`) + `TDBGrid` (`grdAmostras.DataSource = dtsAmostras`).
- `Columns[i].FieldName` da grid = **nome da propriedade** do DTO/entidade (ex.: `Id_amostra`, `Desc_status`); `Title.Caption` em portugues correto.
- Editar `.dfm` existente: skill `delphi-edicao-segura` (Perl em modo `:raw`). Form novo: criar `.pas` e `.dfm` pelo metodo de arquivo novo (`camadas-e-esqueletos.md` sec. 1) e registrar no `.dpr`/`.dproj` com `{NomeDoForm}`/`<Form>`.

## 4. Ajuste de colunas (componente oficial)
Form generico: `gen\formularios\AJusteColunas\ufrmAjusteDeColunas.pas`, classe `TfrmAjusteColunas` (herda `TFFormPadraoBase`; arquivo em **UTF-8 com BOM**). Ele mesmo grava as preferencias na tabela `TBCAMPO_FAVORITO` (entidade `TTBCampo_favorito`: `Nome_campo`, `Posicao_coluna`, `Largura_coluna`, `Visivel`). O cabecalho da unit exige **analise de impacto** antes de alterar a propria tela de ajuste.

Construtor:
```pascal
constructor Create(AOwner: TComponent; ATitleForm: string; AGridColumns: TDBGridColumns; AGridHight, AGridWidht: Integer;
  AID_Modulo: Integer; AID_Users: string; ANomeForm: string; ANomeGrid: string; ATeveAlteracao: Boolean; AColunasIgnoradas: TStrings);
```
- Propriedade `CamposSelecionados: TStringList` (pertence ao form de ajuste; nao liberar).
- O botao Gravar so habilita com **no minimo 3 colunas** marcadas (`ValidaQuantidadeMinimaCheckboxes(3)`); a coluna `Sel.` nao conta.
- `ANomeForm`/`ANomeGrid` sao a chave do layout salvo: use sempre os mesmos textos ao abrir o ajuste e ao reaplicar o layout.
- `AID_Modulo`: id do modulo em `TBMODULO` (as telas do Exames usam `6`); declare constante em vez de numero solto.

Uso (abrir o ajuste e aplicar as colunas escolhidas):
```pascal
procedure TSFExemplo.btnAjustarColunasClick(Sender: TObject);
var
  lAjusteColunas: TfrmAjusteColunas;
  lColunasIgnoradas: TStringList;
  i: Integer;
begin
  lColunasIgnoradas := TStringList.Create;
  try
    lColunasIgnoradas.Add('Sel.');
    lAjusteColunas := TfrmAjusteColunas.Create(Self, 'Ajustar Colunas', grdAmostras.Columns, grdAmostras.Height,
      grdAmostras.Width, ID_MODULO_EXAMES, s_User, NOME_FORM_LAYOUT, NOME_GRID_LAYOUT, FGridTeveAlteracao, lColunasIgnoradas);
    try
      if lAjusteColunas.ShowModal = mrOk then
        for i := 0 to grdAmostras.Columns.Count - 1 do
          grdAmostras.Columns[i].Visible :=
            lAjusteColunas.CamposSelecionados.IndexOf(grdAmostras.Columns[i].Title.Caption) >= 0;
    finally
      FreeAndNil(lAjusteColunas);
      FGridTeveAlteracao := False;
    end;
  finally
    FreeAndNil(lColunasIgnoradas);
  end;
end;
```
- Colunas ignoradas: captions que nao devem aparecer na lista (ex.: `Sel.` do checkbox). Os forms atuais passam `''` quando nao ha coluna a ignorar.
- `FGridTeveAlteracao`: campo `Boolean` do form, marcado `True` quando o usuario move/redimensiona coluna (eventos da grid), para o ajuste saber que ha mudanca a salvar.
- Usuario logado: a variavel que o modulo ja usa (no Exames, `s_User`).
- Exemplos de uso: `exames\fontes\TelaRegistroAmostra.pas` (`btnFiltraColunasClick`, ~806-835; `AplicarLayoutSalvoBD`, ~746), `exames\fontes\TelaPainelAmostras.pas` (~360-385 e ~535-560; tela de exemplo citada no cabecalho do `ufrmAjusteDeColunas.pas`), `exames\fontes\TelaMonitorAmostras.pas` (`AplicarLayoutSalvoBD`, ~208).

Reaplicar o layout salvo (ao abrir a tela e depois do ajuste):
- Helpers prontos em `gen\classes\utils\Funcoes.Modulo.pas` (`TFuncoesModulo`): `AplicarLayoutSalvoBD(Grid, Lista)` (cria a coluna `Selecionado`/`Sel.` na posicao 0), `AplicarLayoutSalvoBDSemColunaSel(Grid, Lista)` e `AplicarLayoutSalvo(Grid, ListaCampos)`. Outros modulos: procure helper equivalente antes de criar (regra de classes genericas da skill `delphi-regras-projeto`).
- A lista `IList<TTBCampo_favorito>` deve vir de **Service**: `IITBCampo_favoritoService.FindByUsuarioGridModuloFormulario(aUsuario, aIdModulo, aNomeFormulario, aNomeGrid)` (interface em `gen\Interfaces\Geral\Interfaces.Geral.ITBCampo_favoritoService.pas`; sim, o nome tem dois "I"). Os forms atuais chamam `ITBCampo_favoritoRepository.getAll(...)` direto: isso viola "Form so fala com Service" e o `getAll` concatena SQL; **nao repetir** em codigo novo.
- Limitacao conhecida do metodo do Service: ele filtra `FindAll` em memoria e nao ordena por `POSICAO_COLUNA`. Se a ordem importar ou a tabela for grande, registre a duvida no planejamento (corrigir o Service/Repository de campo favorito e alteracao em componente compartilhado e exige aprovacao do usuario e analise de impacto).

```pascal
procedure TSFExemplo.aplicarLayoutSalvo;
var
  lLayout: IList<TTBCampo_favorito>;
begin
  lLayout := FCampoFavoritoService.FindByUsuarioGridModuloFormulario(s_User, ID_MODULO_EXAMES, NOME_FORM_LAYOUT, NOME_GRID_LAYOUT);
  TFuncoesModulo.AplicarLayoutSalvoBD(grdAmostras, lLayout);
end;
```
(`FCampoFavoritoService := GlobalContainer.Resolve<IITBCampo_favoritoService>;` no `FormCreate`; o executavel precisa ter `ITBCampo_favoritoRepository` e `IITBCampo_favoritoService` registrados no DI, como em `Exames.DependencyInjection.pas`.)
