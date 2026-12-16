# Injecao de dependencia (GlobalContainer) e registro no .dpr/.dproj

Vale somente para desenvolvimento novo com ordem explicita do usuario (ver `SKILL.md`). Base: PDFs 1 e 2 (`<pasta-pdfs-novos-padroes>`), PAM sec. 5 e sec. 1.2.

## 1. Onde fica o registro
Cada executavel tem uma unit de registro em `<modulo>\fontes\` com uma procedure chamada pelo `.dpr`:

| Modulo | Unit | Observacao |
|--------|------|-----------|
| Exames | `exames\fontes\Exames.DependencyInjection.pas` (`RegisterDependencies`) | `GlobalContainer.Build()` no fim da procedure; chamada no `ErpExames.dpr` logo apos `Application.Initialize; TTraducao.Traduzir;` |
| Tabelas | `tabelas\fontes\Tabelas.DependecyInjection.pas` | `GlobalContainer.Build` chamado no `ErpTabelas.dpr`, depois de `RegisterDependencies()` |
| Outros | `modulo-a\fontes\ModuloA.DependencyInjection.pas`, `modulo-a\fontes\Atendimento.DependencyInjection.pas`, `modulo-b\fontes\ModuloB.DependencyInjection.pas`, `cirurgico\fontes\Cirurgico.DependencyInjection.pas`, `prontuario\fontes\Prontuario.DependencyInjection.pas`, `modulo-c\fontes\Gestao.DependecyInjection.pas` | conferir onde o `Build` e chamado antes de editar |

Regra pratica: **use a unit de DI que ja existe no modulo** (o nome real pode divergir do PAM, que escreve `[Modulo].DependecyInjection.pas`). So crie uma nova se o modulo nao tiver nenhuma, e nesse caso pergunte o nome ao usuario.

Se a tela nova for usada por mais de um executavel (ex.: form generico em `gen\formularios`), as interfaces dela precisam estar registradas no DI de **cada** executavel que a abre.

## 2. Como registrar
Fonte oficial: PDF `1 - Tutorial Spring4D - Instalação e Uso.pdf` (sec. 3 a 7) + PAM 5.2.
- `GlobalContainer.RegisterType<IInterface, TClasse>` registra como **Transient** (padrao do Spring4D: nova instancia a cada `Resolve`).
- `.AsSingleton` so quando necessario (uma instancia compartilhada): hoje e o `IDbContext`, que ja esta registrado primeiro em cada unit de DI (nao duplicar). `.AsSingletonPerThread` existe, sem uso previsto.
- `GlobalContainer.Build` **depois** de todos os registros; nada registrado depois do `Build`.
- Ordem: `IDbContext` Singleton, Repositories, Services, `Build`.

```pascal
GlobalContainer.RegisterType<ISIExemploRepository, TSIExemploRepository>;
GlobalContainer.RegisterType<ISIExemploService, TSIExemploService>;
```
ou, se a unit do modulo usa lifetime explicito:
```pascal
GlobalContainer.RegisterType<ISIExemploRepository, TSIExemploRepository>.AsTransient();
GlobalContainer.RegisterType<ISIExemploService, TSIExemploService>.AsTransient();
```
- As duas formas sao equivalentes (o PAM escreve `.AsTransient()`; o PDF e o `Exames.DependencyInjection.pas` usam sem sufixo). **Siga o estilo do arquivo de DI do modulo**; nao altere linhas existentes.
- Inserir as linhas **antes** do `Build`, junto do bloco do mesmo assunto, sem comentario novo.
- Incluir no `uses` da unit de DI as quatro units: `Interfaces.<MOD>.ISIExemploRepository`, `Repositories.<MOD>.SIExemploRepository`, `Interfaces.<MOD>.ISIExemploService`, `Services.<MOD>.SIExemploService`.
- **Injecao por construtor** (preferida pelo PDF, e a que permite injetar `Mock<>` nos testes): dependencias como parametros interface do construtor. `[Inject]` em campo/propriedade (unit `Spring.Container.Common`) so quando nao der para usar construtor; a excecao ja existente e `TRepositoryBase.Create([Inject] aContext: IDbContext)`.
- Interface (PDF 2): GUID unico, implementacao herda `TInterfacedObject` (ou base que conte referencias), variavel do tipo interface, **sem `Free`**.
- Construtor do Service: o container escolhe o construtor cujos parametros ele consegue resolver. Todo parametro interface do construtor precisa estar registrado (ex.: `TTBCboProService.create(aRepository, aTBSiglaConsProfService)` exige `ITBSiglaConsProfService` registrado).
- `TRepositoryBase.Create([Inject] aContext: IDbContext)` recebe o contexto Singleton; nao crie Repository com `.Create` manual em codigo de producao.
- Edicao da unit de DI: skill `delphi-edicao-segura` (Perl). Verifique antes o encoding (`file`); `Exames.DependencyInjection.pas` hoje e ISO-8859/CRLF.

Resolver (somente no Form ou em outra camada de apresentacao):
```pascal
FSIExemploService := GlobalContainer.Resolve<ISIExemploService>;
```
Nunca `GlobalContainer.Resolve<I...Repository>` em Form.

## 3. Registrar a unit no .dpr e no .dproj
Toda unit nova precisa entrar nos **dois** arquivos do executavel (ex.: `exames\fontes\ErpExames.dpr` e `ErpExames.dproj`). Atencao ao encoding: `ErpExames.dpr` e `ErpExames.dproj` sao **UTF-8 com BOM**; preserve.

`.dpr`, clausula `uses` (caminho relativo a pasta do .dpr; mantenha a virgula/ponto-e-virgula corretos):
```pascal
  Entidades.Exames.SIExemplo in '..\..\gen\Entidades\Exames\Entidades.Exames.SIExemplo.pas',
  Interfaces.Exames.ISIExemploRepository in '..\..\gen\Interfaces\Exames\Interfaces.Exames.ISIExemploRepository.pas',
  Repositories.Exames.SIExemploRepository in '..\..\gen\Repositories\Exames\Repositories.Exames.SIExemploRepository.pas',
  Interfaces.Exames.ISIExemploService in '..\..\gen\Interfaces\Exames\Interfaces.Exames.ISIExemploService.pas',
  Services.Exames.SIExemploService in '..\..\gen\Services\Exames\Services.Exames.SIExemploService.pas',
  SIExemplo in 'SIExemplo.pas' {SFExemplo},
