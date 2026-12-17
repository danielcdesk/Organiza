import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/cash_flow_summary.dart';
import '../domain/credit_card_rules.dart';
import '../domain/financial_rules.dart';
import '../domain/models.dart';
import 'aura_orb.dart';
import 'bank_widgets.dart';
import 'credit_card_visual.dart';
import 'hero_style_picker.dart';
import 'liquid_glass.dart';
import 'motion.dart';
import 'pet_card.dart';
import 'organiza_theme.dart';
import 'shared_widgets.dart';
import 'spending_benchmark_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onNewTransaction,
    required this.onOpenCards,
    required this.onOpenTransactions,
    required this.onOpenGoals,
    required this.onOpenReports,
    required this.onNewAccount,
    this.onOpenAccounts,
    this.onOpenBudgets,
    this.onOpenSubscriptions,
    this.onToggleValues,
    this.onNewIncome,
    this.onTransfer,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onNewTransaction;
  final VoidCallback onOpenCards;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenGoals;
  final VoidCallback onOpenReports;
  final VoidCallback onNewAccount;
  final VoidCallback? onOpenAccounts;
  final VoidCallback? onOpenBudgets;
  final VoidCallback? onOpenSubscriptions;
  final VoidCallback? onToggleValues;
  final VoidCallback? onNewIncome;
  final VoidCallback? onTransfer;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTime get _month => _monthStart(widget.store.clock.now());
  var _tipDismissed = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 820;
          final today = _dateOnly(widget.store.clock.now());
          final reference = _referenceForMonth(_month, today);
          final summary = CashFlowSummary(widget.store.transactions, _month);
          final available = widget.store.balance - summary.payable;
          final monthTransactions =
              _monthTransactions(widget.store.transactions, _month);
          final monthIncome = FinancialRules.monthTotal(
            monthTransactions,
            _month,
            TransactionType.income,
          );
          final monthExpense = FinancialRules.monthTotal(
            monthTransactions,
            _month,
            TransactionType.expense,
          );
          final expenses = _recentTransactions(
            monthTransactions,
            TransactionType.expense,
          );
          final incomes = _recentTransactions(
            monthTransactions,
            TransactionType.income,
          );
          final statement = _statementItems(monthTransactions);
          final invoice = _nextInvoice(widget.store, reference);
          final subscription =
              _nextSubscription(widget.store.subscriptions, reference);
          final budget = _budgetSummary(widget.store, _month);
          final overdue = summary.pending
              .where((item) =>
                  item.type == TransactionType.expense &&
                  _dateOnly(item.occurredOn).isBefore(today))
              .toList();
          final hasData = widget.store.accounts.isNotEmpty ||
              widget.store.transactions.isNotEmpty ||
              widget.store.creditCards.isNotEmpty ||
              widget.store.subscriptions.isNotEmpty ||
              widget.store.budgets.isNotEmpty;

          final content = !hasData
              ? <Widget>[
                  HeroSurface(
                    style: widget.store.heroStylePreference,
                    availableCents: available,
                    child: _DashboardHero(
                      available: _money(available),
                      availableCents: available,
                      onCustomize: _customizeHero,
                      current: _money(widget.store.balance),
                      hideValues: widget.hideValues,
                      hint: 'Adicione sua primeira conta para começar',
                    ),
                  ),
                  SizedBox(height: OrganizaDesignTokens.of(context).spaceXl),
                  _EmptyDashboard(
                    onNewAccount: widget.onNewAccount,
                    onNewTransaction: widget.onNewTransaction,
                  ),
                ]
              : compact
                  ? _mobileContent(
                      context,
                      available: available,
                      current: widget.store.balance,
                      invoice: invoice,
                      subscription: subscription,
                      budget: budget,
                      expenses: expenses,
                      incomes: incomes,
                      statement: statement,
                      overdue: overdue,
                    )
                  : _desktopContent(
                      context,
                      available: available,
                      current: widget.store.balance,
                      invoice: invoice,
                      subscription: subscription,
                      budget: budget,
                      expenses: expenses,
                      incomes: incomes,
                      statement: statement,
                      overdue: overdue,
                      monthIncome: monthIncome,
                      monthExpense: monthExpense,
                      pendingExpense: summary.payable,
                    );

          return FocusTraversalGroup(
            key: const Key('dashboard-focus-order'),
            policy: OrderedTraversalPolicy(),
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                compact ? 20 : 34,
                compact ? 18 : 28,
                compact ? 20 : 34,
                40,
              ),
              children: [
                _MonthToolbar(
                  month: _month,
                  compact: compact,
                  greetingName: widget.store.profileName,
                  hideValues: widget.hideValues,
                  onToggleValues: compact ? widget.onToggleValues : null,
                ),
                SizedBox(height: OrganizaDesignTokens.of(context).spaceLg),
                ...staggered(content),
                if (hasData && compact) ...[
                  SizedBox(height: OrganizaDesignTokens.of(context).spaceXl),
                  _PaymentCalendar(store: widget.store, month: _month),
                ],
              ],
            ),
          );
        },
      );

  Widget _hero({required int available, required int current}) => HeroSurface(
        style: widget.store.heroStylePreference,
        availableCents: available,
        child: _DashboardHero(
          available: _money(available),
          availableCents: available,
          onCustomize: _customizeHero,
          current: _money(current),
          hideValues: widget.hideValues,
          actions: _BankActions(actions: _quickActions()),
        ),
      );

  Widget? _overdueNotice(List<TransactionRecord> overdue) => overdue.isEmpty
      ? null
      : _OverdueNotice(
          count: overdue.length,
          totalInCents:
              overdue.fold(0, (total, item) => total + item.amountInCents),
          hideValues: widget.hideValues,
          onPressed: widget.onOpenTransactions,
        );

  Widget _essentials({
    required _NextInvoice? invoice,
    required _NextSubscription? subscription,
    required _BudgetSummary? budget,
    required bool cardStyle,
  }) =>
      _EssentialsSection(
        invoice: invoice,
        subscription: subscription,
        budget: budget,
        cardStyle: cardStyle,
        hideValues: widget.hideValues,
        onOpenCards: widget.onOpenCards,
        onOpenSubscriptions: widget.onOpenSubscriptions ?? widget.onOpenReports,
        onOpenBudgets: widget.onOpenBudgets ?? widget.onOpenReports,
      );

  Widget _statementSection(List<TransactionRecord> statement) =>
      _StatementSection(
        items: statement,
        accounts: widget.store.accounts,
        hideValues: widget.hideValues,
        today: _dateOnly(widget.store.clock.now()),
        onSeeAll: widget.onOpenTransactions,
      );

  Widget? _cardsOverview() => widget.store.creditCards.isEmpty
      ? null
      : _CardsOverview(
          cards: widget.store.creditCards,
          purchases: widget.store.cardPurchases,
          now: widget.store.clock.now(),
          hideValues: widget.hideValues,
          onOpenCards: widget.onOpenCards,
        );

  Widget _petCard() => PetCard(store: widget.store);

  List<Widget> _mobileContent(
    BuildContext context, {
    required int available,
    required int current,
    required _NextInvoice? invoice,
    required _NextSubscription? subscription,
    required _BudgetSummary? budget,
    required List<TransactionRecord> expenses,
    required List<TransactionRecord> incomes,
    required List<TransactionRecord> statement,
    required List<TransactionRecord> overdue,
  }) {
    final tokens = OrganizaDesignTokens.of(context);
    final overdueNotice = _overdueNotice(overdue);
    final cards = _cardsOverview();
    return [
      _hero(available: available, current: current),
      if (overdueNotice != null) ...[
        SizedBox(height: tokens.spaceLg),
        overdueNotice,
      ],
      if (_showTip) ...[
        SizedBox(height: tokens.spaceLg),
        _Tip(
          onDismiss: () => setState(() => _tipDismissed = true),
          onAction: widget.onNewAccount,
        ),
      ],
      SizedBox(height: tokens.spaceXl),
      _essentials(
        invoice: invoice,
        subscription: subscription,
        budget: budget,
        cardStyle: true,
      ),
      SizedBox(height: tokens.spaceXl),
      _petCard(),
      if (cards != null) ...[
        SizedBox(height: tokens.spaceXl),
        cards,
      ],
      SizedBox(height: tokens.spaceXl),
      _statementSection(statement),
      SizedBox(height: tokens.spaceXl),
      SpendingBenchmarkCard(
        transactions: widget.store.transactions,
        month: _month,
        hideValues: widget.hideValues,
      ),
      SizedBox(height: tokens.spaceXl),
      _ReportLink(onPressed: widget.onOpenReports),
    ];
  }

  /// Home no formato de app de banco: saldo com ações, indicadores, cartões e
  /// próximos pagamentos; depois extrato, contas e gastos do mês.
  List<Widget> _desktopContent(
    BuildContext context, {
    required int available,
    required int current,
    required _NextInvoice? invoice,
    required _NextSubscription? subscription,
    required _BudgetSummary? budget,
    required List<TransactionRecord> expenses,
    required List<TransactionRecord> incomes,
    required List<TransactionRecord> statement,
    required List<TransactionRecord> overdue,
    required int monthIncome,
    required int monthExpense,
    required int pendingExpense,
  }) {
    final tokens = OrganizaDesignTokens.of(context);
    final overdueNotice = _overdueNotice(overdue);
    final cards = _cardsOverview();
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _hero(available: available, current: current),
        SizedBox(height: tokens.spaceXl),
        _MonthKpis(
          transactions: widget.store.transactions,
          month: _month,
          incomeInCents: monthIncome,
          expenseInCents: monthExpense,
          pendingExpenseInCents: pendingExpense,
          hideValues: widget.hideValues,
        ),
        SizedBox(height: tokens.spaceXl),
        _petCard(),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (overdueNotice != null) ...[
          overdueNotice,
          SizedBox(height: tokens.spaceLg),
        ],
        if (cards != null) ...[
          cards,
          SizedBox(height: tokens.spaceLg),
        ],
        _essentials(
          invoice: invoice,
          subscription: subscription,
          budget: budget,
          cardStyle: false,
        ),
        SizedBox(height: tokens.spaceLg),
        _ReportLink(onPressed: widget.onOpenReports),
      ],
    );
    return [
      if (_showTip) ...[
        _Tip(
          onDismiss: () => setState(() => _tipDismissed = true),
          onAction: widget.onNewAccount,
        ),
        SizedBox(height: tokens.spaceXl),
      ],
      _TwoColumns(
        key: const Key('dashboard-summary-row'),
        left: left,
        right: right,
        moreLeft: _statementSection(statement),
        moreRight: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AccountsOverview(
              accounts: widget.store.accounts,
              transactions: widget.store.transactions,
              hideValues: widget.hideValues,
              onOpenAccounts: widget.onOpenAccounts ?? widget.onNewAccount,
            ),
            SizedBox(height: tokens.spaceXl),
            _PaymentCalendar(store: widget.store, month: _month),
          ],
        ),
      ),
      SizedBox(height: tokens.spaceXl),
      SpendingBenchmarkCard(
        transactions: widget.store.transactions,
        month: _month,
        hideValues: widget.hideValues,
      ),
    ];
  }

  void _customizeHero() => showHeroStylePicker(
        context,
        selected: widget.store.heroStylePreference,
        onChanged: (style) {
          widget.store.saveHeroStylePreference(style);
          if (mounted) setState(() {});
        },
      );

  bool get _showTip => widget.store.accounts.isEmpty && !_tipDismissed;

  List<QuickActionItem> _quickActions() => [
        QuickActionItem(
          icon: Icons.add_rounded,
          label: 'Nova despesa',
          tone: QuickActionTone.brand,
          onPressed: widget.onNewTransaction,
        ),
        QuickActionItem(
          icon: Icons.south_west_rounded,
          label: 'Nova receita',
          tone: QuickActionTone.positive,
          onPressed: widget.onNewIncome ?? widget.onNewTransaction,
        ),
        QuickActionItem(
          icon: Icons.swap_horiz_rounded,
          label: 'Transferir',
          tone: QuickActionTone.brand,
          onPressed: widget.onTransfer ?? widget.onNewTransaction,
        ),
        QuickActionItem(
          icon: Icons.credit_card_outlined,
          label: 'Cartões',
          tone: QuickActionTone.brand,
          onPressed: widget.onOpenCards,
        ),
        QuickActionItem(
          icon: Icons.receipt_long_outlined,
          label: 'Extrato',
          tone: QuickActionTone.neutral,
          onPressed: widget.onOpenTransactions,
        ),
      ];

  String _money(int cents) =>
      widget.hideValues ? '••••••' : FinancialRules.formatBrl(cents);
}

