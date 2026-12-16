$raw = [Console]::In.ReadToEnd()
try { $j = $raw | ConvertFrom-Json } catch { exit 0 }

$tool = $j.tool_name
$in = $j.tool_input

if ($tool -eq 'Bash' -or $tool -eq 'PowerShell') {
    $cmd = [string]$in.command
    if ($cmd -match '(?i)\bgit\s+(-\S+\s+)*(commit|push)\b') {
        [Console]::Error.WriteLine('BLOQUEADO (orquestrador-delphi): commit e push sao feitos somente pelo usuario. Deixe as alteracoes no working directory.')
        exit 2
    }
    if ($cmd -match '(?i)data-bridge' -and $cmd -match '(?i)--writable') {
        if ($cmd -match '(?i)\b(update|delete)\b' -and $cmd -notmatch '(?i)\bwhere\b') {
            [Console]::Error.WriteLine('BLOQUEADO (orquestrador-delphi): UPDATE/DELETE sem WHERE no data-bridge.')
            exit 2
        }
        $out = @{ hookSpecificOutput = @{ hookEventName = 'PreToolUse'; permissionDecision = 'ask'; permissionDecisionReason = 'orquestrador-delphi: ESCRITA no banco via data-bridge (--writable). Confira o SQL, o banco e a contagem de linhas.' } }
        [Console]::Out.WriteLine(($out | ConvertTo-Json -Compress -Depth 4))
        exit 0
    }
    exit 0
}

if ($tool -eq 'Edit' -or $tool -eq 'Write' -or $tool -eq 'NotebookEdit') {
    $p = [string]$in.file_path
    if ($p -match '(?i)\.(pas|dfm|dpr|dpk|inc|fmx)$') {
        [Console]::Error.WriteLine('BLOQUEADO (orquestrador-delphi): Edit/Write corrompem o encoding Windows-1252 de arquivos Delphi. Use a skill delphi-edicao-segura (Perl + iconv).')
        exit 2
    }
}
exit 0
