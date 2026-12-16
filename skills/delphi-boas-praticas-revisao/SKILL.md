---
name: delphi-boas-praticas-revisao
description: Checklist de boas praticas Delphi/Firebird para escrever e revisar codigo, focada no que revisores automaticos (CodeRabbit) costumam apontar. Usada por devs e pelo revisor.
---

# Checklist de boas praticas (Delphi XE2 + Firebird)

As convencoes oficiais estao em `claude-code/rules/*.md`; esta lista complementa com o que costuma gerar apontamento em PR. Aplique **somente ao codigo novo/alterado**; nao reformate legado.

## Memoria e recursos
- Todo objeto criado com `Create` tem dono claro e `Free` em `try/finally` (ou componente com Owner).
- Nao libere no `except`; nao use objeto apos `Free`; `FreeAndNil` em campos de classe.
- Dataset/Query aberto e fechado (`Close`) em todos os caminhos, inclusive com excecao.
- Cursor (`Screen.Cursor`) restaurado em `finally`.

## Robustez
- Verificar `nil` / `Assigned` antes de usar; `Active` e `IsEmpty` antes de ler campos.
- `FieldByName` so apos confirmar o dataset aberto; tratar `Null` (`IsNull`, `AsString` vs `AsInteger`).
- Conversoes (`StrToInt`, `StrToFloat`, `StrToDate`) com `TryStr...` ou validacao previa.
- Sem `except` vazio nem engolir excecao sem registrar/relancar; capturar tipos especificos.
- Evitar divisao por zero, indice fora de faixa, loop com condicao que nao progride.

## SQL
- Sempre parametros (`ParamByName`), nunca concatenar valor de usuario.
- Sem `SELECT *` em codigo novo; colunas explicitas; `FIRST n` quando aplicavel.
- Firebird 3: nao ha comparacao por tupla `(a, b) IN (...)`; use join/subconsulta.
- Transacao: commit/rollback explicito, escopo curto. Atencao a Firebird `NONE` charset (acentos).
- Script de banco segue `Boas Práticas de Banco de Dados.md` (ordem das bases, `--SCRIPT NNN--`, LGPD em `TB_COLUNAS_LGPD`).

## Estilo e manutencao
- Seguir nomenclatura/prefixos do projeto; nomes que dizem a intencao; sem numero/string magica repetida (constante).
- Metodo curto, uma responsabilidade; sem duplicar bloco existente (reutilize o metodo).
- Sem variavel/uses/metodo nao utilizado; sem codigo morto comentado; **sem comentarios** nas linhas novas de .pas.
- Declaracao de handler consistente entre .pas e .dfm; nada orfao.
- Compare strings com `SameText`/`CompareText` quando for case-insensitive; evite `Copy/Pos` fragil.

## Heranca e impacto
- Alterar form/unit base afeta descendentes: liste-os e confirme cada comportamento.
- Preservar contrato publico (assinaturas, eventos, propriedades) a menos que a demanda peca o contrario.

## Escopo e encoding
- Cada linha alterada tem motivo na demanda; nada de reformatacao ou renomeacao "de passagem".
- Windows-1252 e CRLF preservados; sem mojibake no diff.