class _PaymentCalendar extends StatefulWidget {
  const _PaymentCalendar({required this.store, required this.month});

  final OrganizaStore store;
  final DateTime month;

  @override
  State<_PaymentCalendar> createState() => _PaymentCalendarState();
}

class _PaymentCalendarState extends State<_PaymentCalendar> {
  int? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final month = widget.month;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final offset = DateTime(month.year, month.month, 1).weekday - 1;
    final selected =
        (_selectedDay ?? widget.store.clock.now().day).clamp(1, days);
    final events = _eventsFor(selected);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ExpansionTile(
        title: const Text('Calendário de pagamentos'),
        subtitle: Text(
            'Contas pendentes, assinaturas e vencimentos de cartões em ${sentenceCase(monthName(month.month))}'),
        leading: const Icon(Icons.calendar_month_outlined),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Row(
            children: const ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom']
                .map((day) => Expanded(
                      child: Center(
                        child: Text(day,
                            style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 7),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: offset + days,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisExtent: 48,
            ),
            itemBuilder: (context, index) {
              if (index < offset) return const SizedBox.shrink();
              final day = index - offset + 1;
              final hasEvents = _eventsFor(day).isNotEmpty;
              final isSelected = day == selected;
              return Semantics(
                button: true,
                selected: isSelected,
                label:
                    '$day de ${monthName(month.month)}${hasEvents ? ', com pagamentos' : ''}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedDay = day),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? scheme.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$day',
                            style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500)),
                        if (hasEvents)
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                                color: scheme.primary, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
                '$selected/${month.month} · ${events.isEmpty ? 'Sem pagamentos previstos' : '${events.length} compromisso${events.length == 1 ? '' : 's'}'}',
                style: Theme.of(context).textTheme.labelLarge),
          ),
          for (final event in events)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(event.$1, color: scheme.primary, size: 20),
              title: Text(event.$2),
            ),
        ],
      ),
    );
  }

  List<(IconData, String)> _eventsFor(int day) {
    final month = widget.month;
    return [
      for (final item in widget.store.transactions)
        if (item.type == TransactionType.expense &&
            !item.isSettled &&
            item.occurredOn.year == month.year &&
            item.occurredOn.month == month.month &&
            item.occurredOn.day == day)
          (Icons.payments_outlined, item.description),
      for (final item in widget.store.subscriptions)
        if (item.isActive &&
            item.billingDay
                    .clamp(1, DateTime(month.year, month.month + 1, 0).day) ==
                day)
          (Icons.autorenew_rounded, item.name),
      for (final item in widget.store.creditCards)
        if (item.dueDay
                .clamp(1, DateTime(month.year, month.month + 1, 0).day) ==
            day)
          (Icons.credit_card_outlined, 'Vencimento: ${item.name}'),
    ];
  }
}

