# Redesenho "momentos de destaque" — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Animações configuráveis, cartões de vidro com água, botão de pagamento líquido, card benchmark de gastos e toques de vidro.

**Architecture:** Preferência `animations` no `OrganizaStore`, aplicada no `MaterialApp.builder` como `MediaQuery.disableAnimations`. Efeitos visuais em `lib/presentation/liquid_glass.dart` (pintores e widgets reutilizáveis). Cálculos do benchmark em `lib/domain/spending_benchmark.dart` (puro, testável).

**Tech Stack:** Flutter (CustomPainter, AnimationController), sem pacotes novos.

**Spec:** `docs/superpowers/specs/2026-12-04-highlight-moments-redesign-design.md`

## Global Constraints

- Toda animação nova checa `MediaQuery.disableAnimationsOf(context)` e mostra o estado final quando desligada.
- `hideValues` esconde todos os números novos (`••••••`).
- Textos pt-BR; cores derivadas do tema/cartão.
- Sem `BackdropFilter`.

## Review Focus

1. Animações desligadas: botão de pagamento grava imediatamente, água estática, sem `pumpAndSettle` travado por animação infinita.
2. Mês sem gastos e sem histórico: card benchmark mostra estado vazio, sem divisão por zero.
3. Limite usado acima de 100% (compras > limite): água fica cheia, sem transbordar.
4. Um único cartão: sem pilha, mesmo visual de vidro.
5. Tema claro: texto do cartão legível sobre a água.

---

### Task 1: Preferência "Animações"
Files: `lib/application/organiza_store.dart`, `lib/presentation/organiza_app.dart`, `lib/presentation/basic_pages.dart`; Test `test/widget/animations_setting_test.dart`.
Produces: `bool get animationsEnabled`, `void saveAnimationsPreference(bool value)`; `SettingsPage(animationsEnabled:, onAnimationsChanged:)`.
- [ ] Teste: desligar no Configurações faz `MediaQuery.disableAnimationsOf` ficar `true` no app e persiste no store.

### Task 2: Regras do benchmark
Files: Create `lib/domain/spending_benchmark.dart`; Test `test/unit/domain/spending_benchmark_test.dart`.
Produces: `SpendingBenchmark.of(List<TransactionRecord>, DateTime month)` → `{monthTotal, previousTotal, averageSixMonths, topCategories (List<MapEntry<String,int>> até 3), savingsRate (double?)}`; `changeVsPrevious` (double?, null sem mês anterior). Só despesas/receitas confirmadas; transferências ignoradas.
- [ ] Testes: totais, média de 6 meses anteriores ignorando meses sem dados? (não: média sobre os 6 meses, contando zeros só se houver algum dado anterior), variação, taxa de economia = (receitas − despesas)/receitas, `null` sem receitas.

### Task 3: Widgets de vidro e água
Files: Create `lib/presentation/liquid_glass.dart`.
Produces: `GlassSurface({child, tint, radius})`, `LiquidFill({level 0..1, color, tilt, animate})` (ondas com `AnimationController` repetido, parado quando animações desligadas), `LiquidPayButton({label, doneLabel, onCompleted})`.

### Task 4: Cartões
Files: `lib/presentation/cards_page.dart`; Test atualizar `test/widget/card_invoice_payment_test.dart`.
- [ ] `_CreditCardVisual` com vidro + `LiquidFill(level: usageRatio)` + inclinação por `MouseRegion`; pilha quando há 2+ cartões; diálogo de pagamento usa `LiquidPayButton`.

### Task 5: Visão geral
Files: `lib/presentation/dashboard_page.dart` (card após "Movimento do mês"; vidro no destaque); `lib/presentation/organiza_app.dart` (vidro no menu lateral). Test `test/widget/dashboard_page_test.dart` (card aparece com dados, estado vazio sem dados), atualizar goldens.

### Task 6: Verificação
- [ ] `flutter analyze`, `flutter test`, tour visual, `flutter build windows --release`, changelog.
