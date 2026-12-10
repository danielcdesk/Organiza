# Pagamento de fatura do cartão — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pagar a fatura integral de um ciclo a partir de uma conta, com histórico e desfazer.

**Architecture:** Regras de ciclo/fatura em `CreditCardRules` (domínio puro); persistência em nova tabela `card_invoice_payments` (schema 17) no `AppDatabase`; orquestração atômica em `OrganizaStore`; UI em `cards_page.dart`.

**Tech Stack:** Flutter, Dart, sqlite3, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-04-card-invoice-payment-design.md`

## Global Constraints

- Valores em centavos inteiros; datas de negócio sem fuso (`DateTime(y, m, d)`).
- Escritas de várias linhas dentro de `AppDatabase.transaction` (sem aninhar `BEGIN`).
- Migração idempotente; teste a partir da versão 1 em `test/unit/data/database_migration_test.dart`.
- Textos em português do Brasil. Categoria da despesa: `Cartão de crédito`. Descrição: `Fatura <nome> •••• <final>`.
- Backup: incluir a nova tabela; aceitar backup de schema 16 (tabela nova vazia).

## Review Focus

1. Excluir a despesa da fatura em Finanças deve remover o pagamento e desmarcar as parcelas (sem pagamento "fantasma").
2. Restaurar um backup feito na versão anterior (schema 16) não pode falhar.
3. Ciclo sem parcelas pendentes não oferece pagamento (valor 0 é rejeitado).
4. Parcelas já marcadas manualmente não são cobradas de novo nem desmarcadas ao desfazer.
5. Fechamento em dia 31 em meses curtos usa o último dia do mês (regra `_safeDate` existente).

---

### Task 1: Regras de fatura no domínio

**Files:** Modify `lib/domain/credit_card_rules.dart`, `lib/domain/models.dart`; Test `test/unit/domain/credit_card_rules_test.dart`

**Produces:**
- `class CardInvoicePayment { id, cardId, cycleClosingOn, amountInCents, accountId, transactionId, paidOn, createdAt }` em `models.dart`.
- `CreditCardRules.invoiceInstallments(CreditCard, Iterable<CardPurchase>, DateTime closing) -> Map<String, int>` (purchaseId → índice da parcela no ciclo).
- `CreditCardRules.unpaidInvoiceTotal(card, purchases, closing) -> int` (soma das parcelas do ciclo ainda não pagas).
- `CreditCardRules.oldestUnpaidInvoiceClosing(card, purchases, reference) -> DateTime?` (procura do ciclo atual para trás, até 48 ciclos; retorna o mais antigo com total não pago > 0).
- `outstandingBalance` passa a ignorar parcelas em `purchase.paidInstallments`.

- [ ] Testes: `unpaidInvoiceTotal` exclui parcela marcada; `oldestUnpaidInvoiceClosing` retorna o ciclo anterior quando ele tem parcela não paga e `null` quando tudo está pago; `availableLimit` sobe após marcar as parcelas do ciclo atual.
- [ ] Rodar `flutter test test/unit/domain/credit_card_rules_test.dart` → falha; implementar; → passa.

### Task 2: Banco (schema 17), repositório e backup

**Files:** Modify `lib/database/app_database.dart`, `lib/data/local_repository.dart`, `lib/core/app_constants.dart` (`databaseSchemaVersion = 17`); Test `test/unit/data/database_migration_test.dart`, `test/unit/services/backup_service_test.dart`

**Produces:** `loadCardInvoicePayments()`, `insertCardInvoicePayment(CardInvoicePayment)`, `deleteCardInvoicePayment(String id)`, `addCardInstallmentPayments(Map<String,int> purchaseToIndex, DateTime paidOn)`, `removeCardInstallmentPayments(Map<String,int>)` — todas sem abrir transação própria.

- [ ] Testes: migração de v1 chega a 17 com a tabela; `UNIQUE(card_id, cycle_closing_on)`; snapshot schema 16 sem a tabela restaura com sucesso.
- [ ] Implementar migração `if (current < 17)`, adicionar a tabela em `_backupTables`, aceitar snapshot 16 tratando `card_invoice_payments` ausente como lista vazia.

### Task 3: Ações no store

**Files:** Modify `lib/application/organiza_store.dart`; Test `test/unit/application/store_actions_test.dart`

**Produces:**
- `List<CardInvoicePayment> cardInvoicePayments`
- `void payCardInvoice({required String cardId, required DateTime cycleClosingOn, required String accountId, DateTime? paidOn})`
- `void undoCardInvoicePayment(String paymentId)`
- `deleteTransaction` remove o pagamento ligado e desmarca suas parcelas.

- [ ] Testes: pagar cria despesa `Cartão de crédito` com o total, marca parcelas, cria pagamento e libera limite; pagar duas vezes o mesmo ciclo lança `ArgumentError`; desfazer restaura saldo e parcelas, mantendo as marcadas manualmente antes; excluir a despesa em Finanças remove o pagamento.
- [ ] Implementar tudo dentro de um único `_repository.transaction`.

### Task 4: Interface

**Files:** Modify `lib/presentation/cards_page.dart`, `lib/presentation/organiza_app.dart`; Test `test/widget/card_invoice_payment_test.dart`

- [ ] Botão `Pagar fatura` no painel do ciclo (habilitado só se houver fatura não paga e ao menos uma conta); diálogo com ciclo, vencimento, valor, conta (dropdown) e data; botão `Confirmar pagamento`.
- [ ] Painel `Faturas pagas` com data, valor, conta e ação `Desfazer` (confirmação).
- [ ] Teste de widget: pagar pelo diálogo mostra a fatura no histórico e o saldo da conta cai.
- [ ] Atualizar `docs/feature_matrix.md`, `docs/financial_rules.md`, `docs/technical_dossier.md`, `docs/change_log.md`.
