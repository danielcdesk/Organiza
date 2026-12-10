import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../application/organiza_store.dart';
import '../domain/credit_card_rules.dart';
import '../domain/financial_rules.dart';
import '../domain/models.dart';
import 'credit_card_visual.dart';
import 'liquid_glass.dart';
import 'organiza_theme.dart';
import 'shared_widgets.dart';

class CardsPage extends StatefulWidget {
  const CardsPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onAddCard,
    required this.onAddPurchase,
    required this.onManageInstallments,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAddCard;
  final ValueChanged<String?> onAddPurchase;
  final ValueChanged<CardPurchase> onManageInstallments;

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  String? _selectedCardId;
  /// 0: fatura atual, 1: todas as compras, 2: faturas pagas.
  int _activityTab = 0;
  bool _showAllPurchases = false;

  CreditCard? get _selectedCard {
    if (widget.store.creditCards.isEmpty) return null;
    return widget.store.creditCards.firstWhere(
      (card) => card.id == _selectedCardId,
      orElse: () => widget.store.creditCards.first,
    );
  }

  /// Layout clássico: abas de cartões no topo e faturas pagas à parte.
  Widget _buildClassic(BuildContext context) {
    final card = _selectedCard;
    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Limites e faturas',
          title: 'Seus cartões',
          description: 'Acompanhe o ciclo atual sem armazenar dados sensíveis.',
          actions: [
            OutlinedButton.icon(
              onPressed: widget.onAddCard,
              icon: const Icon(Icons.add_card_rounded, size: 18),
              label: const Text('Novo cartão'),
            ),
            FilledButton.icon(
              onPressed:
                  card == null ? null : () => widget.onAddPurchase(card.id),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Registrar compra'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (card == null)
          Panel(
            title: 'Seus cartões',
            subtitle: 'Comece com os dados essenciais',
            child: EmptyState(
              icon: Icons.credit_card_outlined,
              title: 'Cadastre o primeiro cartão',
              description:
                  'Informe somente nome, bandeira, quatro últimos dígitos, limite e datas. Nunca armazenamos número completo ou CVV.',
              actionLabel: 'Adicionar cartão',
              onAction: widget.onAddCard,
            ),
          )
        else ...[
          Container(
            height: 44,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.store.creditCards.length,
              separatorBuilder: (_, __) => const SizedBox(width: 20),
              itemBuilder: (context, index) {
                final item = widget.store.creditCards[index];
                final selected = item.id == card.id;
                return InkWell(
                  onTap: () => setState(() => _selectedCardId = item.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Color(item.colorValue),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(
                          '${item.name}  •••• ${item.lastFour}',
                          style: TextStyle(
                            color: selected
                                ? Theme.of(context).colorScheme.onSurface
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final visual = _CardWallet(
                cards: widget.store.creditCards,
                selected: card,
                hideValues: widget.hideValues,
                onSelect: (id) => setState(() => _selectedCardId = id),
              );
              final summary = _CardSummary(
                card: card,
                purchases: widget.store.cardPurchases,
                hideValues: widget.hideValues,
                canPay: widget.store.accounts.isNotEmpty,
                onPayInvoice: (closing) => _payInvoice(card, closing),
              );
              if (constraints.maxWidth < 940) {
                return Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 500),
                        child: AspectRatio(
                            aspectRatio: _CardWallet.aspectRatio,
                            child: visual),
                      ),
                    ),
                    const SizedBox(height: 14),
                    summary,
                  ],
                );
              }
              // Sem altura fixa: o resumo cresce com a linha de pagamento.
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: AspectRatio(
                        aspectRatio: _CardWallet.aspectRatio, child: visual),
                  ),
                  const SizedBox(width: 14),
                  Expanded(flex: 3, child: summary),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _ClassicPurchasesPanel(
            card: card,
            purchases: widget.store.cardPurchases,
            hideValues: widget.hideValues,
            onAdd: () => widget.onAddPurchase(card.id),
            onManageInstallments: widget.onManageInstallments,
            showAll: _showAllPurchases,
            onShowAllChanged: (value) =>
                setState(() => _showAllPurchases = value),
          ),
          if (widget.store.cardInvoicePayments
              .any((payment) => payment.cardId == card.id)) ...[
            const SizedBox(height: 14),
            _InvoiceHistoryPanel(
              payments: widget.store.cardInvoicePayments
                  .where((payment) => payment.cardId == card.id)
                  .toList(),
              accounts: widget.store.accounts,
              hideValues: widget.hideValues,
              onUndo: _undoPayment,
            ),
          ],
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store.classicLayout) return _buildClassic(context);
    final card = _selectedCard;
    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Limites e faturas',
          title: 'Seus cartões',
          description: 'Acompanhe o ciclo atual sem armazenar dados sensíveis.',
          actions: [
            OutlinedButton.icon(
              onPressed: widget.onAddCard,
              icon: const Icon(Icons.add_card_rounded, size: 18),
              label: const Text('Novo cartão'),
            ),
            FilledButton.icon(
              onPressed:
                  card == null ? null : () => widget.onAddPurchase(card.id),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Registrar compra'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (card == null)
          Panel(
            title: 'Seus cartões',
            subtitle: 'Comece com os dados essenciais',
            child: EmptyState(
              icon: Icons.credit_card_outlined,
              title: 'Cadastre o primeiro cartão',
              description:
                  'Informe somente nome, bandeira, quatro últimos dígitos, limite e datas. Nunca armazenamos número completo ou CVV.',
              actionLabel: 'Adicionar cartão',
              onAction: widget.onAddCard,
            ),
          )
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final visual = _CardWallet(
                cards: widget.store.creditCards,
                selected: card,
                hideValues: widget.hideValues,
                onSelect: (id) => setState(() => _selectedCardId = id),
              );
              final summary = _CardSummary(
                card: card,
                purchases: widget.store.cardPurchases,
                hideValues: widget.hideValues,
                canPay: widget.store.accounts.isNotEmpty,
                onPayInvoice: (closing) => _payInvoice(card, closing),
              );
              final list = _CardList(
                cards: widget.store.creditCards,
                purchases: widget.store.cardPurchases,
                selectedId: card.id,
                hideValues: widget.hideValues,
                onSelect: (id) => setState(() => _selectedCardId = id),
              );
              if (constraints.maxWidth < 940) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 500),
                        child: AspectRatio(
                            aspectRatio: _CardWallet.aspectRatio,
                            child: visual),
                      ),
                    ),
                    const SizedBox(height: 14),
                    summary,
                    if (widget.store.creditCards.length > 1) ...[
                      const SizedBox(height: 14),
                      list,
                    ],
                  ],
                );
              }
              // Sem altura fixa: o resumo cresce com a linha de pagamento.
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: AspectRatio(
                        aspectRatio: _CardWallet.aspectRatio, child: visual),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [summary, const SizedBox(height: 14), list],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          _PurchasesPanel(
            card: card,
            purchases: widget.store.cardPurchases,
            hideValues: widget.hideValues,
            onAdd: () => widget.onAddPurchase(card.id),
            onManageInstallments: widget.onManageInstallments,
            tab: _activityTab,
            onTabChanged: (value) => setState(() => _activityTab = value),
            paidInvoices: _InvoiceHistory(
              payments: widget.store.cardInvoicePayments
                  .where((payment) => payment.cardId == card.id)
                  .toList(),
              accounts: widget.store.accounts,
              hideValues: widget.hideValues,
              onUndo: _undoPayment,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _payInvoice(CreditCard card, DateTime closing) async {
    final purchases =
        widget.store.cardPurchases.where((item) => item.cardId == card.id);
    final result = await showDialog<_InvoicePaymentChoice>(
      context: context,
      builder: (_) => CardInvoicePaymentDialog(
        card: card,
        closing: closing,
        amountInCents:
            CreditCardRules.unpaidInvoiceTotal(card, purchases, closing),
        accounts: widget.store.accounts,
        transactions: widget.store.transactions,
      ),
    );
    if (result == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      widget.store.payCardInvoice(
        cardId: card.id,
        cycleClosingOn: closing,
        accountId: result.accountId,
        paidOn: result.paidOn,
      );
      messenger.showSnackBar(
          const SnackBar(content: Text('Fatura paga e limite liberado.')));
    } on ArgumentError catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('${error.message}')));
    }
  }

  Future<void> _undoPayment(CardInvoicePayment payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desfazer pagamento?'),
        content: const Text(
            'A despesa da fatura será removida da conta e as parcelas voltam a ficar em aberto.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Desfazer pagamento'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    widget.store.undoCardInvoicePayment(payment.id);
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pagamento da fatura desfeito.')));
  }
}

