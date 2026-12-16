---
name: data-bridge-consulta
description: Como consultar e, quando autorizado, alterar dados (DML) do Firebird de teste via data-bridge (CLI Java de consulta ao banco de teste). Usar apenas quando a demanda exigir dados e o usuario tiver informado o banco.
---

# Consulta e escrita no banco via data-bridge

O data-bridge e uma CLI Java de consulta ao banco de teste (JDBC), instalada localmente. Quando **nao** usar: se a resposta esta no codigo, nao consulte. O banco e sempre **informado pelo usuario** (caminho no servidor); sem ele, pare e pergunte.

## Configuracao (ajuste ao seu ambiente)
- Java: `<java-home>\bin\java.exe`
- JAR: `<pasta-data-bridge>\data-bridge.jar`
- Senha: `<pasta-data-bridge>\<arquivo-de-senha>` -> use **somente** `--password-file`; nunca leia, imprima ou repita o conteudo.
- Servidor de teste Firebird: `<host-de-teste>:3050`. Usuario: `<usuario-de-teste>`.

## Leitura (padrao)
```powershell
& '<java-home>\bin\java.exe' -jar <pasta-data-bridge>\data-bridge.jar query `
  --jdbc-url 'jdbc:firebirdsql://<host-de-teste>:3050/<CAMINHO_DO_BANCO>' `
  --user <usuario-de-teste> --password-file <pasta-data-bridge>\<arquivo-de-senha> `
  --sql 'SELECT FIRST 10 ... FROM TABELA WHERE ...' --limit 50 -q
```
Exemplo de caminho: `jdbc:firebirdsql://<host-de-teste>:3050//<pasta-no-servidor>/<BANCO_DE_TESTE>` (barra dupla antes de caminho absoluto).

## Escrita (DML) - somente com autorizacao
O usuario autorizou escrita **nos bancos de teste que ele informar**. Mesmo assim, siga o protocolo:
1. **Antes**: faca um `SELECT` com o mesmo `WHERE` e reporte quantas linhas serao afetadas e o estado atual (guarde em arquivo no scratchpad como rollback manual: o `UPDATE` inverso ou o `INSERT` das linhas).
2. **Mostre ao orquestrador** o SQL exato e a contagem esperada; o orquestrador obtem a aprovacao do usuario para **esse** SQL. Aprovacao de um SQL nao vale para outro.
3. Execute com `--writable`, **um comando por chamada**, sempre com `WHERE` especifico (nunca `UPDATE`/`DELETE` sem `WHERE`; um hook bloqueia). Um `--writable` sempre gera um prompt de confirmacao ao usuario: isso e esperado.
4. **Depois**: `SELECT` de verificacao e reporte antes/depois, mais o SQL de desfazer.
5. DDL (`CREATE/ALTER/DROP/...`) e rejeitado pela ferramenta. Scripts de estrutura sao validados em Firebird descartavel local (isql), nunca aplicados por aqui.
6. Nunca escreva em banco que o usuario nao tenha informado nesta demanda.

## Regras gerais
- Sem `?encoding=WIN1252` na URL (da erro de transliteracao; banco usa charset NONE). O CLI trata via `--none-charset` (padrao WIN1252).
- Uma instrucao por chamada; `FIRST n`/`--limit`; `--timeout-sec` padrao 30.
- Metadados: `list-tables`, `extract --table`, `list-generators`.
- Dados de paciente: nao reproduza no retorno; descreva padroes e contagens.
