# Leitura das transcricoes do Claude Code (somente leitura).
# Cada mensagem do assistente vira um registro com tokens, modelo, issue, origem e sessao.

$script:OpcRtl = [System.Text.RegularExpressions.RegexOptions]::RightToLeft
$script:RxModeloId = [regex]::new('"message":\{"model":"([^"]*)","id":"([^"]*)"')
$script:RxModeloSolto = [regex]::new('"model":"([^"]*)"')
$script:RxIdSolto = [regex]::new('"id":"(msg_[^"]*)"')
$script:RxTimestamp = [regex]::new('"timestamp":"([^"]+)"', $script:OpcRtl)
$script:RxBranch = [regex]::new('"gitBranch":"([^"]*)"', $script:OpcRtl)
$script:RxRequisicao = [regex]::new('"requestId":"([^"]+)"', $script:OpcRtl)
$script:RxIn = [regex]::new('"input_tokens":(\d+)')
$script:RxOut = [regex]::new('"output_tokens":(\d+)')
$script:RxCw = [regex]::new('"cache_creation_input_tokens":(\d+)')
$script:RxCr = [regex]::new('"cache_read_input_tokens":(\d+)')
$script:RxAgente = [regex]::new('"type":"tool_use","id":"(toolu_[^"]+)","name":"Agent"')
$script:RxPromptTexto = [regex]::new('"message":\{"role":"user","content":"((?:[^"\\]|\\.)*)"')
$script:RxPromptBloco = [regex]::new('"message":\{"role":"user","content":\[\{"type":"text","text":"((?:[^"\\]|\\.)*)"')
$script:RxLembrete = [regex]::new('<system-reminder>.*?</system-reminder>', [System.Text.RegularExpressions.RegexOptions]::Singleline)

function Get-FamiliaModelo([string]$Modelo) {
    if ($Modelo -match 'opus') { return 'opus' }
    if ($Modelo -match 'fable') { return 'fable' }
    if ($Modelo -match 'sonnet') { return 'sonnet' }
    if ($Modelo -match 'haiku') { return 'haiku' }
    return 'outro'
}

function Get-NumeroUso([regex]$Rx, [string]$Texto) {
    $m = $Rx.Match($Texto)
    if ($m.Success) { return [long]$m.Groups[1].Value }
    return 0L
}

