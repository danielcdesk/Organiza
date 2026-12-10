# Pagamento de fatura do cartão — design

Aprovado em 2026-12-04.

## Intenção

Fechar a principal lacuna do módulo de cartões para um app vendido: hoje as compras do cartão nunca saem de uma conta e não há histórico de faturas (`feature_matrix.md`: "Pagamento e histórico de faturas — Não"). Referência funcional: Organizze, que paga a fatura a partir de uma conta.

## Objetivos

- Botão **Pagar fatura** no card do ciclo do cartão.
- Diálogo mostra a fatura não paga mais antiga (ciclo, vencimento, valor total), a conta de origem e a data do pagamento (editável).
- Confirmar, numa única transação SQLite:
  - cria uma despesa `Fatura <nome do cartão> •••• <final>` na conta escolhida, categoria `Cartão de crédito`;
  - marca como pagas as parcelas daquela fatura (`card_installment_payments`);
  - grava o pagamento em `card_invoice_payments`.
- Parcelas pagas deixam de consumir o limite (libera o limite imediatamente).
- **Histórico de faturas** no cartão (data, valor, conta) com **Desfazer**: apaga a despesa e desmarca as parcelas daquele pagamento.

## Não objetivos

- Pagamento parcial, rotativo, juros ou multa.
- Conexão bancária; continua local-first.

## Anti-objetivos

- Mudar o limite exibido para quem nunca pagou fatura pelo app.
- Contar a mesma compra duas vezes de forma que quebre saldos de conta.

## Regras

- Fatura de um ciclo = soma das parcelas com índice válido naquele ciclo (`CreditCardRules.installmentIndex`).
- Faturas pagáveis: ciclos até o atual (inclusive) com alguma parcela não paga; o diálogo oferece a mais antiga.
- Valor do pagamento = soma das parcelas **não pagas** do ciclo (parcelas marcadas manualmente antes não são cobradas de novo).
- Saldo devedor (`outstandingBalance`) passa a ignorar parcelas pagas; o restante do cálculo não muda.
- Um ciclo só pode ter um pagamento registrado; desfazer remove o pagamento.

## Dados

Nova tabela (schema 17), migração idempotente:

```sql
CREATE TABLE card_invoice_payments (
  id TEXT PRIMARY KEY NOT NULL,
  card_id TEXT NOT NULL REFERENCES credit_cards(id) ON DELETE CASCADE,
  cycle_closing_on TEXT NOT NULL,
  amount_cents INTEGER NOT NULL CHECK(amount_cents > 0),
  account_id TEXT NOT NULL REFERENCES accounts(id),
  transaction_id TEXT NOT NULL,
  paid_on TEXT NOT NULL,
  created_at TEXT NOT NULL,
  UNIQUE(card_id, cycle_closing_on)
);
```

Para desfazer com precisão, as parcelas marcadas por um pagamento são identificadas pelos índices do ciclo pago e só são desmarcadas se ainda estiverem marcadas.

## Deixado ao construtor

Disposição exata do histórico na página do cartão, textos secundários, ordem dos campos no diálogo.
