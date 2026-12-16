# Montagem do HTML do relatorio semanal (CSS inline, barras em CSS puro).

$script:PtBr = [Globalization.CultureInfo]::GetCultureInfo('pt-BR')

function Enc([object]$Texto) { return [System.Net.WebUtility]::HtmlEncode([string]$Texto) }
function FmtN($N) { if ($null -eq $N) { return 'n/d' }; return ([double]$N).ToString('N0', $script:PtBr) }
function FmtP($N, [int]$Casas = 1) { if ($null -eq $N) { return 'n/d' }; return ([double]$N).ToString('N' + $Casas, $script:PtBr) + '%' }
function FmtTok($N) {
    if ($null -eq $N) { return 'n/d' }
    $v = [double]$N
    if ($v -ge 1000000) { return ($v / 1000000).ToString('N1', $script:PtBr) + ' M' }
    if ($v -ge 1000) { return ($v / 1000).ToString('N1', $script:PtBr) + ' mil' }
    return $v.ToString('N0', $script:PtBr)
}

function Barra([double]$Valor, [double]$Max, [string]$Classe = '') {
    $w = 0
    if ($Max -gt 0) { $w = [Math]::Max(0, [Math]::Min(100, 100 * $Valor / $Max)) }
    return '<div class="barra"><span class="' + $Classe + '" style="width:' + $w.ToString('0.0', [Globalization.CultureInfo]::InvariantCulture) + '%"></span></div>'
}

function Tabela-Somas {
    param($Mapa, [string]$Titulo1, [double]$TotalPond, [switch]$ComOrigem, [string]$Ordenar = 'ponderados')
    $itens = @($Mapa.Values | Sort-Object { - [double]$_[$Ordenar] })
    $max = 0.0
    foreach ($i in $itens) { if ($i.ponderados -gt $max) { $max = $i.ponderados } }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append('<div class="rolagem"><table><thead><tr><th>' + (Enc $Titulo1) + '</th><th class="n">Msgs</th><th class="n">Input</th><th class="n">Output</th><th class="n">Cache write</th><th class="n">Cache read</th><th class="n">Total</th><th class="n">Ponderados</th><th class="n">% pond.</th><th class="n">% limite (est.)</th>')
    if ($ComOrigem) { [void]$sb.Append('<th class="n">Principal</th><th class="n">Subagente</th><th class="n">Sessões</th>') }
    [void]$sb.Append('<th class="grafico"></th></tr></thead><tbody>')
    foreach ($i in $itens) {
        $pp = $null
        if ($TotalPond -gt 0) { $pp = 100 * $i.ponderados / $TotalPond }
        [void]$sb.Append('<tr><td>' + (Enc $i.chave) + '</td><td class="n">' + (FmtN $i.mensagens) + '</td><td class="n">' + (FmtTok $i.input) + '</td><td class="n">' + (FmtTok $i.output) + '</td><td class="n">' + (FmtTok $i.cacheWrite) + '</td><td class="n">' + (FmtTok $i.cacheRead) + '</td><td class="n">' + (FmtTok $i.total) + '</td><td class="n">' + (FmtTok $i.ponderados) + '</td><td class="n">' + (FmtP $pp) + '</td><td class="n">' + (FmtP $i.pctLimiteEstimado 2) + '</td>')
        if ($ComOrigem) {
            $ps = $null
            if ($i.ponderados -gt 0) { $ps = 100 * $i.subagente / $i.ponderados }
            [void]$sb.Append('<td class="n">' + (FmtTok $i.principal) + '</td><td class="n">' + (FmtTok $i.subagente) + ' <small>(' + (FmtP $ps 0) + ')</small></td><td class="n">' + (FmtN $i.sessoes.Count) + '</td>')
        }
        [void]$sb.Append('<td class="grafico">' + (Barra $i.ponderados $max) + '</td></tr>')
    }
    [void]$sb.Append('</tbody></table></div>')
    return $sb.ToString()
}

