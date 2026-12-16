<#
.SYNOPSIS
    Gera o relatório semanal de consumo de IA (HTML + JSON de histórico).
.EXAMPLE
    .\Gerar-RelatorioSemanal.ps1 -Semana 2026-W47 -SemJira -Abrir
#>
[CmdletBinding()]
param(
    [string]$Semana,
    [switch]$SemJira,
    [switch]$Abrir,
    [string]$Rotulo
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\Consumo.ps1')
. (Join-Path $PSScriptRoot 'lib\Limite.ps1')
. (Join-Path $PSScriptRoot 'lib\Html.ps1')

function Get-InicioSemanaIso([int]$Ano, [int]$Num) {
    $jan4 = New-Object DateTime $Ano, 1, 4
    $dow = [int]$jan4.DayOfWeek
    if ($dow -eq 0) { $dow = 7 }
    return $jan4.AddDays(1 - $dow).AddDays(7 * ($Num - 1))
}

function Get-SemanaIso([DateTime]$Data) {
    $dow = [int]$Data.DayOfWeek
    if ($dow -eq 0) { $dow = 7 }
    $quinta = $Data.Date.AddDays(4 - $dow)
    $num = [int][Math]::Floor(($quinta.DayOfYear - 1) / 7) + 1
    return ('{0}-W{1:00}' -f $quinta.Year, $num)
}

if (-not $Semana) { $Semana = Get-SemanaIso (Get-Date) }
if ($Semana -notmatch '^(\d{4})-W(\d{1,2})$') { throw "Semana inválida: '$Semana'. Use o formato 2026-W47." }
$ano = [int]$Matches[1]
$num = [int]$Matches[2]
$Semana = '{0}-W{1:00}' -f $ano, $num
$ini = Get-InicioSemanaIso $ano $num
$fim = $ini.AddDays(7)

$cfg = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'config.json')) | ConvertFrom-Json
$avisos = New-Object 'System.Collections.Generic.List[string]'

Write-Host "Semana $Semana ($($ini.ToString('yyyy-MM-dd')) a $($fim.AddDays(-1).ToString('yyyy-MM-dd')))"
$cron = [Diagnostics.Stopwatch]::StartNew()

$tr = Read-Transcricoes -Cfg $cfg -Ini $ini -Fim $fim
foreach ($a in $tr.Avisos) { $avisos.Add($a) }
Set-Ponderacao -Registros $tr.Registros -Cfg $cfg
Write-Host ("Transcrições: {0} mensagens em {1} sessões ({2:N1} s)" -f $tr.Registros.Count, $tr.Sessoes.Count, $cron.Elapsed.TotalSeconds)

$hist = Read-HistoricoUso -Cfg $cfg
foreach ($a in $hist.Avisos) { $avisos.Add($a) }
$lim = Get-ConsumoDiarioLimite -Snapshots $hist.Snapshots -JanelaId 'seven_day' -Ini $ini -Fim $fim
$limF = Get-ConsumoDiarioLimite -Snapshots $hist.Snapshots -JanelaId 'seven_day_fable' -Ini $ini -Fim $fim

if ($null -eq $lim.semana) {
    $avisos.Add('Sem histórico do % do limite nesta semana: as colunas de % do limite ficam n/d. O histórico só existe a partir da instalação do registro no coletor do widget (2026-11-17).')
}
else {
    $diaPrimeiro = $lim.primeiroSnapshot.Substring(0, 10)
    $semDado = @($lim.dias.Keys | Where-Object { $_ -gt $diaPrimeiro -and $null -eq $lim.dias[$_].pct -and @($tr.Registros | Where-Object Dia -eq $_).Count -gt 0 })
    if ($semDado.Count -gt 0) { $avisos.Add('Dias com consumo de tokens mas sem snapshot do limite: ' + ($semDado -join ', ') + '. O % desses dias aparece no próximo dia medido.') }
    $antes = @($lim.dias.Keys | Where-Object { $_ -lt $diaPrimeiro -and @($tr.Registros | Where-Object Dia -eq $_).Count -gt 0 })
    if ($antes.Count -gt 0) { $avisos.Add('Dias anteriores ao início do histórico do limite (sem %): ' + ($antes -join ', ') + '. Os tokens desses dias aparecem, mas sem % estimado.') }
    if ($lim.primeiroSnapshot -and [DateTime]::ParseExact($lim.primeiroSnapshot, 'yyyy-MM-dd HH:mm', $null) -gt $ini) {
        $avisos.Add("Histórico do limite incompleto: o primeiro snapshot é de $($lim.primeiroSnapshot); o consumo anterior a ele na semana não está no %.")
    }
}
$ultimoSnap = $null
if ($hist.Snapshots.Count -gt 0) { $ultimoSnap = $hist.Snapshots[$hist.Snapshots.Count - 1] }
if ($ultimoSnap -and $fim -gt (Get-Date) -and ((Get-Date) - $ultimoSnap.Em).TotalHours -gt 1) {
    $avisos.Add("O último snapshot do widget é de $($ultimoSnap.Em.ToString('yyyy-MM-dd HH:mm')) (mais de 1 h): o coletor pode estar parado.")
}