function Read-ArquivoTranscricao {
    param(
        [string]$Caminho,
        [hashtable]$Ctx,
        [DateTime]$Ini,
        [DateTime]$Fim,
        [System.Collections.Generic.HashSet[string]]$Vistos,
        [System.Collections.Generic.List[object]]$Saida,
        [regex]$RxIssue,
        [string]$PrefixoOrq
    )
    $info = @{ Orquestrado = $false; UltimaIssue = $null; Mensagens = 0; Primeira = $null; Ultima = $null }
    $issuePrompt = $null
    $marcaOrqSetting = '"type":"agent-setting"'
    $marcaOrqAgente = '"subagent_type":"' + $PrefixoOrq
    foreach ($linha in [System.IO.File]::ReadLines($Caminho)) {
        $ehAssistente = ($linha.IndexOf('"role":"assistant"') -ge 0) -and ($linha.IndexOf('"usage":{') -ge 0)
        if (-not $ehAssistente) {
            if ($linha.IndexOf('"message":{"role":"user"') -ge 0) {
                if ($linha.IndexOf('"isMeta":true') -ge 0 -or $linha.IndexOf('"tool_result"') -ge 0) { continue }
                $m = $script:RxPromptTexto.Match($linha)
                if (-not $m.Success) { $m = $script:RxPromptBloco.Match($linha) }
                if ($m.Success) {
                    $txt = $script:RxLembrete.Replace($m.Groups[1].Value.Replace('\n', "`n"), '')
                    $ms = $RxIssue.Matches($txt)
                    if ($ms.Count -gt 0) { $issuePrompt = $ms[$ms.Count - 1].Value.ToUpperInvariant() }
                }
            }
            elseif ($linha.IndexOf($marcaOrqSetting) -ge 0 -and $linha.IndexOf($PrefixoOrq) -ge 0) {
                $info.Orquestrado = $true
            }
            continue
        }

        $issue = $null
        $mb = $script:RxBranch.Match($linha)
        $branch = ''
        if ($mb.Success) {
            $branch = $mb.Groups[1].Value
            $mi = $RxIssue.Match($branch)
            if ($mi.Success) { $issue = $mi.Value.ToUpperInvariant() }
        }
        if (-not $issue) {
            if ($Ctx.Origem -eq 'subagente' -and $Ctx.IssueHerdada) { $issue = $Ctx.IssueHerdada }
            elseif ($issuePrompt) { $issue = $issuePrompt }
            else { $issue = 'sem issue' }
        }
        $info.UltimaIssue = $issue

        if ($linha.IndexOf($marcaOrqAgente) -ge 0) { $info.Orquestrado = $true }
        if ($null -ne $Ctx.MapaAgentes -and $linha.IndexOf('"name":"Agent"') -ge 0) {
            foreach ($ma in $script:RxAgente.Matches($linha)) { $Ctx.MapaAgentes[$ma.Groups[1].Value] = $issue }
        }

        $mt = $script:RxTimestamp.Match($linha)
        if (-not $mt.Success) { continue }
        $quando = [DateTimeOffset]::Parse($mt.Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture).LocalDateTime
        if ($quando -lt $Ini -or $quando -ge $Fim) { continue }

        $modelo = ''
        $idMsg = ''
        $mm = $script:RxModeloId.Match($linha)
        if ($mm.Success) { $modelo = $mm.Groups[1].Value; $idMsg = $mm.Groups[2].Value }
        else {
            $m1 = $script:RxModeloSolto.Match($linha); if ($m1.Success) { $modelo = $m1.Groups[1].Value }
            $m2 = $script:RxIdSolto.Match($linha); if ($m2.Success) { $idMsg = $m2.Groups[1].Value }
        }
        if (-not $idMsg) {
            $mr = $script:RxRequisicao.Match($linha)
            if ($mr.Success) { $idMsg = $mr.Groups[1].Value }
        }
        if ($idMsg) {
            if (-not $Vistos.Add($idMsg)) { continue }
        }
        if ($modelo -eq '<synthetic>') { continue }

        $iu = $linha.LastIndexOf('"usage":{')
        $trecho = $linha.Substring($iu, [Math]::Min(1500, $linha.Length - $iu))
        $tin = Get-NumeroUso $script:RxIn $trecho
        $tout = Get-NumeroUso $script:RxOut $trecho
        $tcw = Get-NumeroUso $script:RxCw $trecho
        $tcr = Get-NumeroUso $script:RxCr $trecho
        if (($tin + $tout + $tcw + $tcr) -eq 0) { continue }

        $info.Mensagens++
        if ($null -eq $info.Primeira -or $quando -lt $info.Primeira) { $info.Primeira = $quando }
        if ($null -eq $info.Ultima -or $quando -gt $info.Ultima) { $info.Ultima = $quando }

        $Saida.Add([pscustomobject]@{
            Quando     = $quando
            Dia        = $quando.ToString('yyyy-MM-dd')
            Projeto    = $Ctx.Projeto
            Sessao     = $Ctx.Sessao
            Origem     = $Ctx.Origem
            TipoAgente = $Ctx.TipoAgente
            Modelo     = $modelo
            Familia    = (Get-FamiliaModelo $modelo)
            Branch     = $branch
            Issue      = $issue
            In         = $tin
            Out        = $tout
            Cw         = $tcw
            Cr         = $tcr
            Pond       = 0.0
            Orquestrado = $false
        })
    }
    return $info
}

