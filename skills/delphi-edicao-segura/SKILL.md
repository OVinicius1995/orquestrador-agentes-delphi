---
name: delphi-edicao-segura
description: Como editar arquivos Delphi (.pas/.dfm/.dpr) preservando Windows-1252 e CRLF, usando Perl + iconv. Obrigatoria para qualquer alteracao nesses arquivos.
---

# Edicao segura de arquivos Delphi

Edit/Write corrompem Windows-1252: **nao use** em `.pas/.dfm/.dpr/.dpk/.inc` (um hook bloqueia). Antes, leia `claude-code/rules/Regras-Encoding-Delphi-XE2.md`.

## 1. Substituicao simples (sem acento) - Perl direto
```bash
perl -i -pe "s/cgc := 0;/cgc := '';/g" arquivo.pas
git diff arquivo.pas
```
Use aspas duplas no shell quando o padrao tiver apostrofo. Escape metacaracteres de regex.

## 2. Inserir linhas novas COM acento - Perl + iconv
```bash
cat > temp_code.txt << 'EOF'
[CODIGO NOVO EM UTF-8]
EOF
iconv -f UTF-8 -t ISO-8859-1 temp_code.txt > temp_code_1252.txt
perl -i -pe 'BEGIN{undef $/;} s/TEXTO_ANTIGO/`cat temp_code_1252.txt`/se' arquivo.pas
rm temp_code.txt temp_code_1252.txt
git diff arquivo.pas
```
Crie os temporarios no scratchpad da sessao, nao na pasta do projeto, e apague-os.

## 2.1 ATENCAO: o shell esconde o CR (aprendido em uma issue real)
`sed`, `grep`, `cat -A` e `wc` do Git Bash podem **nao mostrar o `\r`** de arquivos CRLF. Nao conclua "o arquivo e LF" por eles. Antes de inserir qualquer linha:
```bash
git ls-files --eol caminho/arquivo.pas
perl -e 'binmode STDIN,":raw"; my($c,$l)=(0,0); while(<STDIN>){ if(/\r\n$/){$c++}elsif(/\n$/){$l++} } print "crlf=$c lf=$l\n"' < arquivo.pas
```
- Esperado em arquivo Delphi do projeto: `i/crlf w/crlf`. Depois da edicao nao pode aparecer `w/mixed`.
- No script Perl use `binmode STDIN/STDOUT ':raw'`, case as linhas com `\r\n` explicito (nao use `$` como ancora: com `\r` antes do `\n` ela nao casa) e emita as linhas novas com `\r\n`.
- Valide sempre com `git ls-files --eol` e `git diff --numstat` (so as linhas esperadas).

## 3. Regras
- Nunca altere linhas existentes com acento que nao fazem parte da tarefa; nunca "conserte" encoding legado.
- Preserve fins de linha **CRLF** do arquivo. Confira com `git diff` (sem `^M` solto, sem fim de linha misturado) e com `git diff --stat` (somente as linhas esperadas mudaram).
- Para trechos multilinha complexos, escreva um script `.pl` no scratchpad e rode-o; valide com `git diff` em seguida.
- Sem comentarios nas linhas novas.
- **Sempre** finalize com `git diff <arquivo>` e confira: nada de `Ã`, `Â`, `â€`, `?` no lugar de acento.