function New-RelatorioHtml {
    param($D)
    $ag = $D.Agregados
    $tot = $ag.total
    $totPond = [double]$tot.ponderados
    $lim = $D.Limite
    $limF = $D.LimiteFable
    $sb = New-Object System.Text.StringBuilder
    $titulo = 'Relatório semanal de IA ' + $D.Semana
    [void]$sb.Append(@"
<!doctype html>
<html lang="pt-BR">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(Enc $titulo)</title>
<style>
:root { --fundo:#f6f7f9; --cartao:#ffffff; --texto:#1d2330; --suave:#5b6475; --borda:#dde1e8; --destaque:#2f6fdb; --destaque2:#8a5cd6; --aviso-fundo:#fff6e0; --aviso-borda:#e9b949; --pendente:#eef0f4; }
@media (prefers-color-scheme: dark) { :root { --fundo:#14171d; --cartao:#1d212a; --texto:#e6e9ef; --suave:#9aa3b2; --borda:#2e3440; --destaque:#5b93f0; --destaque2:#a985e8; --aviso-fundo:#3a3020; --aviso-borda:#a07a22; --pendente:#252a34; } }
* { box-sizing:border-box; }
body { margin:0; background:var(--fundo); color:var(--texto); font:14px/1.45 "Segoe UI", system-ui, sans-serif; }
main { max-width:1200px; margin:0 auto; padding:24px 16px 48px; }
h1 { font-size:24px; margin:0 0 4px; }
h2 { font-size:18px; margin:32px 0 10px; border-bottom:1px solid var(--borda); padding-bottom:6px; }
.sub { color:var(--suave); margin:0 0 16px; }
.avisos { background:var(--aviso-fundo); border:1px solid var(--aviso-borda); border-radius:8px; padding:10px 14px; margin:12px 0; }
.avisos ul { margin:4px 0 0 18px; padding:0; }
.cards { display:grid; grid-template-columns:repeat(auto-fill, minmax(170px, 1fr)); gap:12px; }
.card { background:var(--cartao); border:1px solid var(--borda); border-radius:10px; padding:12px 14px; }
.card .v { font-size:22px; font-weight:600; }
.card .r { color:var(--suave); font-size:12px; }
.rolagem { overflow-x:auto; background:var(--cartao); border:1px solid var(--borda); border-radius:10px; }
table { border-collapse:collapse; width:100%; font-size:13px; }
th, td { padding:6px 10px; border-bottom:1px solid var(--borda); text-align:left; white-space:nowrap; }
th { color:var(--suave); font-weight:600; background:var(--cartao); }
td.n, th.n { text-align:right; font-variant-numeric:tabular-nums; }
td.grafico, th.grafico { width:160px; }
.barra { height:10px; background:var(--pendente); border-radius:5px; overflow:hidden; min-width:120px; }
.barra span { display:block; height:100%; background:var(--destaque); }
.barra span.b2 { background:var(--destaque2); }
.pendente { background:var(--pendente); border:1px dashed var(--borda); border-radius:10px; padding:14px; color:var(--suave); }
.nota { color:var(--suave); font-size:12px; }
code { font-size:12px; }
</style>
</head>
<body>
<main>
<h1>$(Enc $titulo)</h1>
<p class="sub">Período: $(Enc $D.InicioTxt) a $(Enc $D.FimTxt) (segunda a domingo, horário local) &middot; gerado em $(Enc $D.GeradoEm)$(if ($D.Rotulo) { ' &middot; rótulo: <strong>' + (Enc $D.Rotulo) + '</strong>' })</p>
"@)

    if ($D.Avisos.Count -gt 0) {
        [void]$sb.Append('<div class="avisos"><strong>Avisos</strong><ul>')
        foreach ($a in $D.Avisos) { [void]$sb.Append('<li>' + (Enc $a) + '</li>') }
        [void]$sb.Append('</ul></div>')
    }

    $pctSub = $null
    if ($totPond -gt 0) { $pctSub = 100 * $tot.subagente / $totPond }
    $pctOrq = $null
    if ($totPond -gt 0 -and $ag.porModo.Contains('orquestrado')) { $pctOrq = 100 * $ag.porModo['orquestrado'].ponderados / $totPond }
    elseif ($totPond -gt 0) { $pctOrq = 0 }
    $nIssues = @($ag.porIssue.Keys | Where-Object { $_ -ne 'sem issue' }).Count

    [void]$sb.Append('<h2>Resumo</h2><div class="cards">')
    $cards = @(
        @('% do limite semanal gasto', (FmtP $lim.semana), $(if ($null -eq $lim.semana) { 'sem histórico na semana' } else { "$($lim.diasComDado) dia(s) com medição" })),
        @('% do limite semanal Fable', (FmtP $limF.semana), $(if ($null -eq $limF.semana) { 'sem histórico na semana' } else { "$($limF.diasComDado) dia(s) com medição" })),
        @('Último % semanal', $(if ($lim.ultimo) { FmtP $lim.ultimo.pct 0 } else { 'n/d' }), $(if ($lim.ultimo) { 'renova ' + $lim.ultimo.renovaEm } else { '' })),
        @('Tokens (total)', (FmtTok $tot.total), "$(FmtN $tot.mensagens) mensagens"),
        @('Tokens ponderados', (FmtTok $tot.ponderados), 'base do rateio (estimativa)'),
        @('Issues com consumo', (FmtN $nIssues), "$(FmtN ($ag.sessoesModo.orquestrado + $ag.sessoesModo.normal)) sessões"),
        @('Consumo orquestrado', (FmtP $pctOrq 0), "$($ag.sessoesModo.orquestrado) sessão(ões) orquestrada(s)"),
        @('Consumo em subagentes', (FmtP $pctSub 0), 'dos tokens ponderados')
    )
    foreach ($c in $cards) { [void]$sb.Append('<div class="card"><div class="r">' + (Enc $c[0]) + '</div><div class="v">' + (Enc $c[1]) + '</div><div class="r">' + (Enc $c[2]) + '</div></div>') }
    [void]$sb.Append('</div>')

    [void]$sb.Append('<h2>% do limite do plano por dia</h2>')
    [void]$sb.Append('<div class="rolagem"><table><thead><tr><th>Dia</th><th class="n">% semanal gasto</th><th class="n">% Fable gasto</th><th class="n">Snapshots</th><th class="n">Tokens ponderados</th><th>Situação</th><th class="grafico">% semanal</th></tr></thead><tbody>')
    $maxDia = 1.0
    foreach ($v in $lim.dias.Values) { if ($null -ne $v.pct -and $v.pct -gt $maxDia) { $maxDia = $v.pct } }
    $nomes = @('dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb')
    foreach ($dia in $lim.dias.Keys) {
        $v = $lim.dias[$dia]
        $vf = $limF.dias[$dia]
        $pondDia = $null
        if ($ag.porDia.Contains($dia)) { $pondDia = $ag.porDia[$dia].ponderados }
        $sit = 'medido'
        $antesHist = (-not $lim.primeiroSnapshot) -or ($dia -lt $lim.primeiroSnapshot.Substring(0, 10))
        if ($null -eq $v.pct) {
            if ($null -eq $pondDia) { $sit = 'sem uso' }
            elseif ($antesHist) { $sit = 'antes do início do histórico do limite' }
            else { $sit = 'sem snapshot (consumo vai para o próximo dia medido)' }
        }
        elseif ($v.parcial) { $sit = 'parcial (início do histórico)' }
        if ($v.resets -gt 0) { $sit += ' / reset semanal no dia' }
        $dt = [DateTime]::ParseExact($dia, 'yyyy-MM-dd', $null)
        $rot = $dt.ToString('dd/MM') + ' ' + $nomes[[int]$dt.DayOfWeek]
        $pctVal = 0.0
        if ($null -ne $v.pct) { $pctVal = [double]$v.pct }
        [void]$sb.Append('<tr><td>' + (Enc $rot) + '</td><td class="n">' + (FmtP $v.pct 0) + '</td><td class="n">' + (FmtP $vf.pct 0) + '</td><td class="n">' + $v.snapshots + '</td><td class="n">' + (FmtTok $pondDia) + '</td><td>' + (Enc $sit) + '</td><td class="grafico">' + (Barra $pctVal $maxDia) + '</td></tr>')
    }
    [void]$sb.Append('<tr><td><strong>Semana</strong></td><td class="n"><strong>' + (FmtP $lim.semana 0) + '</strong></td><td class="n"><strong>' + (FmtP $limF.semana 0) + '</strong></td><td class="n">' + $lim.snapshotsNaSemana + '</td><td class="n">' + (FmtTok $totPond) + '</td><td></td><td></td></tr>')
    [void]$sb.Append('</tbody></table></div>')
    [void]$sb.Append('<p class="nota">% gasto no dia = soma das diferenças entre snapshots consecutivos do widget (o par conta no dia do snapshot mais recente). Quando o % cai ou a data de renovação muda (reset semanal, sexta por volta das 05:59), conta-se o % após o reset. O consumo entre o último snapshot antes do reset e o reset se perde. O primeiro snapshot do histórico: ' + (Enc $(if ($lim.primeiroSnapshot) { $lim.primeiroSnapshot } else { 'nenhum' })) + '.</p>')

    [void]$sb.Append('<h2>Consumo por modelo</h2>')
    [void]$sb.Append((Tabela-Somas -Mapa $ag.porModelo -Titulo1 'Família' -TotalPond $totPond -ComOrigem))
    [void]$sb.Append('<h2>Consumo por projeto</h2>')
    [void]$sb.Append((Tabela-Somas -Mapa $ag.porProjeto -Titulo1 'Projeto' -TotalPond $totPond -ComOrigem))
    [void]$sb.Append('<h2>Consumo por issue</h2>')
    [void]$sb.Append((Tabela-Somas -Mapa $ag.porIssue -Titulo1 'Issue' -TotalPond $totPond -ComOrigem))
    [void]$sb.Append('<p class="nota">Atribuição: issue da branch (gitBranch) da mensagem; senão, última issue citada em prompt digitado na sessão; subagente sem branch herda a issue vigente quando foi criado. Título e status do Jira: pendente (Etapa 2).</p>')

    [void]$sb.Append('<h2>Orquestrado x normal</h2>')
    [void]$sb.Append((Tabela-Somas -Mapa $ag.porModo -Titulo1 'Modo' -TotalPond $totPond -ComOrigem))
    [void]$sb.Append('<p class="nota">Sessão orquestrada: aberta com o agente <code>orquestrador-delphi:orquestrador</code> ou que acionou algum subagente <code>orquestrador-delphi:*</code>. Todo o consumo da sessão (principal e subagentes) herda a classificação. Sessões: ' + $ag.sessoesModo.orquestrado + ' orquestrada(s), ' + $ag.sessoesModo.normal + ' normal(is).</p>')

    [void]$sb.Append('<h2>Sessão principal x subagentes</h2>')
    [void]$sb.Append((Tabela-Somas -Mapa $ag.porOrigem -Titulo1 'Origem' -TotalPond $totPond))
    if ($ag.porAgente.Count -gt 0) {
        [void]$sb.Append('<h3>Subagentes por tipo</h3>')
        [void]$sb.Append((Tabela-Somas -Mapa $ag.porAgente -Titulo1 'Tipo de agente' -TotalPond $totPond -ComOrigem))
    }

    [void]$sb.Append('<h2>Tempo por issue (Jira)</h2><div class="pendente">Pendente - Etapa 2: tempo de desenvolvimento (Doing até Code Review) e ciclo total (Doing até Done Test), em dias corridos.</div>')
    [void]$sb.Append('<h2>Review Failed (Jira)</h2><div class="pendente">Pendente - Etapa 2: RF atribuídos x RF legado/não atribuível (comentário do usuário após a transição), incluindo RF vindo de Integration Testing.</div>')

    $pt = $D.PesosTokens
    $pm = $D.PesosModelo
    $txtPm = (@($pm.PSObject.Properties) | ForEach-Object { $_.Name + ' ' + ([double]$_.Value).ToString('0.##', [Globalization.CultureInfo]::InvariantCulture) }) -join ', '
    [void]$sb.Append('<h2>Metodologia</h2><ul class="nota">')
    [void]$sb.Append('<li>Tokens: mensagens do assistente nas transcrições de todas as pastas de <code>' + (Enc $D.PastaProjetos) + '</code> (sessões principais e subagentes), sem repetir o mesmo <code>message.id</code>.</li>')
    [void]$sb.Append('<li><strong>Tokens ponderados (estimativa)</strong> = (input x ' + $pt.input + ' + output x ' + $pt.output + ' + cache write x ' + $pt.cacheWrite + ' + cache read x ' + $pt.cacheRead + ') x peso do modelo (' + (Enc $txtPm) + '). Os pesos aproximam o custo relativo de cada tipo de token e de cada família; ajustáveis em <code>config.json</code>.</li>')
    [void]$sb.Append('<li><strong>% do limite estimado</strong> de uma issue (ou modelo, projeto, modo) = soma, nos dias medidos, de (% gasto no dia x participação nos tokens ponderados do dia). É uma estimativa: o plano não informa o consumo por mensagem.</li>')
    [void]$sb.Append('<li>Consumo fora do Claude Code (claude.ai, app de chat) também entra no % do limite, mas não nas transcrições.</li>')
    [void]$sb.Append('</ul></main></body></html>')
    return $sb.ToString()
}
