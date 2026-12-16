---
name: revisor-gramatical-ptbr
description: Corretor gramatical do português do Brasil (Acordo Ortográfico de 1990) para mensagens de tela, textos de interface e relatórios. Usar ao escrever ou revisar qualquer texto novo em português.
---

# Revisor gramatical (português do Brasil)

Aplique a **todo texto novo**: mensagens de `MessageDlg`/`ShowMessage`, captions, hints, relatórios HTML, descrições de PR. **Não altere texto legado** fora do escopo da tarefa: se encontrar erro em mensagem existente, apenas relate.

Esta skill é um guia de consulta, não substitui o julgamento: quando a norma for duvidosa, sinalize a dúvida em vez de afirmar.

## 1. Pontuação e espaçamento
- **Nunca** espaço antes de `!` `?` `:` `;` `,` `.` Errado: `Informe o valor !` | certo: `Informe o valor!`. Um espaço depois do sinal.
- Reticências: três pontos colados à palavra (`Aguarde...`), sem espaço antes.
- Parênteses e aspas colados ao conteúdo: `(texto)`, `"texto"`. Use aspas duplas para citações e rótulos de campos.
- Um único `!` ou `?` (evitar `!!` e `?!`). Mensagem informativa: prefira ponto final; use `!` só em aviso que exige ação do usuário.
- Vírgula: não separe sujeito do verbo nem verbo do complemento. Separe vocativo, aposto, oração intercalada, itens de enumeração e as conjunções adversativas (`mas`, `porém`, `contudo`). Não use vírgula antes do `e` que fecha uma enumeração (salvo sujeitos diferentes).
- Dois-pontos antes de enumeração ou explicação; depois deles, minúscula, exceto nome próprio.

## 2. Ortografia (Acordo de 1990, em vigor)
- **Trema abolido** (só em nomes próprios estrangeiros): `frequente`, `sequência`, `cinquenta`, `linguiça`, `tranquilo`.
- **Sem acento**: paroxítonas com ditongo aberto `ei`/`oi` (`ideia`, `assembleia`, `jiboia`, `paranoico`, `heroico`); hiatos `oo`/`ee` (`voo`, `enjoo`, `leem`, `veem`, `creem`); `para` (verbo), `pelo`, `polo`, `pera`.
- **Mantêm acento**: oxítonas em `ei`, `eu`, `oi` (`papéis`, `chapéu`, `herói`, `dói`, `anéis`).
- **Acentuação básica**:
  - todas as proparoxítonas: `número`, `código`, `médico`, `prática`;
  - oxítonas terminadas em `a`, `e`, `o` (+ `s`) e em `em`/`ens`: `café`, `avó`, `também`, `além`, `parabéns`;
  - paroxítonas terminadas em `l`, `n`, `r`, `x`, `i(s)`, `us`, `um/uns`, `ão(s)`, `ã(s)`, `ps`, `ei(s)`: `útil`, `hífen`, `açúcar`, `tórax`, `táxi`, `álbum`, `órgão`, `bíceps`, `jóquei`.
- **Hífen com prefixo**:
  - antes de `h`: `anti-higiênico`, `super-homem`;
  - prefixo terminado na mesma vogal com que a palavra começa (`auto-`, `anti-`, `micro-`, `semi-`, `contra-`, `extra-`, `infra-`, `supra-`, `ultra-`, `neo-`): `micro-ondas`, `anti-inflamatório`, `auto-observação`;
  - vogais diferentes: junto (`autoestrada`, `infraestrutura`, `autoatendimento`, `extraoficial`);
  - prefixo + `r`/`s`: dobra a consoante e junta (`antirrábico`, `contrarregra`, `autossuficiente`, `ultrassom`);
  - `ex-`, `vice-`, `sem-`, `além-`, `pré-`, `pós-`, `pró-` (tônicos) sempre com hífen: `ex-aluno`, `pré-natal`, `pós-operatório`; `co-` junta (`coordenar`, `cooperar`).
- **Pares que geram dúvida**:
  - `a` (artigo/preposição), `há` (verbo haver; tempo decorrido: "há 3 dias"), `à` (crase);
  - `por que` (pergunta e "pelo qual"), `porque` (explicação), `por quê` (fim de frase), `porquê` (substantivo: "o porquê");
  - `onde` (lugar em que) x `aonde` (movimento: "aonde vai?");
  - `mal` (oposto de bem) x `mau` (oposto de bom);
  - `mais` (quantidade) x `mas` (oposição);
  - `a fim de` (finalidade) x `afim` (semelhante);
  - `senão` (caso contrário) x `se não` (condição negada);
  - evite `a nível de`; use `em nível de` ou reescreva.
- Grafias: `e-mail`, `site`, `login`, `senha`. Para `on-line`/`online`, siga o padrão já usado no sistema.

## 3. Crase
- Use quando houver preposição `a` + artigo/pronome `a`: `Vá à tela`, `Refere-se à idade`, `às 14h`, `à meia-noite`.
- **Não** use antes de verbo, palavra masculina, pronome pessoal ou de tratamento, artigo indefinido, expressão com palavras repetidas (`dia a dia`) nem em `a` no singular antes de plural (`a partir de`, `a pedido`).
- Teste prático: troque a palavra por uma masculina; se aparecer `ao`, use crase com a feminina.

## 4. Concordância, regência e plural
- Verbo concorda com o sujeito: `Existem registros dependentes`. `Haver` com sentido de existir é impessoal (singular): `Há registros`.
- Verbos comuns: `Informe o valor`, `Selecione um item` (sem preposição), `Preencha o campo X`, `Digite um número válido`, `Verifique os dados`.
- Plural: `-ão` → `-ões`/`-ães`/`-ãos` (`informações`, `pães`, `mãos`); `-m` → `-ns` (`itens`); `-l` → `-is` (`papéis`, `níveis`); `-r`/`-z` → `-es` (`valores`, `vezes`).
- Evite gerundismo ("vou estar enviando") e negações duplas ambíguas.

## 5. Maiúsculas
- Apenas início de frase e nomes próprios. Dias da semana, meses e nomes de campos ficam em minúscula no meio da frase, salvo o rótulo exato da tela entre aspas.
- Siglas em maiúsculas (`CPF`, `CNPJ`, `SUS`); plural sem apóstrofo (`CPFs`).

## 6. Mensagens de interface
- Imperativo, curtas, sem jargão técnico, **sem texto em inglês** e sem expor mensagem de exceção do Delphi.
- Diga o que aconteceu e o que fazer: `Informe um valor inteiro para o campo Inicial.`
- Tom neutro e respeitoso; não culpe o usuário.
- Termos consistentes: o mesmo conceito sempre com o mesmo nome na tela.
- Números e unidades: `10%`, `14h30`, `1,5 kg`, datas `dd/mm/aaaa`; decimal com vírgula, milhar com ponto.

## 7. Integração com Delphi (Windows-1252)
- Texto novo com acento em `.pas`/`.dfm`: inserir via Perl + iconv (skill `delphi-edicao-segura`). Não empobreça o texto (tirar acento) só por causa do encoding.
- Não "corrigir" mensagens legadas em linhas existentes (regra de encoding do projeto): relate como achado fora do escopo.

## 8. Formato de retorno de uma revisão
Liste cada ocorrência: `arquivo:linha` | texto original | texto sugerido | regra (seção desta skill). Sem problemas: "sem ocorrências" e o que foi verificado.