$pctDia = @{}
foreach ($k in $lim.dias.Keys) { $pctDia[$k] = $lim.dias[$k].pct }
$ag = Get-Agregados -Registros $tr.Registros -Sessoes $tr.Sessoes -PctDia $pctDia
if ($ag.temPct) { $ag.total.pctLimiteEstimado = $lim.semana }

if ($SemJira) { $avisos.Add('Executado com -SemJira: seções do Jira não consultadas.') }
else { $avisos.Add('Integração com o Jira ainda não implementada (Etapa 2).') }
if ($tr.Registros.Count -eq 0) { $avisos.Add('Nenhuma mensagem encontrada nas transcrições para esta semana (o Claude Code apaga transcrições antigas).') }

$pastaSaida = [string]$cfg.pastaSaida
$pastaHist = Join-Path $pastaSaida 'historico'
New-Item -ItemType Directory -Force -Path $pastaHist | Out-Null

$dados = @{
    Semana = $Semana
    InicioTxt = $ini.ToString('dd/MM/yyyy')
    FimTxt = $fim.AddDays(-1).ToString('dd/MM/yyyy')
    GeradoEm = (Get-Date).ToString('dd/MM/yyyy HH:mm')
    Rotulo = $Rotulo
    Avisos = $avisos
    Agregados = $ag
    Limite = $lim
    LimiteFable = $limF
    PesosTokens = $cfg.pesosTokens
    PesosModelo = $cfg.pesosModelo
    PastaProjetos = $cfg.pastaProjetos
}
$html = New-RelatorioHtml -D $dados
$utf8 = New-Object System.Text.UTF8Encoding($false)
$arqHtml = Join-Path $pastaSaida ("relatorio-semana-$Semana.html")
[IO.File]::WriteAllText($arqHtml, $html, $utf8)

function ConvertTo-MapaSerializavel($Mapa) {
    $o = [ordered]@{}
    foreach ($k in $Mapa.Keys) { $o[$k] = ConvertTo-SomaSerializavel $Mapa[$k] }
    return $o
}
$sessoesLista = @($tr.Sessoes.Values | ForEach-Object {
    [ordered]@{ projeto = $_.Projeto; sessao = $_.Sessao; orquestrado = $_.Orquestrado; subagentes = $_.Subagentes; tiposAgente = @($_.TiposAgente.Keys) }
})
$json = [ordered]@{
    versao = 1
    semana = $Semana
    inicio = $ini.ToString('yyyy-MM-dd')
    fim = $fim.AddDays(-1).ToString('yyyy-MM-dd')
    geradoEm = (Get-Date).ToString('s')
    rotulo = $Rotulo
    pesosTokens = $cfg.pesosTokens
    pesosModelo = $cfg.pesosModelo
    limite = [ordered]@{ seven_day = $lim; seven_day_fable = $limF }
    total = ConvertTo-SomaSerializavel $ag.total
    porModelo = ConvertTo-MapaSerializavel $ag.porModelo
    porProjeto = ConvertTo-MapaSerializavel $ag.porProjeto
    porIssue = ConvertTo-MapaSerializavel $ag.porIssue
    porModo = ConvertTo-MapaSerializavel $ag.porModo
    porOrigem = ConvertTo-MapaSerializavel $ag.porOrigem
    porAgente = ConvertTo-MapaSerializavel $ag.porAgente
    porDia = ConvertTo-MapaSerializavel $ag.porDia
    sessoes = $sessoesLista
    avisos = @($avisos)
    jira = $null
}
$arqJson = Join-Path $pastaHist ("semana-$Semana.json")
[IO.File]::WriteAllText($arqJson, ($json | ConvertTo-Json -Depth 8), $utf8)

Write-Host "HTML: $arqHtml"
Write-Host "JSON: $arqJson"
foreach ($a in $avisos) { Write-Host "Aviso: $a" }
Write-Host ("Concluído em {0:N1} s" -f $cron.Elapsed.TotalSeconds)
if ($Abrir) { Start-Process $arqHtml }