/// Cabeçalho da Visão geral: saudação e o mês atual. Navegar entre meses é
/// papel de Finanças e Relatórios.
class _MonthToolbar extends StatelessWidget {
  const _MonthToolbar({
    required this.month,
    required this.compact,
    required this.hideValues,
    required this.onToggleValues,
    this.greetingName = '',
  });

  final DateTime month;
  final bool compact;
  final bool hideValues;
  final String greetingName;

  /// Só no celular: no desktop o botão fica na barra superior.
  final VoidCallback? onToggleValues;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final label = '${sentenceCase(monthName(month.month))} de ${month.year}';
    final firstName = greetingName.trim().split(RegExp(r'\s+')).first;
    final muted = theme.textTheme.labelLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          firstName.isEmpty ? 'Olá!' : 'Olá, $firstName',
          style: compact
              ? theme.textTheme.titleLarge
              : theme.textTheme.headlineSmall,
        ),
        SizedBox(height: tokens.spaceXs),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Mês atual', style: muted),
            Text('·', style: muted),
            Text(label, style: muted),
          ],
        ),
      ],
    );
    final toggle = onToggleValues;
    return Row(
      children: [
        Expanded(child: title),
        if (toggle != null)
          IconButton(
            tooltip: hideValues ? 'Mostrar valores' : 'Ocultar valores',
            onPressed: toggle,
            icon: Icon(
              hideValues
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
      ],
    );
  }
}

/// Duas colunas lado a lado no desktop largo; empilha em telas estreitas ou
/// com fonte grande.
///
/// [moreLeft] e [moreRight] continuam cada coluna logo abaixo dela no desktop,
/// sem esperar a outra coluna terminar (evita buracos quando uma é mais
/// alta). Empilhado, entram depois de [right], nessa ordem.
class _TwoColumns extends StatelessWidget {
  const _TwoColumns({
    super.key,
    required this.left,
    required this.right,
    this.moreLeft,
    this.moreRight,
  });

  final Widget left;
  final Widget right;
  final Widget? moreLeft;
  final Widget? moreRight;
  static const leftFlex = 3;
  static const rightFlex = 2;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final gap = SizedBox(height: tokens.spaceXl);
    return LayoutBuilder(
      builder: (context, constraints) {
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
        if (constraints.maxWidth < 960 || largeText) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              gap,
              right,
              if (moreLeft != null) ...[gap, moreLeft!],
              if (moreRight != null) ...[gap, moreRight!],
            ],
          );
        }
        Widget column(Widget top, Widget? more) => more == null
            ? top
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [top, gap, more],
              );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: leftFlex, child: column(left, moreLeft)),
            SizedBox(width: tokens.spaceXl),
            Expanded(flex: rightFlex, child: column(right, moreRight)),
          ],
        );
      },
    );
  }
}