```
- Form: depois do caminho, `{NomeDoForm}` (o `Name` do form no .dfm).
- Form que nao deve ser auto-criado: **nao** adicionar `Application.CreateForm` para ele.

`.dproj`, dentro do `<ItemGroup>` dos `DCCReference` (mesma ordem do .dpr, se possivel):
```xml
<DCCReference Include="..\..\gen\Services\Exames\Services.Exames.SIExemploService.pas"/>
<DCCReference Include="SIExemplo.pas">
    <Form>SFExemplo</Form>
</DCCReference>
```
- Use o mesmo recuo (tabs) das linhas vizinhas.
- Projeto de teste: as units do Service testado (e dependencias) tambem entram no `.dpr`/`.dproj` do projeto de teste (ver `testes-unitarios.md`).

## 4. Validacao apos a etapa
```bash
git diff --stat
git ls-files --eol exames/fontes/ErpExames.dpr exames/fontes/ErpExames.dproj exames/fontes/Exames.DependencyInjection.pas
grep -n "SIExemplo" exames/fontes/ErpExames.dpr exames/fontes/ErpExames.dproj exames/fontes/Exames.DependencyInjection.pas
```
Esperado: somente as linhas novas, sem `w/mixed`, BOM preservado nos arquivos UTF-8. A compilacao e feita pelo usuario na IDE.
