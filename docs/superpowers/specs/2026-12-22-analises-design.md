# Página "Análises" — design

## Intenção

Trazer para o Organiza a ideia de um "assessor" que olha as finanças e aponta o que importa, mas **sem IA e sem rede**. Em vez de gráficos (que já existem em Relatórios), a página lista **achados escritos em português**, calculados no aparelho a partir dos dados que o usuário já lança.

Inspiração: um app de assessoria financeira com IA. Não usamos nome, marca, textos nem visual dele; a página segue o tema escuro do Organiza.

## Metas / fora de escopo / anti-metas

- Metas: página nova "Análises" no menu; achados ordenados por importância; tudo testado em regras de domínio puras.
- Fora de escopo: IA, chat, Open Finance/conexão bancária, notificações push, build/assinatura iOS (fica para um passo seguinte, com CI macOS, quando o usuário autorizar envio ao GitHub).
- Anti-metas: alarmes falsos em excesso (regras com limites mínimos), lógica financeira dentro de widgets, mudança de schema do banco.

## Restrições (AGENTS.md)

Local-first, centavos inteiros, datas sem fuso, textos pt-BR, tema escuro e telas pequenas, `flutter analyze` + `flutter test`. Sem migração: só leitura dos dados existentes.

## Abordagens consideradas

1. **Página "Análises" no menu** — escolhida pelo usuário. Achados ficam visíveis num lugar próprio; custa uma entrada a mais no menu.
2. Seção "Destaques" no topo de Relatórios — sem página nova, mas Relatórios já é a maior tela e os achados ficariam atrás dos gráficos.
3. App separado — descartado: exigiria lançar tudo de novo.

## Achados (regras em `lib/domain/insight_rules.dart`)

Cada achado: tipo, gravidade (`atenção` / `aviso` / `dica`), título, detalhe e valor em centavos. Mês de referência = mês de `today`.

| Achado | Regra | Gravidade |
|---|---|---|
| Avisos já existentes | reusa `AlertRules.build` (atraso, fatura, assinatura, orçamento estourado) | atenção (atraso, orçamento) / aviso |
| Categoria acima do normal | despesas confirmadas do mês na categoria > média mensal dos meses anteriores com dados (até 6, mínimo 2) em ≥ 30% **e** diferença ≥ R$ 50 | aviso |
| Gasto fora do padrão | despesa confirmada do mês ≥ R$ 100 e ≥ 3× a mediana das despesas da mesma categoria nos 6 meses anteriores (mínimo 3 lançamentos de histórico); ignora parcelas e recorrentes | aviso |
| Possível cobrança duplicada | duas ou mais despesas avulsas ≥ R$ 50 no mês com mesma descrição (sem diferenciar maiúsculas/espaços), mesmo valor e mesma data | aviso |
| Custo anual das assinaturas | soma das assinaturas ativas × 12, com quantidade | dica (só se houver ≥ 1) |
| Parcelamentos terminando | compras de cartão cuja última parcela cai no mês; mostra quanto libera por mês (valor ÷ parcelas, somado) | dica |
| Meta com prazo | meta não cumprida com prazo: "guarde R$ X/mês até {mês}" via `GoalRules.monthlyContribution`; prazo vencido vira atenção | dica / atenção |
| Resumo do mês | gasto do mês até hoje vs mês anterior até o mesmo dia (só se houver gasto no mês anterior até esse dia) | dica |

Ordem: atenção → aviso → dica; dentro do grupo, maior valor primeiro.

Observação: metas não guardam histórico de aportes, então não há "no ritmo atual"; mostramos quanto guardar por mês.

## Tela (`lib/presentation/insights_page.dart`)

- Entrada "Análises" no menu, depois de "Relatórios" (ícone existente do conjunto `OrganizaIconName`; escolha do builder).
- Cabeçalho com o mês e contagem ("5 achados este mês").
- Lista de cartões com ícone/cor pela gravidade, título, detalhe e valor (respeita "ocultar valores").
- Estado vazio: "Tudo em ordem por aqui" + dica para lançar movimentações.
- Layout em coluna única no celular; em telas largas, duas colunas.

## Testes

- `test/unit/domain/insight_rules_test.dart`: cada regra, limites (abaixo/acima do mínimo), ordenação, mês sem dados, datas na virada de mês.
- `test/widget/insights_page_test.dart`: renderiza achados, estado vazio, valores ocultos, layout estreito.

## Deixado ao builder

Ícones e cores exatos, textos finais dos cartões (pt-BR, curtos), posição exata no menu móvel.
