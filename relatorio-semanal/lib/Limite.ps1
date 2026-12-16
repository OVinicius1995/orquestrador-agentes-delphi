# Historico do % do limite do plano, gravado pelo coletor do widget (uso-claude\historico\usage-AAAA-MM-DD.jsonl).

function ConvertTo-DataLocal($Valor) {
    if ($null -eq $Valor -or [string]$Valor -eq '') { return $null }
    try { return [DateTimeOffset]::Parse([string]$Valor, [Globalization.CultureInfo]::InvariantCulture).LocalDateTime }
    catch { return $null }
}

function New-Snapshot([long]$Ms, [string]$Fonte, $Janelas) {
    $mapa = @{}
    foreach ($j in @($Janelas)) {
        if ($null -eq $j -or -not $j.id) { continue }
        $mapa[[string]$j.id] = @{ P = [double]$j.percentual; Renova = (ConvertTo-DataLocal $j.renovaEm) }
    }
    return [pscustomobject]@{
        Ms = $Ms
        Em = [DateTimeOffset]::FromUnixTimeMilliseconds($Ms).LocalDateTime
        Fonte = $Fonte
        Janelas = $mapa
    }
}

function Read-HistoricoUso {
    param($Cfg)
    $lista = New-Object 'System.Collections.Generic.List[object]'
    $avisos = New-Object 'System.Collections.Generic.List[string]'
    $pasta = [string]$Cfg.pastaHistoricoUso
    if (Test-Path -LiteralPath $pasta) {
        foreach ($arq in Get-ChildItem -LiteralPath $pasta -Filter 'usage-*.jsonl' -File) {
            foreach ($linha in [IO.File]::ReadLines($arq.FullName)) {
                if ($linha.Trim() -eq '') { continue }
                try {
                    $o = $linha | ConvertFrom-Json
                    $lista.Add((New-Snapshot ([long]$o.ms) ([string]$o.fonte) $o.janelas))
                }
                catch { $avisos.Add("Linha ilegível em $($arq.Name)") }
            }
        }
    }
    else {
        $avisos.Add("Histórico do limite ainda não existe ($pasta). O coletor do widget passa a gravá-lo nas próximas sessões.")
    }
    $atual = [string]$Cfg.arquivoUsoAtual
    if ($atual -and (Test-Path -LiteralPath $atual)) {
        try {
            $u = [IO.File]::ReadAllText($atual) | ConvertFrom-Json
            $existe = $false
            foreach ($s in $lista) { if ($s.Ms -eq [long]$u.atualizadoEmMs) { $existe = $true } }
            if (-not $existe) { $lista.Add((New-Snapshot ([long]$u.atualizadoEmMs) ([string]$u.fonte) $u.janelas)) }
        }
        catch { $avisos.Add("usage.json ilegível: $atual") }
    }
    $ordenada = @($lista | Sort-Object Ms)
    return @{ Snapshots = $ordenada; Avisos = $avisos }
}

function Get-ConsumoDiarioLimite {
    param($Snapshots, [string]$JanelaId, [DateTime]$Ini, [DateTime]$Fim)
    $serie = @($Snapshots | Where-Object { $_.Janelas.ContainsKey($JanelaId) })
    $dias = [ordered]@{}
    for ($d = $Ini.Date; $d -lt $Fim; $d = $d.AddDays(1)) {
        $dias[$d.ToString('yyyy-MM-dd')] = [ordered]@{ pct = $null; snapshots = 0; resets = 0; parcial = $false }
    }
    $primeiro = $null
    if ($serie.Count -gt 0) { $primeiro = $serie[0].Em }
    for ($i = 0; $i -lt $serie.Count; $i++) {
        $s = $serie[$i]
        $dia = $s.Em.ToString('yyyy-MM-dd')
        if (-not $dias.Contains($dia)) { continue }
        $info = $dias[$dia]
        $info.snapshots++
        if ($null -eq $info.pct) { $info.pct = 0.0 }
        if ($i -eq 0) { $info.parcial = $true; continue }
        $a = $serie[$i - 1].Janelas[$JanelaId]
        $b = $s.Janelas[$JanelaId]
        $novaJanela = $false
        if ($null -ne $a.Renova -and $null -ne $b.Renova) {
            if ([Math]::Abs(($b.Renova - $a.Renova).TotalHours) -gt 1) { $novaJanela = $true }
        }
        if ($novaJanela -or $b.P -lt $a.P) {
            $info.pct += $b.P
            $info.resets++
        }
        else {
            $info.pct += ($b.P - $a.P)
        }
    }
    $semana = $null
    $diasComDado = 0
    foreach ($v in $dias.Values) {
        if ($null -ne $v.pct) {
            $diasComDado++
            if ($null -eq $semana) { $semana = 0.0 }
            $semana += $v.pct
        }
    }
    $ultimo = $null
    $semanaSerie = @($serie | Where-Object { $_.Em -ge $Ini -and $_.Em -lt $Fim })
    if ($semanaSerie.Count -gt 0) {
        $u = $semanaSerie[$semanaSerie.Count - 1]
        $ultimo = [ordered]@{ em = $u.Em.ToString('yyyy-MM-dd HH:mm'); pct = $u.Janelas[$JanelaId].P; renovaEm = $(if ($u.Janelas[$JanelaId].Renova) { $u.Janelas[$JanelaId].Renova.ToString('yyyy-MM-dd HH:mm') } else { $null }) }
    }
    return [ordered]@{
        janela = $JanelaId
        dias = $dias
        semana = $semana
        diasComDado = $diasComDado
        snapshotsNaSemana = $semanaSerie.Count
        primeiroSnapshot = $(if ($primeiro) { $primeiro.ToString('yyyy-MM-dd HH:mm') } else { $null })
        ultimo = $ultimo
    }
}