class _CardSummary extends StatelessWidget {
  const _CardSummary({
    required this.card,
    required this.purchases,
    required this.hideValues,
    required this.canPay,
    required this.onPayInvoice,
  });

  final CreditCard card;
  final List<CardPurchase> purchases;
  final bool hideValues;
  final bool canPay;
  final ValueChanged<DateTime> onPayInvoice;

  String _money(int cents) =>
      hideValues ? '••••••' : FinancialRules.formatBrl(cents);

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final invoice = CreditCardRules.currentInvoiceTotal(card, purchases, now);
    final available = CreditCardRules.availableLimit(card, purchases, now);
    final ratio = CreditCardRules.usageRatio(card, purchases, now);
    final closing = CreditCardRules.currentCycleClosingDate(card, now);
    final cardPurchases = purchases.where((item) => item.cardId == card.id);
    final payable =
        CreditCardRules.oldestUnpaidInvoiceClosing(card, cardPurchases, now);
    return Panel(
      title: 'Ciclo atual',
      subtitle: 'Fecha em ${shortDate(closing)} · vence dia ${card.dueDay}',
      trailing: StatusPill(label: '${(ratio * 100).round()}% usado'),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _InlineMetric(
                  label: 'Fatura em aberto',
                  value: _money(invoice),
                ),
              ),
              SizedBox(
                height: 42,
                child: VerticalDivider(color: Theme.of(context).dividerColor),
              ),
              Expanded(
                child: _InlineMetric(
                  label: 'Disponível',
                  value: _money(available),
                ),
              ),
              SizedBox(
                height: 42,
                child: VerticalDivider(color: Theme.of(context).dividerColor),
              ),
              Expanded(
                child: _InlineMetric(
                  label: 'Limite total',
                  value: _money(card.limitInCents),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, value, __) => LinearProgressIndicator(
              value: value,
              minHeight: 10,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Uso do limite',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Text(
                '${(ratio * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(
                payable == null
                    ? Icons.check_circle_outline_rounded
                    : Icons.receipt_long_outlined,
                size: 18,
                color: payable == null
                    ? OrganizaDesignTokens.of(context).positive
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  payable == null
                      ? 'Nenhuma fatura pendente'
                      : 'Fatura de ${shortDate(payable)} · vence ${shortDate(CreditCardRules.invoiceDueDate(card, payable))} · ${_money(CreditCardRules.unpaidInvoiceTotal(card, cardPurchases, payable))}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
              ),
              if (payable != null) ...[
                const SizedBox(width: 10),
                Tooltip(
                  message: canPay ? '' : 'Cadastre uma conta para pagar',
                  child: FilledButton.tonalIcon(
                    onPressed: canPay ? () => onPayInvoice(payable) : null,
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: const Text('Pagar fatura'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.fade,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ],
        ),
      );
}

/// Lista dos cartões ao lado da carteira, com a fatura atual de cada um.
class _CardList extends StatelessWidget {
  const _CardList({
    required this.cards,
    required this.purchases,
    required this.selectedId,
    required this.hideValues,
    required this.onSelect,
  });

  final List<CreditCard> cards;
  final List<CardPurchase> purchases;
  final String selectedId;
  final bool hideValues;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = clock.now();
    return Panel(
      title: 'Cartões na carteira',
      subtitle:
          '${cards.length} ${cards.length == 1 ? 'cartão' : 'cartões'} · fatura atual de cada um',
      child: Column(
        children: [
          for (final item in cards)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: item.id == selectedId
                    ? scheme.surfaceContainerHighest
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: ValueKey('card-option-${item.id}'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(item.id),
                  child: Semantics(
                    selected: item.id == selectedId,
                    button: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(item.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '${item.name}  •••• ${item.lastFour}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: item.id == selectedId
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            hideValues
                                ? '••••••'
                                : FinancialRules.formatBrl(
                                    CreditCardRules.currentInvoiceTotal(
                                        item, purchases, now)),
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: item.id == selectedId
                                ? Icon(Icons.check_rounded,
                                    size: 18, color: scheme.primary)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PurchasesPanel extends StatelessWidget {
  const _PurchasesPanel({
    required this.card,
    required this.purchases,
    required this.hideValues,
    required this.onAdd,
    required this.onManageInstallments,
    required this.tab,
    required this.onTabChanged,
    required this.paidInvoices,
  });

  final CreditCard card;
  final List<CardPurchase> purchases;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<CardPurchase> onManageInstallments;
  final int tab;
  final ValueChanged<int> onTabChanged;
  final _InvoiceHistory paidInvoices;

  @override
  Widget build(BuildContext context) {
    final current = CreditCardRules.currentCyclePurchases(
      card,
      purchases,
      clock.now(),
    ).toList();
    final all = purchases
        .where((purchase) => purchase.cardId == card.id)
        .toList()
      ..sort((a, b) => b.purchasedOn.compareTo(a.purchasedOn));
    final showAll = tab == 1;
    final visible = showAll ? all : current;
    final paidCount = paidInvoices.payments.length;
    return Panel(
      title: 'Compras do cartão',
      subtitle:
          '${current.length} na fatura atual · ${all.length} no histórico · $paidCount ${paidCount == 1 ? 'fatura paga' : 'faturas pagas'}',
      trailing: TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Registrar compra'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, label) in const [
                'Fatura atual',
                'Todas as compras',
                'Faturas pagas',
              ].indexed)
                ChoiceChip(
                  label: Text(label),
                  selected: tab == index,
                  onSelected: (_) => onTabChanged(index),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey('cards-tab-$tab'),
              child: tab == 2
                  ? paidInvoices
                  : visible.isEmpty
                      ? EmptyState(
                          icon: Icons.shopping_bag_outlined,
                          title: showAll
                              ? 'Nenhuma compra neste cartão'
                              : 'Nenhuma compra nesta fatura',
                          description: all.isEmpty
                              ? 'Registre uma compra para acompanhar as parcelas e a fatura.'
                              : 'Suas compras anteriores continuam disponíveis no histórico.',
                          actionLabel:
                              all.isEmpty ? 'Registrar compra' : 'Ver histórico',
                          onAction: all.isEmpty ? onAdd : () => onTabChanged(1),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _TableHeader(showTotal: showAll),
                            ...visible.map(
                              (purchase) => _PurchaseRow(
                                card: card,
                                purchase: purchase,
                                hideValues: hideValues,
                                onManageInstallments: onManageInstallments,
                                showTotal: showAll,
                              ),
                            ),
                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.showTotal});

  final bool showTotal;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(flex: 4, child: Text('COMPRA', style: _style(context))),
            Expanded(flex: 2, child: Text('DATA', style: _style(context))),
            Expanded(flex: 2, child: Text('PARCELAS', style: _style(context))),
            Expanded(
              flex: 2,
              child: Text(
                showTotal ? 'TOTAL' : 'PARCELA',
                textAlign: TextAlign.right,
                style: _style(context),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      );

  TextStyle _style(BuildContext context) => TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: .7,
      );
}

class CardInstallmentPaymentsDialog extends StatefulWidget {
  const CardInstallmentPaymentsDialog({
    super.key,
    required this.purchase,
    required this.hideValues,
  });

  final CardPurchase purchase;
  final bool hideValues;

  @override
  State<CardInstallmentPaymentsDialog> createState() =>
      _CardInstallmentPaymentsDialogState();
}

class _CardInstallmentPaymentsDialogState
    extends State<CardInstallmentPaymentsDialog> {
  late final Set<int> _paid = {...widget.purchase.paidInstallments};

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Parcelas pagas'),
        content: SizedBox(
          width: 380,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.purchase.description),
              const SizedBox(height: 4),
              Text(
                'Marque as parcelas que já foram pagas. Isso atualiza apenas o progresso do cartão.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: widget.purchase.installments,
                  itemBuilder: (context, index) {
                    final number = index + 1;
                    final amount = CreditCardRules.installmentAmount(
                      widget.purchase,
                      number,
                    );
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _paid.contains(number),
                      title: Text(
                          'Parcela $number/${widget.purchase.installments}'),
                      subtitle: Text(widget.hideValues
                          ? '••••••'
                          : FinancialRules.formatBrl(amount)),
                      onChanged: (paid) => setState(() {
                        if (paid == true) {
                          _paid.add(number);
                        } else {
                          _paid.remove(number);
                        }
                      }),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _paid),
            child: const Text('Salvar'),
          ),
        ],
      );
}

/// Uma compra numa linha só; a barrinha de parcelas fica na coluna de
/// parcelas e "Gerenciar parcelas" no menu da linha.
class _PurchaseRow extends StatelessWidget {
  const _PurchaseRow({
    required this.card,
    required this.purchase,
    required this.hideValues,
    required this.onManageInstallments,
    required this.showTotal,
  });

  final CreditCard card;
  final CardPurchase purchase;
  final bool hideValues;
  final ValueChanged<CardPurchase> onManageInstallments;
  final bool showTotal;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final index = CreditCardRules.installmentIndex(
      card,
      purchase,
      CreditCardRules.currentCycleClosingDate(card, clock.now()),
    );
    final installment = showTotal
        ? purchase.amountInCents
        : CreditCardRules.installmentAmount(purchase, index);
    final progress = CreditCardRules.installmentProgress(purchase);
    final split = purchase.installments > 1;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Row(
              children: [
                const IconTile(icon: Icons.shopping_bag_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        purchase.description,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (split)
                        Text(
                          '${progress.paid} pagas · ${progress.remaining} restantes',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(flex: 2, child: Text(shortDate(purchase.purchasedOn))),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  !split
                      ? 'À vista'
                      : showTotal
                          ? '${purchase.installments} parcelas'
                          : '$index/${purchase.installments}',
                ),
                if (split) ...[
                  const SizedBox(height: 5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 90),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.ratio,
                        minHeight: 4,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              hideValues ? '••••••' : FinancialRules.formatBrl(installment),
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(
            width: 48,
            child: PopupMenuButton<String>(
              tooltip: 'Ações da compra',
              onSelected: (_) => onManageInstallments(purchase),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'installments',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.checklist_rounded),
                    title: Text('Gerenciar parcelas'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoicePaymentChoice {
  const _InvoicePaymentChoice(this.accountId, this.paidOn);
  final String accountId;
  final DateTime paidOn;
}

/// Confirma o pagamento integral de uma fatura, escolhendo conta e data.
class CardInvoicePaymentDialog extends StatefulWidget {
  const CardInvoicePaymentDialog({
    super.key,
    required this.card,
    required this.closing,
    required this.amountInCents,
    required this.accounts,
    required this.transactions,
  });

  final CreditCard card;
  final DateTime closing;
  final int amountInCents;
  final List<Account> accounts;
  final List<TransactionRecord> transactions;

  @override
  State<CardInvoicePaymentDialog> createState() =>
      _CardInvoicePaymentDialogState();
}

class _CardInvoicePaymentDialogState extends State<CardInvoicePaymentDialog> {
  late String _accountId = widget.accounts.first.id;
  late DateTime _paidOn = () {
    final now = clock.now();
    return DateTime(now.year, now.month, now.day);
  }();

  @override
  Widget build(BuildContext context) {
    final due = CreditCardRules.invoiceDueDate(widget.card, widget.closing);
    final account = widget.accounts.firstWhere((item) => item.id == _accountId);
    final balance = FinancialRules.accountBalance(account, widget.transactions);
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Pagar fatura'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.card.name} •••• ${widget.card.lastFour}',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text(
              FinancialRules.formatBrl(widget.amountInCents),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              'Fatura fechada em ${shortDate(widget.closing)} · vence ${shortDate(due)}',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _accountId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Pagar com a conta'),
              items: [
                for (final item in widget.accounts)
                  DropdownMenuItem(value: item.id, child: Text(item.name)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _accountId = value);
              },
            ),
            const SizedBox(height: 6),
            Text(
              'Saldo da conta: ${FinancialRules.formatBrl(balance)}'
              '${balance < widget.amountInCents ? ' · ficará negativa' : ''}',
              style: TextStyle(
                fontSize: 12.5,
                color: balance < widget.amountInCents
                    ? scheme.error
                    : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _paidOn,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(_paidOn.year + 1, 12, 31),
                );
                if (picked != null) setState(() => _paidOn = picked);
              },
              icon: const Icon(Icons.event_outlined, size: 18),
              label: Text('Data do pagamento: ${shortDate(_paidOn)}'),
            ),
            const SizedBox(height: 14),
            Text(
              'Será lançada uma despesa na categoria Cartão de crédito e as parcelas desta fatura ficam pagas.',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        LiquidPayButton(
          label: 'Confirmar pagamento',
          doneLabel: 'Pago',
          onCompleted: () => Navigator.of(context)
              .pop(_InvoicePaymentChoice(_accountId, _paidOn)),
        ),
      ],
    );
  }
}

// --- Layout clássico de Cartões ---

class _ClassicPurchasesPanel extends StatelessWidget {
  const _ClassicPurchasesPanel({
    required this.card,
    required this.purchases,
    required this.hideValues,
    required this.onAdd,
    required this.onManageInstallments,
    required this.showAll,
    required this.onShowAllChanged,
  });

  final CreditCard card;
  final List<CardPurchase> purchases;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<CardPurchase> onManageInstallments;
  final bool showAll;
  final ValueChanged<bool> onShowAllChanged;

  @override
  Widget build(BuildContext context) {
    final current = CreditCardRules.currentCyclePurchases(
      card,
      purchases,
      clock.now(),
    ).toList();
    final all = purchases
        .where((purchase) => purchase.cardId == card.id)
        .toList()
      ..sort((a, b) => b.purchasedOn.compareTo(a.purchasedOn));
    final visible = showAll ? all : current;
    return Panel(
      title: 'Compras do cartão',
      subtitle:
          '${current.length} na fatura atual · ${all.length} no histórico',
      trailing: TextButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Registrar compra'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Fatura atual'),
                selected: !showAll,
                onSelected: (_) => onShowAllChanged(false),
              ),
              ChoiceChip(
                label: const Text('Todas as compras'),
                selected: showAll,
                onSelected: (_) => onShowAllChanged(true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: showAll
                  ? 'Nenhuma compra neste cartão'
                  : 'Nenhuma compra nesta fatura',
              description: all.isEmpty
                  ? 'Registre uma compra para acompanhar as parcelas e a fatura.'
                  : 'Suas compras anteriores continuam disponíveis no histórico.',
              actionLabel: all.isEmpty ? 'Registrar compra' : 'Ver histórico',
              onAction: all.isEmpty ? onAdd : () => onShowAllChanged(true),
            )
          else ...[
            _ClassicTableHeader(showTotal: showAll),
            ...visible.map(
              (purchase) => _ClassicPurchaseRow(
                card: card,
                purchase: purchase,
                hideValues: hideValues,
                onManageInstallments: onManageInstallments,
                showTotal: showAll,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClassicTableHeader extends StatelessWidget {
  const _ClassicTableHeader({required this.showTotal});

  final bool showTotal;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(flex: 4, child: Text('COMPRA', style: _style(context))),
            Expanded(flex: 2, child: Text('DATA', style: _style(context))),
            Expanded(flex: 2, child: Text('PARCELAS', style: _style(context))),
            Expanded(
              flex: 2,
              child: Text(
                showTotal ? 'TOTAL' : 'PARCELA',
                textAlign: TextAlign.right,
                style: _style(context),
              ),
            ),
          ],
        ),
      );

  TextStyle _style(BuildContext context) => TextStyle(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: .7,
      );
}

class _ClassicPurchaseRow extends StatelessWidget {
  const _ClassicPurchaseRow({
    required this.card,
    required this.purchase,
    required this.hideValues,
    required this.onManageInstallments,
    required this.showTotal,
  });

  final CreditCard card;
  final CardPurchase purchase;
  final bool hideValues;
  final ValueChanged<CardPurchase> onManageInstallments;
  final bool showTotal;

  @override
  Widget build(BuildContext context) {
    final index = CreditCardRules.installmentIndex(
      card,
      purchase,
      CreditCardRules.currentCycleClosingDate(card, clock.now()),
    );
    final installment = showTotal
        ? purchase.amountInCents
        : CreditCardRules.installmentAmount(purchase, index);
    final progress = CreditCardRules.installmentProgress(purchase);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Row(
                  children: [
                    const IconTile(icon: Icons.shopping_bag_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        purchase.description,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(flex: 2, child: Text(shortDate(purchase.purchasedOn))),
              Expanded(
                flex: 2,
                child: Text(
                  purchase.installments == 1
                      ? 'À vista'
                      : showTotal
                          ? '${purchase.installments} parcelas'
                          : '$index/${purchase.installments}',
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  hideValues ? '••••••' : FinancialRules.formatBrl(installment),
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress.ratio,
                minHeight: 7,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  '${progress.paid} pagas · ${progress.remaining} restantes',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onManageInstallments(purchase),
                  icon: const Icon(Icons.checklist_rounded, size: 17),
                  label: const Text('Gerenciar parcelas'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InvoiceHistoryPanel extends StatelessWidget {
  const _InvoiceHistoryPanel({
    required this.payments,
    required this.accounts,
    required this.hideValues,
    required this.onUndo,
  });

  final List<CardInvoicePayment> payments;
  final List<Account> accounts;
  final bool hideValues;
  final ValueChanged<CardInvoicePayment> onUndo;

  @override
  Widget build(BuildContext context) => Panel(
        title: 'Faturas pagas',
        subtitle:
            '${payments.length} pagamento${payments.length == 1 ? '' : 's'} registrado${payments.length == 1 ? '' : 's'}',
        child: Column(
          children: [
            for (final payment in payments)
              DataListRow(
                icon: Icons.task_alt_rounded,
                iconColor: OrganizaDesignTokens.of(context).positive,
                title: 'Fatura de ${shortDate(payment.cycleClosingOn)}',
                subtitle:
                    'Paga em ${shortDate(payment.paidOn)} · ${accounts.where((item) => item.id == payment.accountId).firstOrNull?.name ?? 'Conta removida'}',
                value: hideValues
                    ? '••••••'
                    : FinancialRules.formatBrl(payment.amountInCents),
                trailing: IconButton(
                  tooltip: 'Desfazer pagamento',
                  onPressed: () => onUndo(payment),
                  icon: const Icon(Icons.undo_rounded),
                ),
              ),
          ],
        ),
      );
}

/// Aba "Faturas pagas" do quadro de compras.
class _InvoiceHistory extends StatelessWidget {
  const _InvoiceHistory({
    required this.payments,
    required this.accounts,
    required this.hideValues,
    required this.onUndo,
  });

  final List<CardInvoicePayment> payments;
  final List<Account> accounts;
  final bool hideValues;
  final ValueChanged<CardInvoicePayment> onUndo;

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return const EmptyState(
        icon: Icons.task_alt_rounded,
        title: 'Nenhuma fatura paga ainda',
        description:
            'Quando você pagar uma fatura, ela aparece aqui e pode ser desfeita.',
      );
    }
    return Column(
      children: [
        for (final payment in payments)
          DataListRow(
            icon: Icons.task_alt_rounded,
            iconColor: OrganizaDesignTokens.of(context).positive,
            title: 'Fatura de ${shortDate(payment.cycleClosingOn)}',
            subtitle:
                'Paga em ${shortDate(payment.paidOn)} · ${accounts.where((item) => item.id == payment.accountId).firstOrNull?.name ?? 'Conta removida'}',
            value: hideValues
                ? '••••••'
                : FinancialRules.formatBrl(payment.amountInCents),
            trailing: IconButton(
              tooltip: 'Desfazer pagamento',
              onPressed: () => onUndo(payment),
              icon: const Icon(Icons.undo_rounded),
            ),
          ),
      ],
    );
  }
}

/// Carteira com os cartões: o selecionado fica de pé, saindo do bolso, e os
/// outros aparecem guardados atrás. Clicar troca para o próximo cartão.
///
/// Na troca, o cartão da frente desce para dentro do bolso e volta ao fundo
/// da pilha; o novo sobe de trás e assenta na frente; os demais deslizam um
/// lugar.
class _CardWallet extends StatefulWidget {
  const _CardWallet({
    required this.cards,
    required this.selected,
    required this.hideValues,
    required this.onSelect,
  });

  final List<CreditCard> cards;
  final CreditCard selected;
  final bool hideValues;
  final ValueChanged<String> onSelect;

  /// Proporção da área toda (carteira + cartão saindo dela).
  static const aspectRatio = 1.2;

  /// Quantos cartões guardados aparecem atrás do da frente.
  static const visibleStored = 3;

  @override
  State<_CardWallet> createState() => _CardWalletState();
}

class _CardWalletState extends State<_CardWallet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );

  /// Ordem antes da troca em andamento (frente primeiro).
  List<String> _from = const [];

  /// Recebe o foco ao tocar na carteira, para as setas trocarem o cartão.
  final _focus = FocusNode(debugLabel: 'Carteira de cartões');

  @override
  void initState() {
    super.initState();
    _from = _orderFor(widget.selected.id);
  }

  @override
  void didUpdateWidget(covariant _CardWallet oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changedSelection = oldWidget.selected.id != widget.selected.id;
    final changedCards = oldWidget.cards.length != widget.cards.length;
    if (changedCards) {
      _from = _orderFor(widget.selected.id);
      _controller.value = 1;
      return;
    }
    if (!changedSelection) return;
    // Se outra troca estava no meio, parte da posição de destino dela.
    _from = _orderFor(oldWidget.selected.id);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _from = _orderFor(widget.selected.id);
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _select(String id) {
    _focus.requestFocus();
    widget.onSelect(id);
  }

  /// Ordem dos cartões com [frontId] na frente, seguindo a ordem cadastrada.
  List<String> _orderFor(String frontId) {
    final ids = [for (final card in widget.cards) card.id];
    final start = ids.indexOf(frontId);
    if (start < 0) return ids;
    return [
      for (var i = 0; i < ids.length; i++) ids[(start + i) % ids.length],
    ];
  }

  String? get _nextId {
    final order = _orderFor(widget.selected.id);
    return order.length > 1 ? order[1] : null;
  }

  void _selectNext() {
    final next = _nextId;
    if (next != null) _select(next);
  }

  void _selectPrevious() {
    final order = _orderFor(widget.selected.id);
    if (order.length > 1) _select(order.last);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _selectNext();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _selectPrevious();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    final selected = widget.selected;
    final index = cards.indexWhere((item) => item.id == selected.id);
    final next = _nextId == null
        ? null
        : cards.firstWhere((card) => card.id == _nextId);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final leather = dark ? const Color(0xFF3A2A1E) : const Color(0xFF6B4A33);
    final leatherDark = Color.lerp(leather, Colors.black, .35)!;
    final to = _orderFor(selected.id);
    final from = _from.length == to.length && _from.toSet().containsAll(to)
        ? _from
        : to;
    return Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final cardWidth = width * .84;
        final cardHeight = cardWidth / 1.586;
        final cardLeft = (width - cardWidth) / 2;
        final pocketHeight = height * .30;
        final walletTop = height * .22;
        // O cartão de pé tem só a base dentro do bolso.
        final tucked = (pocketHeight * .25).clamp(0, 24).toDouble();
        final cardTop = height - pocketHeight - cardHeight + tucked;

        Rect slotRect(int slot) {
          if (slot == 0) {
            return Rect.fromLTWH(cardLeft, cardTop, cardWidth, cardHeight);
          }
          final i = math.min(slot, _CardWallet.visibleStored) - 1;
          return Rect.fromLTWH(
            cardLeft + 10 + i * 8,
            cardTop - 16 - i * 14,
            cardWidth - 20 - i * 16,
            cardHeight,
          );
        }

        return Semantics(
          container: true,
          label: 'Carteira com ${cards.length} '
              '${cards.length == 1 ? 'cartão' : 'cartões'}. '
              'Mostrando ${selected.name}',
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final animating = t < 1;
              final firstHalf = t < .5;
              final phase1 = Curves.easeInCubic.transform((t / .5).clamp(0, 1));
              final phase2 = (t - .5) / .5;
              final sink = cardHeight * .78;
              final lift = cardHeight * .22;
              final layers = <(double, Widget)>[];
              for (final card in cards) {
                final fromSlot = from.indexOf(card.id);
                final toSlot = to.indexOf(card.id);
                late Rect rect;
                late double depth;
                var opacity = 1.0;
                if (!animating || fromSlot == toSlot) {
                  rect = slotRect(toSlot);
                  depth = toSlot.toDouble();
                } else if (fromSlot == 0) {
                  // Sai da frente: desce para o bolso e vai para o fundo.
                  final sunk = slotRect(0).shift(Offset(0, sink));
                  if (firstHalf) {
                    rect = Rect.lerp(slotRect(0), sunk, phase1)!;
                    depth = 0;
                  } else {
                    rect = Rect.lerp(sunk, slotRect(toSlot),
                        Curves.easeOutCubic.transform(phase2))!;
                    depth = toSlot.toDouble();
                  }
                } else if (toSlot == 0) {
                  // Entra: sobe de trás e assenta na frente.
                  final lifted = slotRect(fromSlot).shift(Offset(0, -lift));
                  if (firstHalf) {
                    rect = Rect.lerp(slotRect(fromSlot), lifted,
                        Curves.easeOutCubic.transform(t / .5))!;
                    depth = fromSlot.toDouble();
                  } else {
                    rect = Rect.lerp(lifted, slotRect(0),
                        Curves.easeOutBack.transform(phase2))!;
                    depth = -1;
                  }
                } else {
                  rect = Rect.lerp(slotRect(fromSlot), slotRect(toSlot),
                      Curves.easeInOutCubic.transform(t))!;
                  depth = ui.lerpDouble(
                      fromSlot.toDouble(), toSlot.toDouble(), t)!;
                }
                // Guardados além dos visíveis ficam escondidos no fundo.
                final hiddenFrom = fromSlot > _CardWallet.visibleStored;
                final hiddenTo = toSlot > _CardWallet.visibleStored;
                if (hiddenFrom && hiddenTo) {
                  opacity = 0;
                } else if (hiddenTo) {
                  opacity = animating ? 1 - t : 0;
                } else if (hiddenFrom) {
                  opacity = animating ? t : 1;
                }
                if (opacity == 0) continue;
                final front = toSlot == 0 && !animating;
                Widget child = front
                    ? GestureDetector(
                        key: ValueKey('wallet-front-${card.id}'),
                        onTap: next == null ? null : _selectNext,
                        child: MouseRegion(
                          cursor: next == null
                              ? MouseCursor.defer
                              : SystemMouseCursors.click,
                          child: Tooltip(
                            message:
                                next == null ? '' : 'Próximo: ${next.name}',
                            child: TiltableCreditCard(
                              card: card,
                              hideValues: widget.hideValues,
                              bottomInset: tucked,
                            ),
                          ),
                        ),
                      )
                    : Tooltip(
                        message: 'Mostrar ${card.name}',
                        child: GestureDetector(
                          key: ValueKey('wallet-card-${card.id}'),
                          onTap: () => _select(card.id),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: CreditCardVisual(
                              card: card,
                              hideValues: widget.hideValues,
                              bottomInset: tucked,
                            ),
                          ),
                        ),
                      );
                if (opacity < 1) child = Opacity(opacity: opacity, child: child);
                layers.add((
                  depth,
                  Positioned.fromRect(
                    key: ValueKey('wallet-layer-${card.id}'),
                    rect: rect,
                    child: child,
                  ),
                ));
              }
              // Mais fundo primeiro; o da frente por último.
              layers.sort((a, b) => b.$1.compareTo(a.$1));
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Parte de trás da carteira.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: walletTop,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        color: leatherDark,
                        boxShadow: [
                          BoxShadow(
                            color:
                                Colors.black.withValues(alpha: dark ? .5 : .22),
                            blurRadius: 26,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final layer in layers) layer.$2,
                  // Bolso da frente, com costura.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: pocketHeight,
                    child: GestureDetector(
                      onTap: next == null ? null : _selectNext,
                      child: CustomPaint(
                        painter: _PocketPainter(
                          color: leather,
                          stitch: Colors.white.withValues(alpha: .28),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                cards.length > 1
                                    ? '${index + 1} de ${cards.length} · toque para trocar'
                                    : '1 cartão',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .72),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: .3,
                                ),
                              ),
                              if (cards.length > 1) ...[
                                const SizedBox(height: 8),
                                ExcludeSemantics(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (var i = 0; i < cards.length; i++)
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 250),
                                          margin: const EdgeInsets.symmetric(
                                              horizontal: 3),
                                          width: i == index ? 16 : 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                                alpha: i == index ? .85 : .35),
                                            borderRadius:
                                                BorderRadius.circular(3),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }),
    );
  }
}

class _PocketPainter extends CustomPainter {
  _PocketPainter({required this.color, required this.stitch});

  final Color color;
  final Color stitch;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(26);
    // Borda de cima levemente curva, como um bolso de couro.
    final body = Path()
      ..moveTo(0, 18)
      ..quadraticBezierTo(size.width / 2, -6, size.width, 18)
      ..lineTo(size.width, size.height - radius.y)
      ..arcToPoint(Offset(size.width - radius.x, size.height), radius: radius)
      ..lineTo(radius.x, size.height)
      ..arcToPoint(Offset(0, size.height - radius.y), radius: radius)
      ..close();
    canvas.drawShadow(body, Colors.black, 6, false);
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, .08)!, color],
        ).createShader(Offset.zero & size),
    );
    final seam = Path()
      ..moveTo(14, 28)
      ..quadraticBezierTo(size.width / 2, 6, size.width - 14, 28);
    final paint = Paint()
      ..color = stitch
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final metric in seam.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PocketPainter old) =>
      old.color != color || old.stitch != stitch;
}