function Read-Transcricoes {
    param($Cfg, [DateTime]$Ini, [DateTime]$Fim)
    $registros = New-Object 'System.Collections.Generic.List[object]'
    $vistos = New-Object 'System.Collections.Generic.HashSet[string]'
    $sessoes = @{}
    $avisos = New-Object 'System.Collections.Generic.List[string]'
    $rxIssue = [regex]::new($Cfg.regexIssue, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    $prefixo = [string]$Cfg.prefixoAgenteOrquestrado
    $incluir = @($Cfg.projetosIncluir)

    if (-not (Test-Path -LiteralPath $Cfg.pastaProjetos)) {
        $avisos.Add("Pasta de transcrições não encontrada: $($Cfg.pastaProjetos)")
        return @{ Registros = $registros; Sessoes = $sessoes; Avisos = $avisos }
    }

    foreach ($pastaProj in Get-ChildItem -LiteralPath $Cfg.pastaProjetos -Directory) {
        if ($incluir.Count -gt 0 -and $incluir -notcontains $pastaProj.Name) { continue }
        foreach ($arq in Get-ChildItem -LiteralPath $pastaProj.FullName -Filter '*.jsonl' -File) {
            $sessaoId = [IO.Path]::GetFileNameWithoutExtension($arq.Name)
            $pastaSub = Join-Path (Join-Path $pastaProj.FullName $sessaoId) 'subagents'
            $subs = @()
            if (Test-Path -LiteralPath $pastaSub) { $subs = @(Get-ChildItem -LiteralPath $pastaSub -Filter '*.jsonl' -File) }
            $recente = $arq.LastWriteTime -ge $Ini
            foreach ($s in $subs) { if ($s.LastWriteTime -ge $Ini) { $recente = $true } }
            if (-not $recente) { continue }
            if ($arq.CreationTime -ge $Fim -and $arq.LastWriteTime -ge $Fim) { continue }

            $chave = "$($pastaProj.Name)|$sessaoId"
            $mapa = @{}
            $antes = $registros.Count
            $ctx = @{ Projeto = $pastaProj.Name; Sessao = $sessaoId; Origem = 'principal'; TipoAgente = '(principal)'; IssueHerdada = $null; MapaAgentes = $mapa }
            try {
                $info = Read-ArquivoTranscricao -Caminho $arq.FullName -Ctx $ctx -Ini $Ini -Fim $Fim -Vistos $vistos -Saida $registros -RxIssue $rxIssue -PrefixoOrq $prefixo
            }
            catch {
                $avisos.Add("Falha ao ler $($arq.FullName): $($_.Exception.Message)")
                continue
            }
            $sessao = @{ Chave = $chave; Projeto = $pastaProj.Name; Sessao = $sessaoId; Orquestrado = $info.Orquestrado; Subagentes = 0; TiposAgente = @{} }

            foreach ($s in $subs) {
                $metaArq = Join-Path $pastaSub ($s.BaseName + '.meta.json')
                $tipo = '(desconhecido)'
                $herdada = $info.UltimaIssue
                if (Test-Path -LiteralPath $metaArq) {
                    try {
                        $meta = [IO.File]::ReadAllText($metaArq) | ConvertFrom-Json
                        if ($meta.agentType) { $tipo = [string]$meta.agentType }
                        if ($meta.toolUseId -and $mapa.ContainsKey([string]$meta.toolUseId)) { $herdada = $mapa[[string]$meta.toolUseId] }
                    }
                    catch { $avisos.Add("meta.json ilegível: $metaArq") }
                }
                if ($tipo.StartsWith($prefixo)) { $sessao.Orquestrado = $true }
                $ctxSub = @{ Projeto = $pastaProj.Name; Sessao = $sessaoId; Origem = 'subagente'; TipoAgente = $tipo; IssueHerdada = $herdada; MapaAgentes = $null }
                try {
                    $infoSub = Read-ArquivoTranscricao -Caminho $s.FullName -Ctx $ctxSub -Ini $Ini -Fim $Fim -Vistos $vistos -Saida $registros -RxIssue $rxIssue -PrefixoOrq $prefixo
                    if ($infoSub.Mensagens -gt 0) {
                        $sessao.Subagentes++
                        $sessao.TiposAgente[$tipo] = 1 + [int]$sessao.TiposAgente[$tipo]
                    }
                }
                catch { $avisos.Add("Falha ao ler $($s.FullName): $($_.Exception.Message)") }
            }

            if ($registros.Count -gt $antes) {
                for ($i = $antes; $i -lt $registros.Count; $i++) { $registros[$i].Orquestrado = $sessao.Orquestrado }
                $sessoes[$chave] = $sessao
            }
        }
    }
    return @{ Registros = $registros; Sessoes = $sessoes; Avisos = $avisos }
}

function Set-Ponderacao {
    param($Registros, $Cfg)
    $pt = $Cfg.pesosTokens
    foreach ($r in $Registros) {
        $pm = 1.0
        $p = $Cfg.pesosModelo.PSObject.Properties[$r.Familia]
        if ($p) { $pm = [double]$p.Value }
        $r.Pond = ($r.In * [double]$pt.input + $r.Out * [double]$pt.output + $r.Cw * [double]$pt.cacheWrite + $r.Cr * [double]$pt.cacheRead) * $pm
    }
}

function New-Soma([string]$Chave) {
    return [ordered]@{ chave = $Chave; mensagens = 0; input = 0L; output = 0L; cacheWrite = 0L; cacheRead = 0L; total = 0L; ponderados = 0.0; pctLimiteEstimado = $null; principal = 0.0; subagente = 0.0; sessoes = @{} }
}

function Add-Soma([System.Collections.IDictionary]$Mapa, [string]$Chave, $R) {
    if (-not $Mapa.Contains($Chave)) { $Mapa[$Chave] = New-Soma $Chave }
    $s = $Mapa[$Chave]
    $s.mensagens++
    $s.input += $R.In
    $s.output += $R.Out
    $s.cacheWrite += $R.Cw
    $s.cacheRead += $R.Cr
    $s.total += ($R.In + $R.Out + $R.Cw + $R.Cr)
    $s.ponderados += $R.Pond
    if ($R.Origem -eq 'principal') { $s.principal += $R.Pond } else { $s.subagente += $R.Pond }
    $s.sessoes[$R.Projeto + '|' + $R.Sessao] = $true
}

function Get-Agregados {
    param($Registros, $Sessoes, $PctDia)
    $porModelo = [ordered]@{}; $porProjeto = [ordered]@{}; $porIssue = [ordered]@{}
    $porModo = [ordered]@{}; $porOrigem = [ordered]@{}; $porAgente = [ordered]@{}; $porDia = [ordered]@{}
    $porDiaIssue = @{}
    $totalMapa = [ordered]@{ total = (New-Soma 'total') }
    foreach ($r in ($Registros | Sort-Object Quando)) {
        Add-Soma $totalMapa 'total' $r
        Add-Soma $porModelo $r.Familia $r
        Add-Soma $porProjeto $r.Projeto $r
        Add-Soma $porIssue $r.Issue $r
        Add-Soma $porModo $(if ($r.Orquestrado) { 'orquestrado' } else { 'normal' }) $r
        Add-Soma $porOrigem $r.Origem $r
        if ($r.Origem -eq 'subagente') { Add-Soma $porAgente $r.TipoAgente $r }
        Add-Soma $porDia $r.Dia $r
        $k = $r.Dia + '|' + $r.Issue
        if (-not $porDiaIssue.ContainsKey($k)) { $porDiaIssue[$k] = 0.0 }
        $porDiaIssue[$k] += $r.Pond
    }

    $temPct = $false
    foreach ($m in @($porIssue.Values) + @($porModo.Values) + @($porOrigem.Values) + @($porModelo.Values) + @($porProjeto.Values) + @($porAgente.Values)) { $m.pctLimiteEstimado = 0.0 }
    foreach ($dia in @($porDia.Keys)) {
        if (-not $PctDia.Contains($dia)) { continue }
        $pd = $PctDia[$dia]
        if ($null -eq $pd) { continue }
        $temPct = $true
        $porDia[$dia].pctLimiteEstimado = [double]$pd
        $totDia = $porDia[$dia].ponderados
        if ($totDia -le 0) { continue }
        foreach ($r in $Registros) {
            if ($r.Dia -ne $dia) { continue }
            $parte = $pd * $r.Pond / $totDia
            $porIssue[$r.Issue].pctLimiteEstimado += $parte
            $porModo[$(if ($r.Orquestrado) { 'orquestrado' } else { 'normal' })].pctLimiteEstimado += $parte
            $porOrigem[$r.Origem].pctLimiteEstimado += $parte
            $porModelo[$r.Familia].pctLimiteEstimado += $parte
            $porProjeto[$r.Projeto].pctLimiteEstimado += $parte
            if ($r.Origem -eq 'subagente') { $porAgente[$r.TipoAgente].pctLimiteEstimado += $parte }
        }
    }
    if (-not $temPct) {
        foreach ($m in @($porIssue.Values) + @($porModo.Values) + @($porOrigem.Values) + @($porModelo.Values) + @($porProjeto.Values) + @($porAgente.Values)) { $m.pctLimiteEstimado = $null }
    }

    $sessoesModo = @{ orquestrado = 0; normal = 0 }
    foreach ($s in $Sessoes.Values) { if ($s.Orquestrado) { $sessoesModo.orquestrado++ } else { $sessoesModo.normal++ } }

    return [ordered]@{
        total = $totalMapa['total']; porModelo = $porModelo; porProjeto = $porProjeto; porIssue = $porIssue
        porModo = $porModo; porOrigem = $porOrigem; porAgente = $porAgente; porDia = $porDia
        sessoesModo = $sessoesModo; temPct = $temPct
    }
}

function ConvertTo-SomaSerializavel($S) {
    $o = [ordered]@{}
    foreach ($k in $S.Keys) {
        if ($k -eq 'sessoes') { $o['sessoes'] = $S.sessoes.Count }
        elseif ($k -eq 'ponderados' -or $k -eq 'principal' -or $k -eq 'subagente') { $o[$k] = [Math]::Round([double]$S[$k], 1) }
        elseif ($k -eq 'pctLimiteEstimado') { if ($null -ne $S[$k]) { $o[$k] = [Math]::Round([double]$S[$k], 2) } else { $o[$k] = $null } }
        else { $o[$k] = $S[$k] }
    }
    return $o
}