class _AccountsOverview extends StatelessWidget {
  const _AccountsOverview({
    required this.accounts,
    required this.transactions,
    required this.hideValues,
    required this.onOpenAccounts,
  });

  final List<Account> accounts;
  final List<TransactionRecord> transactions;
  final bool hideValues;
  final VoidCallback onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final visibleAccounts = accounts.take(4).toList();
    return HairlineSection(
      title: 'Suas contas',
      trailing: TextButton(
        onPressed: onOpenAccounts,
        child: Text(accounts.length > 4
            ? 'Ver todas (${accounts.length})'
            : 'Ver todas'),
      ),
      child: visibleAccounts.isEmpty
          ? const _InlineEmpty(
              icon: Icons.account_balance_outlined,
              text: 'Adicione uma conta para acompanhar os saldos.',
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final largeText =
                    MediaQuery.textScalerOf(context).scale(1) > 1.5;
                final preferredColumns = largeText || constraints.maxWidth < 440
                    ? 1
                    : constraints.maxWidth >= 900
                        ? 4
                        : 2;
                final columns = visibleAccounts.length < preferredColumns
                    ? visibleAccounts.length
                    : preferredColumns;
                final spacing = tokens.spaceMd;
                final itemWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                return Wrap(
                  key: const Key('desktop-account-overview'),
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final account in visibleAccounts)
                      SizedBox(
                        width: itemWidth,
                        child: _AccountBalanceItem(
                          account: account,
                          balanceInCents: FinancialRules.accountBalance(
                            account,
                            transactions,
                          ),
                          hideValues: hideValues,
                          onPressed: onOpenAccounts,
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _AccountBalanceItem extends StatelessWidget {
  const _AccountBalanceItem({
    required this.account,
    required this.balanceInCents,
    required this.hideValues,
    required this.onPressed,
  });

  final Account account;
  final int balanceInCents;
  final bool hideValues;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final value =
        hideValues ? '••••••' : FinancialRules.formatBrl(balanceInCents);
    return Semantics(
      button: true,
      label: '${account.name}, saldo $value'
          '${account.isInvestment ? ', conta de investimento' : ''}. Abrir contas',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tokens.minTapTarget),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
            child: Row(
              children: [
                InstitutionMark(
                  institution: account.institution,
                  customIconKey: account.customIconKey,
                  size: tokens.quickActionDiameter - tokens.spaceMd,
                ),
                SizedBox(width: tokens.spaceSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      SizedBox(height: tokens.spaceXs),
                      Text(
                        account.isInvestment ? '$value · investimento' : value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontFeatures: const [
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.available,
    required this.current,
    required this.hideValues,
    this.availableCents,
    this.onCustomize,
    this.actions,
    this.hint,
  });

  /// Botões redondos de ação, abaixo do saldo (fora da área sem semântica).
  final Widget? actions;

  /// Abre a personalização do card (lápis no canto).
  final VoidCallback? onCustomize;

  final int? availableCents;
  final String available;
  final String current;
  final bool hideValues;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final semanticAvailable = hideValues ? 'valor oculto' : available;
    final semanticCurrent = hideValues ? 'valor oculto' : current;
    final card = Semantics(
      container: true,
      label:
          'Disponível no mês: $semanticAvailable. Saldo atual: $semanticCurrent${hint == null ? '' : '. $hint'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Disponível no mês',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: .3,
                    ),
                  ),
                ),
                if (!largeText) _HeroWalletIcon(tokens: tokens, theme: theme),
                // Espaço do lápis, que fica fora da área sem semântica.
                if (onCustomize != null) const SizedBox(width: 52),
              ],
            ),
            SizedBox(height: tokens.spaceSm),
            _HeroValue(
              value: available,
              cents: hideValues ? null : availableCents,
            ),
            SizedBox(height: tokens.spaceMd),
            if (hint != null)
              Text(hint!, style: theme.textTheme.bodyMedium)
            else
              Wrap(
                spacing: tokens.spaceSm,
                runSpacing: tokens.spaceSm,
                children: [
                  HeroPill(
                    label: 'Saldo atual',
                    value: current,
                    color: tokens.positive,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
    final customize = onCustomize;
    final top = customize == null
        ? card
        : Stack(
            clipBehavior: Clip.none,
            children: [
              card,
              Positioned(
                top: -4,
                right: -6,
                child: IconButton(
                  key: const Key('hero-customize'),
                  tooltip: 'Personalizar card',
                  onPressed: customize,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ),
            ],
          );
    final buttons = actions;
    if (buttons == null || hint != null) return top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        top,
        SizedBox(height: tokens.spaceLg),
        buttons,
      ],
    );
  }
}

/// Etiqueta em pílula com contorno colorido, como "2 People" nas referências.
class HeroPill extends StatelessWidget {
  const HeroPill({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: .10),
        shape: StadiumBorder(
          side: BorderSide(color: color.withValues(alpha: .45)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroWalletIcon extends StatelessWidget {
  const _HeroWalletIcon({required this.tokens, required this.theme});

  final OrganizaDesignTokens tokens;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: .08),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.account_balance_wallet_outlined,
          size: 20,
          color: theme.colorScheme.onSurface,
        ),
      );
}

class _HeroValue extends StatelessWidget {
  const _HeroValue({required this.value, this.cents});

  final String value;

  /// Quando presente, os dígitos do saldo embaralham e assentam ao abrir.
  final int? cents;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -1.4,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final amount = cents;
    if (amount == null) return Text(value, style: style);
    return ShuffleText(FinancialRules.formatBrl(amount), style: style);
  }
}

class HeroSurface extends StatelessWidget {
  const HeroSurface({
    super.key,
    required this.style,
    required this.child,
    this.availableCents = 0,
  });

  /// 'solid', 'glass', 'minimal' ou 'aura' (ver OrganizaStore.heroStyles).
  final String style;
  final Widget child;

  /// Define as cores da Aura: frias no azul, quentes no vermelho.
  final int availableCents;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final padding = EdgeInsets.all(tokens.spaceLg);
    switch (style) {
      case 'glass':
        return GlassSurface(
          tint: Color.lerp(tokens.heroSurfaceStrong, scheme.primary, .06)!,
          radius: tokens.radiusLg,
          strength: .8,
          padding: padding,
          child: child,
        );
      case 'aura':
        // Esfera de gradiente desfocada atrás do saldo, como uma capa de disco.
        final palette = availableCents > 0
            ? 'cool'
            : availableCents < 0
                ? 'warm'
                : 'lime';
        return DecoratedBox(
          key: Key('hero-aura-$palette'),
          decoration: BoxDecoration(
            color: theme.cardTheme.color ?? scheme.surface,
            borderRadius: BorderRadius.circular(tokens.radiusLg),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(tokens.radiusLg),
            child: Stack(
              children: [
                Positioned(
                  right: -24,
                  top: -36,
                  child: Opacity(
                    opacity: theme.brightness == Brightness.dark ? .9 : .8,
                    child: AuraOrb(palette: palette, size: 340),
                  ),
                ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        );
      case 'minimal':
        // Grafite: cartão escuro com borda fina, como o "YOUR TRIP".
        return DecoratedBox(
          key: const Key('hero-minimal'),
          decoration: BoxDecoration(
            color: theme.cardTheme.color ?? scheme.surface,
            borderRadius: BorderRadius.circular(tokens.radiusLg),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Padding(padding: padding, child: child),
        );
      default:
        // Sólido, no estilo dos bancos digitais: uma cor só, texto branco.
        final background = solidHeroColor(scheme.primary);
        const foreground = Colors.white;
        return DecoratedBox(
          key: const Key('hero-solid'),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(tokens.radiusLg),
          ),
          child: Theme(
            data: theme.copyWith(
              textTheme: theme.textTheme.apply(
                bodyColor: foreground,
                displayColor: foreground,
              ),
              colorScheme: scheme.copyWith(
                primary: foreground,
                onSurface: foreground,
                onSurfaceVariant: foreground.withValues(alpha: .8),
              ),
              dividerTheme: theme.dividerTheme.copyWith(
                color: foreground.withValues(alpha: .25),
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        );
    }
  }
}

/// Cor do card sólido: a cor de destaque, escurecida até o texto branco
/// ficar legível (contraste mínimo de 4,5:1).
Color solidHeroColor(Color accent) {
  var color = accent;
  for (var i = 0; i < 12 && _contrastWithWhite(color) < 4.5; i++) {
    color = Color.lerp(color, Colors.black, .12)!;
  }
  return color;
}

double _contrastWithWhite(Color color) =>
    1.05 / (color.computeLuminance() + .05);

class _Tip extends StatelessWidget {
  const _Tip({required this.onDismiss, required this.onAction});

  final VoidCallback onDismiss;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lightbulb_outline_rounded,
          color: Theme.of(context).colorScheme.primary,
        ),
        SizedBox(width: tokens.spaceSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Faça sua primeira conta',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: tokens.spaceXs),
              const Text(
                'Assim você acompanha seu saldo desde o primeiro lançamento.',
              ),
              Wrap(
                spacing: tokens.spaceSm,
                children: [
                  TextButton(
                    onPressed: onAction,
                    child: const Text('Criar conta'),
                  ),
                  TextButton(
                    onPressed: onDismiss,
                    child: const Text('Dispensar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({
    required this.onNewAccount,
    required this.onNewTransaction,
  });

  final VoidCallback onNewAccount;
  final VoidCallback onNewTransaction;

  @override
  Widget build(BuildContext context) => HairlineSection(
        title: 'Comece pelo básico',
        child: Wrap(
          spacing: OrganizaDesignTokens.of(context).spaceSm,
          runSpacing: OrganizaDesignTokens.of(context).spaceSm,
          children: [
            FilledButton.icon(
              onPressed: onNewAccount,
              icon: const Icon(Icons.account_balance_outlined),
              label: const Text('Criar primeira conta'),
            ),
            OutlinedButton.icon(
              onPressed: onNewTransaction,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Registrar primeiro lançamento'),
            ),
          ],
        ),
      );
}

class _OverdueNotice extends StatelessWidget {
  const _OverdueNotice({
    required this.count,
    required this.totalInCents,
    required this.hideValues,
    required this.onPressed,
  });

  final int count;
  final int totalInCents;
  final bool hideValues;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final label = count == 1 ? '1 conta atrasada' : '$count contas atrasadas';
    final value =
        hideValues ? '••••••' : FinancialRules.formatBrl(totalInCents);
    return Semantics(
      button: true,
      label: '$label, total $value. Ver lançamentos',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(tokens.radiusSm),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              SizedBox(width: tokens.spaceSm),
              Expanded(
                child: Text(
                  '$label · $value',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _EssentialsSection extends StatelessWidget {
  const _EssentialsSection({
    required this.invoice,
    required this.subscription,
    required this.budget,
    required this.cardStyle,
    required this.hideValues,
    required this.onOpenCards,
    required this.onOpenSubscriptions,
    required this.onOpenBudgets,
  });

  final _NextInvoice? invoice;
  final _NextSubscription? subscription;
  final _BudgetSummary? budget;
  final bool cardStyle;
  final bool hideValues;
  final VoidCallback onOpenCards;
  final VoidCallback onOpenSubscriptions;
  final VoidCallback onOpenBudgets;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final rows = Column(
      children: [
        _EssentialRow(
          icon: Icons.credit_card_outlined,
          label: 'Próxima fatura',
          description: invoice == null
              ? 'Adicione um cartão para acompanhar'
              : '${invoice!.card.name} · vence em ${shortDate(invoice!.dueDate)}',
          value: invoice == null
              ? null
              : _visibleMoney(invoice!.amountInCents, hideValues),
          cardStyle: cardStyle,
          onPressed: onOpenCards,
        ),
        _EssentialRow(
          icon: Icons.autorenew_rounded,
          label: 'Próxima assinatura',
          description: subscription == null
              ? 'Nenhuma assinatura ativa'
              : '${subscription!.subscription.name} · ${shortDate(subscription!.billingDate)}',
          value: subscription == null
              ? null
              : _visibleMoney(
                  subscription!.subscription.amountInCents,
                  hideValues,
                ),
          cardStyle: cardStyle,
          onPressed: onOpenSubscriptions,
        ),
        _EssentialRow(
          icon: Icons.donut_small_rounded,
          label: 'Orçamento do mês',
          description: budget == null
              ? 'Defina limites para saber quanto ainda pode gastar'
              : '${budget!.usedPercent}% do limite utilizado',
          value: budget == null
              ? null
              : 'Restam ${_visibleMoney(budget!.remainingInCents, hideValues)}',
          progress: budget?.progress,
          cardStyle: cardStyle,
          onPressed: onOpenBudgets,
        ),
      ],
    );
    if (!cardStyle) {
      return HairlineSection(title: 'Próximos passos', child: rows);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Próximos passos', style: Theme.of(context).textTheme.titleLarge),
        SizedBox(height: tokens.spaceMd),
        rows,
      ],
    );
  }
}

class _EssentialRow extends StatelessWidget {
  const _EssentialRow({
    required this.icon,
    required this.label,
    required this.description,
    required this.value,
    required this.cardStyle,
    required this.onPressed,
    this.progress,
  });

  final IconData icon;
  final String label;
  final String description;
  final String? value;
  final bool cardStyle;
  final VoidCallback onPressed;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        SizedBox(height: tokens.spaceXs),
        Text(description, style: Theme.of(context).textTheme.bodySmall),
        if (largeText && value != null) ...[
          SizedBox(height: tokens.spaceXs),
          Text(value!, style: Theme.of(context).textTheme.labelLarge),
        ],
        if (progress != null) ...[
          SizedBox(height: tokens.spaceSm),
          LinearProgressIndicator(
            value: progress,
            minHeight: tokens.hairlineThickness * 4,
            borderRadius: BorderRadius.circular(tokens.radiusSm),
          ),
        ],
      ],
    );
    final row = Semantics(
      button: true,
      label: '$label. $description${value == null ? '' : '. $value'}',
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(
          cardStyle ? tokens.radiusMd : tokens.radiusSm,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tokens.minTapTarget),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: tokens.spaceMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                SizedBox(width: tokens.spaceSm),
                Expanded(child: details),
                if (!largeText && value != null) ...[
                  SizedBox(width: tokens.spaceSm),
                  Flexible(
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
                SizedBox(width: tokens.spaceXs),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
    if (!cardStyle) return row;
    return Padding(
      padding: EdgeInsets.only(bottom: tokens.spaceSm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.spaceMd),
          child: row,
        ),
      ),
    );
  }
}

class _RecentTransactionRow extends StatelessWidget {
  const _RecentTransactionRow({
    required this.item,
    required this.account,
    required this.hideValues,
  });

  final TransactionRecord item;
  final Account? account;
  final bool hideValues;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final income = item.type == TransactionType.income;
    final value = hideValues
        ? '••••••'
        : '${income ? '+' : '−'}${FinancialRules.formatBrl(item.amountInCents)}';
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    return Semantics(
      label:
          '${income ? 'Entrada' : 'Despesa'}: ${item.description}, ${shortDate(item.occurredOn)}, $value',
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tokens.spaceSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InstitutionMark(
              institution: account?.institution ?? AccountInstitution.generic,
              customIconKey: account?.customIconKey,
              size: tokens.quickActionDiameter - tokens.spaceMd,
            ),
            SizedBox(width: tokens.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.description.isEmpty ? item.category : item.description,
                    maxLines: largeText ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  SizedBox(height: tokens.spaceXs),
                  Text(
                    '${shortDate(item.occurredOn)} · ${account?.name ?? item.category}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (largeText) ...[
                    SizedBox(height: tokens.spaceXs),
                    _TransactionValue(value: value, income: income),
                  ],
                ],
              ),
            ),
            if (!largeText) ...[
              SizedBox(width: tokens.spaceSm),
              _TransactionValue(value: value, income: income),
            ],
          ],
        ),
      ),
    );
  }
}

class _TransactionValue extends StatelessWidget {
  const _TransactionValue({required this.value, required this.income});

  final String value;
  final bool income;

  @override
  Widget build(BuildContext context) => Text(
        value,
        textAlign: TextAlign.end,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: income
                  ? OrganizaDesignTokens.of(context).positive
                  : Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
      );
}

class _ReportLink extends StatelessWidget {
  const _ReportLink({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.query_stats_rounded),
          label: const Text('Ver relatório mensal completo'),
        ),
      );
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
          SizedBox(width: OrganizaDesignTokens.of(context).spaceSm),
          Expanded(child: Text(text)),
        ],
      );
}

class _NextInvoice {
  const _NextInvoice({
    required this.card,
    required this.dueDate,
    required this.amountInCents,
  });

  final CreditCard card;
  final DateTime dueDate;
  final int amountInCents;
}

class _NextSubscription {
  const _NextSubscription({
    required this.subscription,
    required this.billingDate,
  });

  final Subscription subscription;
  final DateTime billingDate;
}

class _BudgetSummary {
  const _BudgetSummary({
    required this.remainingInCents,
    required this.progress,
  });

  final int remainingInCents;
  final double progress;
  int get usedPercent => (progress * 100).round();
}

_NextInvoice? _nextInvoice(OrganizaStore store, DateTime reference) {
  _NextInvoice? result;
  for (final card in store.creditCards) {
    var dueDate = _safeDate(reference.year, reference.month, card.dueDay);
    if (dueDate.isBefore(_dateOnly(reference))) {
      dueDate = _safeDate(reference.year, reference.month + 1, card.dueDay);
    }
    final closingMonthOffset = card.dueDay > card.closingDay ? 0 : -1;
    final closingDate = _safeDate(
      dueDate.year,
      dueDate.month + closingMonthOffset,
      card.closingDay,
    );
    final candidate = _NextInvoice(
      card: card,
      dueDate: dueDate,
      amountInCents: CreditCardRules.currentInvoiceTotal(
        card,
        store.cardPurchases,
        closingDate,
      ),
    );
    if (result == null || candidate.dueDate.isBefore(result.dueDate)) {
      result = candidate;
    }
  }
  return result;
}

_NextSubscription? _nextSubscription(
  Iterable<Subscription> subscriptions,
  DateTime reference,
) {
  _NextSubscription? result;
  for (final subscription in subscriptions.where((item) => item.isActive)) {
    var billingDate =
        _safeDate(reference.year, reference.month, subscription.billingDay);
    if (billingDate.isBefore(_dateOnly(reference))) {
      billingDate = _safeDate(
        reference.year,
        reference.month + 1,
        subscription.billingDay,
      );
    }
    final candidate = _NextSubscription(
      subscription: subscription,
      billingDate: billingDate,
    );
    if (result == null || candidate.billingDate.isBefore(result.billingDate)) {
      result = candidate;
    }
  }
  return result;
}

_BudgetSummary? _budgetSummary(OrganizaStore store, DateTime month) {
  final budgets = store.budgets
      .where((item) => item.year == month.year && item.month == month.month)
      .toList();
  if (budgets.isEmpty) return null;
  final limit = budgets.fold(0, (total, item) => total + item.limitInCents);
  final spent = budgets.fold(
    0,
    (total, item) =>
        total + FinancialRules.budgetSpent(item, store.transactions),
  );
  final remaining = limit - spent;
  return _BudgetSummary(
    remainingInCents: remaining < 0 ? 0 : remaining,
    progress: limit <= 0 ? 0 : (spent / limit).clamp(0, 1).toDouble(),
  );
}

List<TransactionRecord> _monthTransactions(
  Iterable<TransactionRecord> source,
  DateTime month,
) =>
    source
        .where((item) =>
            item.occurredOn.year == month.year &&
            item.occurredOn.month == month.month)
        .toList();

List<TransactionRecord> _recentTransactions(
  Iterable<TransactionRecord> source,
  TransactionType type,
) {
  final result =
      source.where((item) => item.type == type && item.isSettled).toList()
        ..sort((a, b) {
          final byDate = b.occurredOn.compareTo(a.occurredOn);
          return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
        });
  return result.take(5).toList();
}

Account? _findAccount(Iterable<Account> accounts, String id) {
  for (final account in accounts) {
    if (account.id == id) return account;
  }
  return null;
}

String _visibleMoney(int cents, bool hideValues) =>
    hideValues ? '••••••' : FinancialRules.formatBrl(cents);

DateTime _referenceForMonth(DateTime month, DateTime today) =>
    month.year == today.year && month.month == today.month
        ? today
        : DateTime(month.year, month.month);

DateTime _safeDate(int year, int month, int day) {
  final normalized = DateTime(year, month);
  final lastDay = DateTime(normalized.year, normalized.month + 1, 0).day;
  return DateTime(normalized.year, normalized.month, day.clamp(1, lastDay));
}

DateTime _monthStart(DateTime value) => DateTime(value.year, value.month);
DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Lançamentos do mês para o extrato: entradas, saídas e transferências,
/// do mais recente ao mais antigo.
List<TransactionRecord> _statementItems(Iterable<TransactionRecord> source) =>
    source.toList()
      ..sort((a, b) {
        final byDate = b.occurredOn.compareTo(a.occurredOn);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });

/// Fileira de botões redondos de ação do cartão de saldo.
class _BankActions extends StatelessWidget {
  const _BankActions({required this.actions});

  final List<QuickActionItem> actions;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Ações rápidas',
        child: Wrap(
          key: const Key('desktop-quick-actions'),
          spacing: 4,
          runSpacing: 8,
          children: [
            for (final (index, action) in actions.indexed)
              BankActionButton(
                key: ValueKey('desktop-action-${action.label}'),
                icon: action.icon,
                label: action.label,
                primary: index == 0,
                onPressed: action.onPressed,
              ),
          ],
        ),
      );
}

/// Indicadores do mês com contador, tendência e minigráfico de 6 meses.
class _MonthKpis extends StatelessWidget {
  const _MonthKpis({
    required this.transactions,
    required this.month,
    required this.incomeInCents,
    required this.expenseInCents,
    required this.pendingExpenseInCents,
    required this.hideValues,
  });

  final List<TransactionRecord> transactions;
  final DateTime month;
  final int incomeInCents;
  final int expenseInCents;
  final int pendingExpenseInCents;
  final bool hideValues;

  List<int> _history(TransactionType type) => [
        for (var offset = 5; offset >= 0; offset--)
          FinancialRules.monthTotal(
            transactions,
            DateTime(month.year, month.month - offset),
            type,
          ),
      ];

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final incomes = _history(TransactionType.income);
    final expenses = _history(TransactionType.expense);
    final results = [
      for (var i = 0; i < incomes.length; i++) incomes[i] - expenses[i],
    ];
    final result = incomeInCents - expenseInCents;
    final tiles = [
      KpiTile(
        icon: Icons.south_west_rounded,
        label: 'Entradas',
        value: incomeInCents,
        format: (v) => FinancialRules.formatBrl(v, signed: true),
        color: tokens.positive,
        caption: 'recebidas no mês',
        history: incomes,
        hideValues: hideValues,
      ),
      KpiTile(
        icon: Icons.north_east_rounded,
        label: 'Saídas',
        value: expenseInCents,
        format: (v) => FinancialRules.formatBrl(-v),
        color: scheme.error,
        caption: 'pagas no mês',
        history: expenses,
        invertTrend: true,
        hideValues: hideValues,
      ),
      KpiTile(
        icon: result >= 0
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded,
        label: 'Resultado',
        value: result,
        format: (v) => FinancialRules.formatBrl(v, signed: true),
        color: result >= 0 ? tokens.positive : scheme.error,
        caption: 'entradas menos saídas',
        history: results,
        hideValues: hideValues,
      ),
      KpiTile(
        icon: Icons.schedule_rounded,
        label: 'A pagar',
        value: pendingExpenseInCents,
        format: FinancialRules.formatBrl,
        color: tokens.warning,
        caption: 'pendentes até o fim do mês',
        hideValues: hideValues,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Movimento do mês',
            style: Theme.of(context).textTheme.titleMedium),
        SizedBox(height: tokens.spaceMd),
        LayoutBuilder(
          builder: (context, constraints) {
            final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
            final columns = largeText || constraints.maxWidth < 560 ? 2 : 4;
            const spacing = 12.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              key: const Key('desktop-month-summary'),
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final tile in tiles) SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Extrato do mês agrupado por dia, como no app do banco.
class _StatementSection extends StatelessWidget {
  const _StatementSection({
    required this.items,
    required this.accounts,
    required this.hideValues,
    required this.today,
    required this.onSeeAll,
  });

  final List<TransactionRecord> items;
  final List<Account> accounts;
  final bool hideValues;
  final DateTime today;
  final VoidCallback onSeeAll;

  static const _limit = 6;

  String _dayLabel(DateTime day) {
    final date = _dateOnly(day);
    if (date == today) return 'Hoje';
    if (date == today.subtract(const Duration(days: 1))) return 'Ontem';
    return '${date.day} de ${monthName(date.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = items.take(_limit).toList();
    final children = <Widget>[];
    DateTime? currentDay;
    for (final item in visible) {
      final day = _dateOnly(item.occurredOn);
      if (day != currentDay) {
        currentDay = day;
        children.add(Padding(
          padding: EdgeInsets.only(top: children.isEmpty ? 0 : 12, bottom: 2),
          child: Text(
            _dayLabel(day),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: .4,
            ),
          ),
        ));
      }
      children.add(_RecentTransactionRow(
        item: item,
        account: _findAccount(accounts, item.accountId),
        hideValues: hideValues,
      ));
    }
    return HairlineSection(
      title: 'Extrato do mês',
      trailing: items.isEmpty
          ? null
          : ExpandingIconButton(
              key: const Key('statement-see-all'),
              icon: Icons.arrow_forward_rounded,
              label: 'Ver extrato completo',
              onPressed: onSeeAll,
            ),
      child: items.isEmpty
          ? const _InlineEmpty(
              icon: Icons.receipt_long_outlined,
              text: 'Nenhum lançamento neste mês.',
            )
          : Column(
              key: const Key('dashboard-statement'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
    );
  }
}

/// Seus cartões: mini cartão, fatura atual e limite disponível.
class _CardsOverview extends StatefulWidget {
  const _CardsOverview({
    required this.cards,
    required this.purchases,
    required this.now,
    required this.hideValues,
    required this.onOpenCards,
  });

  final List<CreditCard> cards;
  final List<CardPurchase> purchases;
  final DateTime now;
  final bool hideValues;
  final VoidCallback onOpenCards;

  @override
  State<_CardsOverview> createState() => _CardsOverviewState();
}

class _CardsOverviewState extends State<_CardsOverview> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cards = widget.cards;
    final index = _selected.clamp(0, cards.length - 1);
    final card = cards[index];
    final now = widget.now;
    final invoice =
        CreditCardRules.currentInvoiceTotal(card, widget.purchases, now);
    final available =
        CreditCardRules.availableLimit(card, widget.purchases, now);
    final usage = CreditCardRules.usageRatio(card, widget.purchases, now);
    final today = _dateOnly(now);
    var due = _safeDate(today.year, today.month, card.dueDay);
    if (due.isBefore(today)) {
      due = _safeDate(today.year, today.month + 1, card.dueDay);
    }
    var closing = _safeDate(today.year, today.month, card.closingDay);
    if (closing.isBefore(today)) {
      closing = _safeDate(today.year, today.month + 1, card.closingDay);
    }
    final daysToDue = due.difference(today).inDays;
    String dayMonth(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
    final figures = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final usageColor = usage > .8
        ? scheme.error
        : usage > .5
            ? const Color(0xFFF5A524)
            : scheme.primary;
    return HairlineSection(
      title: 'Seus cartões',
      trailing: ExpandingIconButton(
        icon: Icons.arrow_forward_rounded,
        label: 'Ver cartões',
        onPressed: widget.onOpenCards,
      ),
      child: Column(
        key: const Key('dashboard-cards'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardWallet(
            count: cards.length,
            selected: index,
            onSelected: (value) => setState(() => _selected = value),
            labelBuilder: (i) =>
                'Cartão ${cards[i].name}, final ${cards[i].lastFour}',
            faceBuilder: (context, i, front, inset) => front
                ? TiltableCreditCard(
                    card: cards[i],
                    hideValues: widget.hideValues,
                    bottomInset: inset,
                  )
                : CreditCardVisual(
                    card: cards[i],
                    hideValues: widget.hideValues,
                  ),
          ),
          const SizedBox(height: 16),
          FadeThroughSwitcher(
            child: Column(
              key: ValueKey('wallet-details-${card.id}'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Fatura atual',
                              style: theme.textTheme.bodySmall),
                          Text(
                            _visibleMoney(invoice, widget.hideValues),
                            style: figures,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Disponível', style: theme.textTheme.bodySmall),
                        Text(
                          _visibleMoney(available, widget.hideValues),
                          style: figures,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AnimatedBar(value: usage, color: usageColor, height: 6),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.hideValues
                            ? 'Limite usado'
                            : '${(usage * 100).round()}% do limite usado',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      widget.hideValues
                          ? 'Limite ••••••'
                          : 'Limite ${FinancialRules.formatBrl(card.limitInCents)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _CardDateChip(
                      icon: Icons.lock_clock_outlined,
                      label: 'Fecha ${dayMonth(closing)}',
                    ),
                    _CardDateChip(
                      key: const Key('card-due-chip'),
                      icon: Icons.event_outlined,
                      label: daysToDue == 0
                          ? 'Vence hoje'
                          : daysToDue == 1
                              ? 'Vence amanhã'
                              : 'Vence ${dayMonth(due)}',
                      highlight: daysToDue <= 3 && invoice > 0,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('card-open-invoice'),
                  onPressed: widget.onOpenCards,
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('Ver fatura e compras'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardDateChip extends StatelessWidget {
  const _CardDateChip({
    super.key,
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = highlight ? scheme.error : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (highlight ? scheme.error : scheme.surfaceContainerHighest)
            .withValues(alpha: highlight ? .12 : .5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: highlight ? scheme.error : null)),
      ]),
    );
  }
}
