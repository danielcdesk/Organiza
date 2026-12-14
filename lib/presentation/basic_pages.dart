import 'package:clock/clock.dart';
import 'dart:io';

import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../core/app_constants.dart';
import '../domain/financial_rules.dart';
import '../domain/models.dart';
import 'budgets_page.dart';
import 'dashboard_page.dart' show HeroPill, HeroSurface;
import 'organiza_theme.dart';
import 'icon_gallery.dart';
import 'bank_widgets.dart';
import 'shared_widgets.dart';
import '../services/local_image_service.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onAdd,
    required this.onDelete,
    required this.onSettledChanged,
    this.onEdit,
    this.onNewIncome,
    this.onTransfer,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;
  final void Function(String id, bool value) onSettledChanged;
  final ValueChanged<TransactionRecord>? onEdit;

  /// Abre o lançamento já como receita; sem ele, usa [onAdd].
  final VoidCallback? onNewIncome;

  /// Abre o lançamento já como transferência; sem ele, usa [onAdd].
  final VoidCallback? onTransfer;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionType? _filter;
  var _query = '';
  var _pendingOnly = false;
  DateTime? _month = DateTime(clock.now().year, clock.now().month);
  String? _accountId;
  bool _largestFirst = false;
  int _visibleCount = 50;
  bool _searchOpen = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _isCurrentMonth {
    final now = clock.now();
    return _month != null &&
        _month!.year == now.year &&
        _month!.month == now.month;
  }

  bool get _hasFilters =>
      _filter != null ||
      _query.isNotEmpty ||
      _pendingOnly ||
      _accountId != null ||
      _largestFirst ||
      !_isCurrentMonth;

  void _resetFilters() => setState(() {
        _filter = null;
        _query = '';
        _search.clear();
        _searchOpen = false;
        _pendingOnly = false;
        _accountId = null;
        _largestFirst = false;
        _visibleCount = 50;
        _month = DateTime(clock.now().year, clock.now().month);
      });

  Future<void> _chooseMonth() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _month ?? clock.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Escolha uma data do mês desejado',
    );
    if (date != null) {
      setState(() => _month = DateTime(date.year, date.month));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final filtered = widget.store.transactions.where((item) {
      final matchesType = _filter == null || item.type == _filter;
      final matchesStatus = !_pendingOnly || !item.isSettled;
      final matchesMonth = _month == null ||
          (item.occurredOn.year == _month!.year &&
              item.occurredOn.month == _month!.month);
      final matchesAccount = _accountId == null ||
          item.accountId == _accountId ||
          item.destinationAccountId == _accountId;
      final needle = _query.toLowerCase();
      final matchesQuery = needle.isEmpty ||
          item.description.toLowerCase().contains(needle) ||
          item.category.toLowerCase().contains(needle) ||
          item.subcategory.toLowerCase().contains(needle);
      return matchesType &&
          matchesStatus &&
          matchesQuery &&
          matchesMonth &&
          matchesAccount;
    }).toList()
      ..sort((a, b) {
        if (_largestFirst) {
          final amount = b.amountInCents.compareTo(a.amountInCents);
          if (amount != 0) return amount;
        }
        final date = b.occurredOn.compareTo(a.occurredOn);
        if (date != 0) return date;
        return b.createdAt.compareTo(a.createdAt);
      });
    if (widget.store.classicLayout) return _buildClassic(filtered);
    final incomes = filtered
        .where((t) => t.isSettled && t.type == TransactionType.income)
        .fold(0, (sum, t) => sum + t.amountInCents);
    final expenses = filtered
        .where((t) => t.isSettled && t.type == TransactionType.expense)
        .fold(0, (sum, t) => sum + t.amountInCents);
    final pending = filtered.where((t) => !t.isSettled).length;
    final searchField = TextField(
      key: const Key('finance-search'),
      controller: _search,
      autofocus: _query.isEmpty,
      onChanged: (value) => setState(() => _query = value.trim()),
      decoration: const InputDecoration(
        hintText: 'Buscar descrição, categoria ou subcategoria',
        prefixIcon: Icon(Icons.search_rounded),
      ).copyWith(
        suffixIcon: IconButton(
          tooltip: 'Fechar busca',
          onPressed: () => setState(() {
            _search.clear();
            _query = '';
            _searchOpen = false;
          }),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
    );
    return _Page(
      heading: const PageHeading(
        eyebrow: 'Bancos e carteiras',
        title: 'Movimentações',
        description: 'Encontre cada lançamento. Entenda cada movimento.',
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroSurface(
            key: const Key('finance-hero'),
            style: widget.store.heroStylePreference,
            availableCents: incomes - expenses,
            child: _FinanceHero(
              month: _month,
              resultCents: incomes - expenses,
              incomeCents: incomes,
              expenseCents: expenses,
              pendingCount: pending,
              hideValues: widget.hideValues,
              onPreviousMonth: () => setState(() {
                final current = _month ?? clock.now();
                _month = DateTime(current.year, current.month - 1);
              }),
              onNextMonth: () => setState(() {
                final current = _month ?? clock.now();
                _month = DateTime(current.year, current.month + 1);
              }),
              onChooseMonth: _chooseMonth,
              onNewExpense: widget.onAdd,
              onNewIncome: widget.onNewIncome ?? widget.onAdd,
              onTransfer: widget.onTransfer ?? widget.onAdd,
            ),
          ),
          SizedBox(height: tokens.spaceLg),
          _FinanceFilterBar(
            filter: _filter,
            onFilter: (value) => setState(() => _filter = value),
            pendingOnly: _pendingOnly,
            onPending: (value) => setState(() => _pendingOnly = value),
            allPeriod: _month == null,
            onAllPeriod: (value) => setState(() => _month =
                value ? null : DateTime(clock.now().year, clock.now().month)),
            accountId: _accountId,
            accounts: widget.store.accounts,
            onAccountChanged: (value) =>
                setState(() => _accountId = value == '' ? null : value),
            largestFirst: _largestFirst,
            onSort: () => setState(() => _largestFirst = !_largestFirst),
            searchOpen: _searchOpen || _query.isNotEmpty,
            onSearch: () => setState(() => _searchOpen = true),
            showReset: _hasFilters,
            onReset: _resetFilters,
          ),
          if (_searchOpen || _query.isNotEmpty) ...[
            SizedBox(height: tokens.spaceSm),
            searchField,
          ],
          SizedBox(height: tokens.spaceLg),
          HairlineSection(
            title: 'Histórico',
            trailing: _ResultCount(count: filtered.length),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (filtered.isEmpty)
                  _TransactionEmptyResult(
                    hasTransactions: widget.store.transactions.isNotEmpty,
                    onAdd: widget.onAdd,
                    onReset: _resetFilters,
                  )
                else
                  ..._buildHistory(filtered.take(_visibleCount).toList()),
                if (filtered.length > _visibleCount)
                  Padding(
                    padding: EdgeInsets.only(top: tokens.spaceMd),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => setState(() => _visibleCount += 50),
                        child: Text(
                            'Mostrar mais (${filtered.length - _visibleCount} restantes)'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Layout clássico: resumo em faixa, caixa de filtros e histórico corrido.
  Widget _buildClassic(List<TransactionRecord> filtered) {
    return _Page(
      heading: PageHeading(
        eyebrow: 'Bancos e carteiras',
        title: 'Movimentações',
        description: 'Encontre cada lançamento. Entenda cada movimento.',
        actions: [_primaryAction('Nova transação', widget.onAdd)],
      ),
      content: Column(
        children: [
          _TransactionFlowSummary(
              transactions: filtered, hideValues: widget.hideValues),
          SizedBox(height: OrganizaDesignTokens.of(context).spaceMd),
          _TransactionScopeBar(
            month: _month,
            accountId: _accountId,
            accounts: widget.store.accounts,
            onPreviousMonth: () => setState(() {
              final current = _month ?? clock.now();
              _month = DateTime(current.year, current.month - 1);
            }),
            onNextMonth: () => setState(() {
              final current = _month ?? clock.now();
              _month = DateTime(current.year, current.month + 1);
            }),
            onChooseMonth: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _month ?? clock.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100, 12, 31),
                helpText: 'Escolha uma data do mês desejado',
              );
              if (date != null) {
                setState(() => _month = DateTime(date.year, date.month));
              }
            },
            onAccountChanged: (value) =>
                setState(() => _accountId = value == '' ? null : value),
            onAllPeriodChanged: (value) => setState(() => _month =
                value ? null : DateTime(clock.now().year, clock.now().month)),
            onReset: _resetFilters,
          ),
          SizedBox(height: OrganizaDesignTokens.of(context).spaceLg),
          HairlineSection(
            title: 'Histórico',
            trailing: _ResultCount(count: filtered.length),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TransactionFilters(
                  filter: _filter,
                  onFilter: (value) => setState(() => _filter = value),
                  pendingOnly: _pendingOnly,
                  onPending: (value) => setState(() => _pendingOnly = value),
                ),
                SizedBox(height: OrganizaDesignTokens.of(context).spaceMd),
                LayoutBuilder(builder: (context, constraints) {
                  final search = TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Buscar descrição, categoria ou subcategoria',
                      prefixIcon: Icon(Icons.search_rounded),
                    ).copyWith(
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpar busca',
                              onPressed: () => setState(() {
                                _search.clear();
                                _query = '';
                              }),
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  );
                  final sort = OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _largestFirst = !_largestFirst),
                    icon: const Icon(Icons.sort_rounded),
                    label: Text(_largestFirst
                        ? 'Maior valor primeiro'
                        : 'Mais recentes primeiro'),
                  );
                  if (constraints.maxWidth < 720) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        search,
                        SizedBox(
                            height: OrganizaDesignTokens.of(context).spaceSm),
                        Align(alignment: Alignment.centerLeft, child: sort),
                      ],
                    );
                  }
                  return Row(children: [
                    Expanded(child: search),
                    SizedBox(width: OrganizaDesignTokens.of(context).spaceMd),
                    sort,
                  ]);
                }),
                SizedBox(height: OrganizaDesignTokens.of(context).spaceSm),
                if (filtered.isEmpty)
                  _TransactionEmptyResult(
                    hasTransactions: widget.store.transactions.isNotEmpty,
                    onAdd: widget.onAdd,
                    onReset: _resetFilters,
                  )
                else
                  ..._buildClassicRows(filtered.take(_visibleCount).toList()),
                if (filtered.length > _visibleCount)
                  Padding(
                    padding: EdgeInsets.only(
                        top: OrganizaDesignTokens.of(context).spaceMd),
                    child: TextButton(
                      onPressed: () => setState(() => _visibleCount += 50),
                      child: Text(
                          'Mostrar mais (${filtered.length - _visibleCount} restantes)'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildClassicRows(List<TransactionRecord> items) {
    final rows = <Widget>[];
    DateTime? previous;
    for (final item in items) {
      final current = item.occurredOn;
      final newMonth = previous == null ||
          previous.year != current.year ||
          previous.month != current.month;
      final newDay =
          previous == null || !DateUtils.isSameDay(previous, current);
      if (!_largestFirst) {
        if (newMonth) {
          rows.add(Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Text(
              '${sentenceCase(monthName(current.month))} ${current.year}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ));
        }
        if (newDay) {
          rows.add(Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 3),
            child: Text(
              shortDate(current),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ));
        }
      }
      rows.add(TransactionListRow(
        item: item,
        account: widget.store.accounts
            .where((account) => account.id == item.accountId)
            .firstOrNull,
        hideValues: widget.hideValues,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              label:
                  item.isSettled ? 'Marcar como pendente' : 'Marcar como pago',
              child: IconButton(
                tooltip: item.isSettled
                    ? 'Marcar como pendente'
                    : 'Marcar como pago',
                onPressed: () =>
                    widget.onSettledChanged(item.id, !item.isSettled),
                icon: Icon(
                  item.isSettled
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
                  color: item.isSettled
                      ? OrganizaDesignTokens.of(context).positive
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Ações do lançamento',
              child: PopupMenuButton<String>(
                tooltip: 'Ações do lançamento',
                onSelected: (value) => value == 'edit'
                    ? widget.onEdit?.call(item)
                    : widget.onDelete(item.id),
                itemBuilder: (_) => [
                  if (widget.onEdit != null)
                    const PopupMenuItem(
                        value: 'edit', child: Text('Editar lançamento')),
                  const PopupMenuItem(
                      value: 'delete', child: Text('Excluir lançamento')),
                ],
              ),
            ),
          ],
        ),
      ));
      previous = current;
    }
    return rows;
  }

  /// Agrupa os lançamentos em blocos por dia, com o total líquido do dia.
  /// Na ordem por valor, mostra um bloco só, sem separar por data.
  List<Widget> _buildHistory(List<TransactionRecord> items) {
    if (_largestFirst) {
      return [_DayBlock(title: null, totalLabel: null, rows: items.map(_row))];
    }
    final widgets = <Widget>[];
    var index = 0;
    DateTime? previousMonth;
    while (index < items.length) {
      final day = items[index].occurredOn;
      final group = <TransactionRecord>[];
      while (index < items.length &&
          DateUtils.isSameDay(items[index].occurredOn, day)) {
        group.add(items[index]);
        index++;
      }
      if (previousMonth == null ||
          previousMonth.year != day.year ||
          previousMonth.month != day.month) {
        widgets.add(Padding(
          padding: EdgeInsets.only(
            top: widgets.isEmpty ? 4 : 14,
            bottom: 8,
          ),
          child: Text(
            '${sentenceCase(monthName(day.month))} ${day.year}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ));
        previousMonth = day;
      }
      final net = group.fold(
        0,
        (sum, item) => switch (item.type) {
          TransactionType.income => sum + item.amountInCents,
          TransactionType.expense => sum - item.amountInCents,
          TransactionType.transfer => sum,
        },
      );
      widgets.add(_DayBlock(
        title: _dayLabel(day),
        totalLabel: widget.hideValues
            ? '••••••'
            : '${net > 0 ? '+' : ''}${FinancialRules.formatBrl(net)}',
        rows: group.map(_row),
      ));
    }
    return widgets;
  }

  String _dayLabel(DateTime day) {
    final today = clock.now();
    if (DateUtils.isSameDay(day, today)) return 'Hoje · ${shortDate(day)}';
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    if (DateUtils.isSameDay(day, yesterday)) return 'Ontem · ${shortDate(day)}';
    return shortDate(day);
  }

  Widget _row(TransactionRecord item) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return TransactionListRow(
      item: item,
      account: widget.store.accounts
          .where((account) => account.id == item.accountId)
          .firstOrNull,
      hideValues: widget.hideValues,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (wide && !item.isSettled) ...[
            const StatusPill(label: 'Pendente'),
            const SizedBox(width: 4),
          ],
          Semantics(
            button: true,
            label: item.isSettled ? 'Marcar como pendente' : 'Marcar como pago',
            child: IconButton(
              tooltip:
                  item.isSettled ? 'Marcar como pendente' : 'Marcar como pago',
              onPressed: () =>
                  widget.onSettledChanged(item.id, !item.isSettled),
              icon: Icon(
                item.isSettled
                    ? Icons.check_circle_rounded
                    : Icons.schedule_rounded,
                color: item.isSettled
                    ? OrganizaDesignTokens.of(context).positive
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Ações do lançamento',
            child: PopupMenuButton<String>(
              tooltip: 'Ações do lançamento',
              onSelected: (value) => value == 'edit'
                  ? widget.onEdit?.call(item)
                  : widget.onDelete(item.id),
              itemBuilder: (_) => [
                if (widget.onEdit != null)
                  const PopupMenuItem(
                      value: 'edit', child: Text('Editar lançamento')),
                const PopupMenuItem(
                    value: 'delete', child: Text('Excluir lançamento')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Layout clássico de Finanças ---

class _TransactionScopeBar extends StatelessWidget {
  const _TransactionScopeBar({
    required this.month,
    required this.accountId,
    required this.accounts,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onChooseMonth,
    required this.onAccountChanged,
    required this.onAllPeriodChanged,
    required this.onReset,
  });

  final DateTime? month;
  final String? accountId;
  final List<Account> accounts;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onChooseMonth;
  final ValueChanged<String?> onAccountChanged;
  final ValueChanged<bool> onAllPeriodChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final monthControl = Container(
      constraints: BoxConstraints(minHeight: tokens.minTapTarget),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(children: [
        Semantics(
          button: true,
          label: 'Mês anterior',
          child: IconButton(
            tooltip: 'Mês anterior',
            onPressed: onPreviousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
        ),
        Expanded(
          child: TextButton.icon(
            onPressed: onChooseMonth,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              month == null
                  ? 'Todo o histórico'
                  : '${sentenceCase(monthName(month!.month))} ${month!.year}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Próximo mês',
          child: IconButton(
            tooltip: 'Próximo mês',
            onPressed: onNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ),
      ]),
    );
    final accountControl = AnimatedSelect<String>(
      label: 'Conta',
      icon: Icons.account_balance_wallet_outlined,
      value: accountId ?? '',
      options: [
        const SelectOption(value: '', label: 'Todas as contas'),
        for (final account in accounts)
          SelectOption(
            value: account.id,
            label: account.name,
            leading: InstitutionMark(
              institution: account.institution,
              customIconKey: account.customIconKey,
              size: tokens.spaceLg,
            ),
          ),
      ],
      onChanged: onAccountChanged,
    );
    final secondaryControls = Wrap(
      spacing: tokens.spaceSm,
      runSpacing: tokens.spaceSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilterChip(
          avatar: Icon(
            month == null
                ? Icons.check_circle_outline_rounded
                : Icons.history_rounded,
          ),
          label: const Text('Todo o período'),
          selected: month == null,
          onSelected: onAllPeriodChanged,
        ),
        TextButton.icon(
          onPressed: onReset,
          icon: const Icon(Icons.filter_alt_off_outlined),
          label: const Text('Limpar filtros'),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(tokens.spaceMd),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: scheme.outline),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < 820) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              monthControl,
              SizedBox(height: tokens.spaceSm),
              accountControl,
              SizedBox(height: tokens.spaceSm),
              secondaryControls,
            ],
          );
        }
        return Row(children: [
          Expanded(flex: 5, child: monthControl),
          SizedBox(width: tokens.spaceMd),
          Expanded(flex: 4, child: accountControl),
          SizedBox(width: tokens.spaceMd),
          Flexible(flex: 4, child: secondaryControls),
        ]);
      }),
    );
  }
}

class _TransactionFilters extends StatelessWidget {
  const _TransactionFilters({
    required this.filter,
    required this.onFilter,
    required this.pendingOnly,
    required this.onPending,
  });
  final TransactionType? filter;
  final ValueChanged<TransactionType?> onFilter;
  final bool pendingOnly;
  final ValueChanged<bool> onPending;
  @override
  Widget build(BuildContext context) => Wrap(
        spacing: OrganizaDesignTokens.of(context).spaceSm,
        runSpacing: OrganizaDesignTokens.of(context).spaceSm,
        children: [
          ExpandedTabs(
            key: const Key('transaction-type-tabs'),
            tabs: const [
              ExpandedTab(Icons.all_inclusive_rounded, 'Todas'),
              ExpandedTab(Icons.south_west_rounded, 'Receitas'),
              ExpandedTab(Icons.north_east_rounded, 'Despesas'),
              ExpandedTab(Icons.swap_horiz_rounded, 'Transferências'),
            ],
            selected: switch (filter) {
              null => 0,
              TransactionType.income => 1,
              TransactionType.expense => 2,
              TransactionType.transfer => 3,
            },
            onSelected: (index) => onFilter(const [
              null,
              TransactionType.income,
              TransactionType.expense,
              TransactionType.transfer,
            ][index]),
          ),
          FilterChip(
              avatar: const Icon(Icons.schedule_rounded),
              label: const Text('Pendentes'),
              selected: pendingOnly,
              onSelected: onPending),
        ],
      );
}

class _TransactionFlowSummary extends StatelessWidget {
  const _TransactionFlowSummary(
      {required this.transactions, required this.hideValues});
  final List<TransactionRecord> transactions;
  final bool hideValues;
  @override
  Widget build(BuildContext context) {
    String money(int value) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(value);
    final incomes = transactions
        .where((t) => t.isSettled && t.type == TransactionType.income)
        .fold(0, (sum, t) => sum + t.amountInCents);
    final expenses = transactions
        .where((t) => t.isSettled && t.type == TransactionType.expense)
        .fold(0, (sum, t) => sum + t.amountInCents);
    final metrics = [
      _FlowMetric(
          label: 'Entradas confirmadas',
          value: money(incomes),
          color: OrganizaDesignTokens.of(context).positive,
          icon: Icons.south_west_rounded),
      _FlowMetric(
          label: 'Saídas confirmadas',
          value: money(expenses),
          color: Theme.of(context).colorScheme.error,
          icon: Icons.north_east_rounded),
      _FlowMetric(
          label: 'Resultado do período',
          value: money(incomes - expenses),
          // Mesma regra da Visão geral: sobra em verde, déficit em vermelho.
          color: incomes - expenses < 0
              ? Theme.of(context).colorScheme.error
              : OrganizaDesignTokens.of(context).positive,
          icon: Icons.account_balance_wallet_outlined,
          emphasized: true),
    ];
    final tokens = OrganizaDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(tokens.spaceLg),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(tokens.radiusLg),
        border: Border.all(color: scheme.outline),
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(children: [
            for (var i = 0; i < metrics.length; i++) ...[
              metrics[i],
              if (i < metrics.length - 1) ...[
                SizedBox(height: tokens.spaceMd),
                const Divider(),
                SizedBox(height: tokens.spaceMd),
              ],
            ],
          ]);
        }
        return Row(children: [
          for (var i = 0; i < metrics.length; i++) ...[
            Expanded(
              flex: i == metrics.length - 1 ? 6 : 5,
              child: metrics[i],
            ),
            if (i < metrics.length - 1) _FlowDivider(),
          ],
        ]);
      }),
    );
  }
}

class _FlowMetric extends StatelessWidget {
  const _FlowMetric(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon,
      this.emphasized = false});
  final String label, value;
  final Color color;
  final IconData icon;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$label: $value',
      child: Row(children: [
        Icon(icon, color: color),
        SizedBox(width: tokens.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: tokens.spaceXs),
              Text(
                value,
                style: (emphasized
                        ? textTheme.headlineSmall
                        : textTheme.titleLarge)
                    ?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _FlowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: OrganizaDesignTokens.of(context).hairlineThickness,
        height: OrganizaDesignTokens.of(context).minTapTarget,
        margin: EdgeInsets.symmetric(
          horizontal: OrganizaDesignTokens.of(context).spaceMd,
        ),
        color: Theme.of(context).dividerColor,
      );
}

/// Bloco de um dia no histórico: data e total no topo, lançamentos embaixo.
class _DayBlock extends StatelessWidget {
  const _DayBlock({
    required this.title,
    required this.totalLabel,
    required this.rows,
  });

  final String? title;
  final String? totalLabel;
  final Iterable<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final children = rows.toList();
    return Container(
      margin: EdgeInsets.only(bottom: tokens.spaceSm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                  tokens.spaceMd, tokens.spaceSm + 2, tokens.spaceMd, 6),
              // Wrap: com fonte ampliada o total desce para a linha de baixo.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: tokens.spaceSm,
                runSpacing: 2,
                children: [
                  Text(
                    title!,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (totalLabel != null)
                    Text(
                      'no dia $totalLabel',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),
          ],
          for (var i = 0; i < children.length; i++) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.spaceSm),
              child: children[i],
            ),
            if (i < children.length - 1)
              Divider(
                height: 1,
                indent: tokens.spaceMd,
                endIndent: tokens.spaceMd,
              ),
          ],
        ],
      ),
    );
  }
}

/// Card principal de Finanças: resultado do período, mês e lançamentos.
class _FinanceHero extends StatelessWidget {
  const _FinanceHero({
    required this.month,
    required this.resultCents,
    required this.incomeCents,
    required this.expenseCents,
    required this.pendingCount,
    required this.hideValues,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onChooseMonth,
    required this.onNewExpense,
    required this.onNewIncome,
    required this.onTransfer,
  });

  final DateTime? month;
  final int resultCents;
  final int incomeCents;
  final int expenseCents;
  final int pendingCount;
  final bool hideValues;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onChooseMonth;
  final VoidCallback onNewExpense;
  final VoidCallback onNewIncome;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    String money(int value) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(value);
    final label = month == null
        ? 'Resultado de todo o histórico'
        : 'Resultado de ${monthName(month!.month)}';
    final result = hideValues
        ? '••••••'
        : '${resultCents > 0 ? '+' : ''}${FinancialRules.formatBrl(resultCents)}';
    final monthControl = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Mês anterior',
          child: IconButton(
            tooltip: 'Mês anterior',
            onPressed: onPreviousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
        ),
        Flexible(
          child: TextButton.icon(
            onPressed: onChooseMonth,
            icon: const Icon(Icons.calendar_month_outlined, size: 18),
            label: Text(
              month == null
                  ? 'Todo o histórico'
                  : '${sentenceCase(monthName(month!.month))} ${month!.year}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Próximo mês',
          child: IconButton(
            tooltip: 'Próximo mês',
            onPressed: onNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ),
      ],
    );
    final title = Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        letterSpacing: .3,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, constraints) {
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, SizedBox(height: tokens.spaceXs), monthControl],
            );
          }
          return Row(children: [
            Expanded(child: title),
            Flexible(child: monthControl),
          ]);
        }),
        SizedBox(height: tokens.spaceSm),
        Semantics(
          container: true,
          label: '$label: ${hideValues ? 'valor oculto' : result}',
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                result,
                key: const Key('finance-result'),
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.4,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: tokens.spaceMd),
        Wrap(
          spacing: tokens.spaceSm,
          runSpacing: tokens.spaceSm,
          children: [
            HeroPill(
              label: 'Entradas',
              value: money(incomeCents),
              color: tokens.positive,
            ),
            HeroPill(
              label: 'Saídas',
              value: money(expenseCents),
              color: theme.colorScheme.error,
            ),
            if (pendingCount > 0)
              HeroPill(
                label: 'Pendentes',
                value: '$pendingCount',
                color: tokens.warning,
              ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        Semantics(
          container: true,
          label: 'Novos lançamentos',
          child: Wrap(
            key: const Key('finance-actions'),
            spacing: 4,
            runSpacing: 8,
            children: [
              BankActionButton(
                icon: Icons.add_rounded,
                label: 'Nova despesa',
                primary: true,
                onPressed: onNewExpense,
              ),
              BankActionButton(
                icon: Icons.south_west_rounded,
                label: 'Nova receita',
                onPressed: onNewIncome,
              ),
              BankActionButton(
                icon: Icons.swap_horiz_rounded,
                label: 'Transferir',
                onPressed: onTransfer,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Linha única de filtros acima do histórico.
class _FinanceFilterBar extends StatelessWidget {
  const _FinanceFilterBar({
    required this.filter,
    required this.onFilter,
    required this.pendingOnly,
    required this.onPending,
    required this.allPeriod,
    required this.onAllPeriod,
    required this.accountId,
    required this.accounts,
    required this.onAccountChanged,
    required this.largestFirst,
    required this.onSort,
    required this.searchOpen,
    required this.onSearch,
    required this.showReset,
    required this.onReset,
  });

  final TransactionType? filter;
  final ValueChanged<TransactionType?> onFilter;
  final bool pendingOnly;
  final ValueChanged<bool> onPending;
  final bool allPeriod;
  final ValueChanged<bool> onAllPeriod;
  final String? accountId;
  final List<Account> accounts;
  final ValueChanged<String?> onAccountChanged;
  final bool largestFirst;
  final VoidCallback onSort;
  final bool searchOpen;
  final VoidCallback onSearch;
  final bool showReset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    return LayoutBuilder(builder: (context, constraints) {
      // Em tela estreita ou com fonte ampliada, o seletor ocupa a linha toda.
      final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final selectWidth = constraints.maxWidth < 600 || largeText
          ? constraints.maxWidth
          : 260.0;
      return Wrap(
        spacing: tokens.spaceSm,
        runSpacing: tokens.spaceSm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ExpandedTabs(
            key: const Key('transaction-type-tabs'),
            tabs: const [
              ExpandedTab(Icons.all_inclusive_rounded, 'Todas'),
              ExpandedTab(Icons.south_west_rounded, 'Receitas'),
              ExpandedTab(Icons.north_east_rounded, 'Despesas'),
              ExpandedTab(Icons.swap_horiz_rounded, 'Transferências'),
            ],
            selected: switch (filter) {
              null => 0,
              TransactionType.income => 1,
              TransactionType.expense => 2,
              TransactionType.transfer => 3,
            },
            onSelected: (index) => onFilter(const [
              null,
              TransactionType.income,
              TransactionType.expense,
              TransactionType.transfer,
            ][index]),
          ),
          FilterChip(
            avatar: const Icon(Icons.schedule_rounded),
            label: const Text('Pendentes'),
            selected: pendingOnly,
            onSelected: onPending,
          ),
          FilterChip(
            avatar: const Icon(Icons.history_rounded),
            label: const Text('Todo o período'),
            selected: allPeriod,
            onSelected: onAllPeriod,
          ),
          SizedBox(
            width: selectWidth,
            child: AnimatedSelect<String>(
              label: 'Conta',
              icon: Icons.account_balance_wallet_outlined,
              value: accountId ?? '',
              options: [
                const SelectOption(value: '', label: 'Todas as contas'),
                for (final account in accounts)
                  SelectOption(
                    value: account.id,
                    label: account.name,
                    leading: InstitutionMark(
                      institution: account.institution,
                      customIconKey: account.customIconKey,
                      size: tokens.spaceLg,
                    ),
                  ),
              ],
              onChanged: onAccountChanged,
            ),
          ),
          OutlinedButton.icon(
            onPressed: onSort,
            icon: const Icon(Icons.sort_rounded),
            label: Text(largestFirst
                ? 'Maior valor primeiro'
                : 'Mais recentes primeiro'),
          ),
          if (!searchOpen)
            IconButton.outlined(
              key: const Key('finance-search-open'),
              tooltip: 'Buscar lançamentos',
              onPressed: onSearch,
              icon: const Icon(Icons.search_rounded),
            ),
          if (showReset)
            TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Limpar filtros'),
            ),
        ],
      );
    });
  }
}

class _ResultCount extends StatelessWidget {
  const _ResultCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Text(
        '$count ${count == 1 ? 'resultado' : 'resultados'}',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );
}

class _TransactionEmptyResult extends StatelessWidget {
  const _TransactionEmptyResult({
    required this.hasTransactions,
    required this.onAdd,
    required this.onReset,
  });

  final bool hasTransactions;
  final VoidCallback onAdd;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spaceMd,
        vertical: tokens.spaceLg,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: tokens.spaceMd,
        runSpacing: tokens.spaceMd,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTile(
                  icon: hasTransactions
                      ? Icons.filter_alt_off_outlined
                      : Icons.receipt_long_outlined,
                ),
                SizedBox(width: tokens.spaceMd),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasTransactions
                            ? 'Nenhum lançamento encontrado'
                            : 'Seu histórico começa aqui',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(height: tokens.spaceXs),
                      Text(
                        hasTransactions
                            ? 'Ajuste o período, a conta ou o termo de busca.'
                            : 'Registre uma receita, despesa ou transferência.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (hasTransactions)
            OutlinedButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Restaurar filtros'),
            )
          else
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nova transação'),
            ),
        ],
      ),
    );
  }
}

class AccountsPage extends StatelessWidget {
  const AccountsPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onAdd,
    required this.onDelete,
    required this.onEditBalance,
    required this.onEdit,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;
  final ValueChanged<String> onEditBalance;
  final ValueChanged<String> onEdit;

  @override
  Widget build(BuildContext context) => _Page(
        heading: PageHeading(
          eyebrow: 'Bancos e carteiras',
          title: 'Contas',
          description: 'Saldos locais consolidados por conta.',
          actions: [_primaryAction('Nova conta', onAdd)],
        ),
        content: store.accounts.isEmpty
            ? Panel(
                title: 'Contas cadastradas',
                subtitle: '0 contas',
                child: EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Nenhuma conta',
                  description:
                      'Crie uma conta para registrar seu saldo inicial.',
                  actionLabel: 'Nova conta',
                  onAction: onAdd,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _accountsPanel(
                    context,
                    title: 'Contas do dia a dia',
                    subtitle: _accountsSubtitle(store.spendingAccounts.length,
                        'entram no saldo disponível'),
                    accounts: store.spendingAccounts,
                  ),
                  if (store.accounts.any((item) => item.isInvestment)) ...[
                    const SizedBox(height: 16),
                    _accountsPanel(
                      context,
                      title: 'Contas de investimento',
                      subtitle: _accountsSubtitle(
                          store.accounts
                              .where((item) => item.isInvestment)
                              .length,
                          'total ${hideValues ? '••••••' : FinancialRules.formatBrl(store.investmentAccountsBalance)}'),
                      accounts: store.accounts
                          .where((item) => item.isInvestment)
                          .toList(),
                    ),
                  ],
                ],
              ),
      );

  static String _accountsSubtitle(int count, String detail) =>
      '$count conta${count == 1 ? '' : 's'} · $detail';

  Widget _accountsPanel(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<Account> accounts,
  }) =>
      Panel(
        title: title,
        subtitle: subtitle,
        child: accounts.isEmpty
            ? Text(
                'Nenhuma conta aqui ainda.',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              )
            : LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth > 950
                    ? 3
                    : constraints.maxWidth > 620
                        ? 2
                        : 1;
                return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: accounts.map((account) {
                      final transactions = store.transactions
                          .where((t) =>
                              t.accountId == account.id ||
                              t.destinationAccountId == account.id)
                          .toList();
                      final pending =
                          transactions.where((t) => !t.isSettled).length;
                      return SizedBox(
                          width: (constraints.maxWidth - 16 * (columns - 1)) /
                              columns,
                          child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                      color: Theme.of(context).dividerColor)),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      InstitutionMark(
                                          institution: account.institution,
                                          customIconKey: account.customIconKey,
                                          size: 44),
                                      const Spacer(),
                                      PopupMenuButton<String>(
                                          tooltip: 'Ações da conta',
                                          onSelected: (action) {
                                            if (action == 'edit') {
                                              onEdit(account.id);
                                            } else if (action == 'balance') {
                                              onEditBalance(account.id);
                                            } else {
                                              onDelete(account.id);
                                            }
                                          },
                                          itemBuilder: (_) => const [
                                                PopupMenuItem(
                                                    value: 'edit',
                                                    child:
                                                        Text('Editar conta')),
                                                PopupMenuItem(
                                                    value: 'balance',
                                                    child:
                                                        Text('Editar saldo')),
                                                PopupMenuItem(
                                                    value: 'delete',
                                                    child:
                                                        Text('Excluir conta')),
                                              ]),
                                    ]),
                                    const SizedBox(height: 20),
                                    Text(account.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    Text(
                                        institutionName(account.institution,
                                            account.customInstitutionName),
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant)),
                                    if (account.isInvestment) ...[
                                      const SizedBox(height: 8),
                                      _InvestmentAccountBadge(),
                                    ],
                                    const SizedBox(height: 18),
                                    Text(
                                        hideValues
                                            ? '••••••'
                                            : FinancialRules.formatBrl(
                                                FinancialRules.accountBalance(
                                                    account,
                                                    store.transactions)),
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 14),
                                    _AccountMonthFlow(
                                      flow: FinancialRules.accountMonthFlow(
                                        account.id,
                                        store.transactions,
                                        clock.now(),
                                      ),
                                      hideValues: hideValues,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                        '${transactions.length} lançamento${transactions.length == 1 ? '' : 's'} · $pending pendente${pending == 1 ? '' : 's'}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant)),
                                    const SizedBox(height: 8),
                                    TextButton.icon(
                                        onPressed: () =>
                                            onEditBalance(account.id),
                                        icon: const Icon(Icons.tune_rounded,
                                            size: 17),
                                        label: const Text('Ajustar saldo')),
                                  ])));
                    }).toList());
              }),
      );
}

class _AccountMonthFlow extends StatelessWidget {
  const _AccountMonthFlow({required this.flow, required this.hideValues});

  final ({int incoming, int outgoing}) flow;
  final bool hideValues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget figure(String label, int cents, Color color, IconData icon) =>
        Expanded(
          child: Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodySmall),
                  Text(
                    hideValues ? '••••••' : FinancialRules.formatBrl(cents),
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ]),
        );
    return Container(
      key: const Key('account-month-flow'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        figure('Entrou no mês', flow.incoming, const Color(0xFF3DD68C),
            Icons.south_west_rounded),
        const SizedBox(width: 10),
        figure('Saiu no mês', flow.outgoing, const Color(0xFFF0506E),
            Icons.north_east_rounded),
      ]),
    );
  }
}

class PlanningPage extends StatefulWidget {
  const PlanningPage({
    super.key,
    required this.store,
    this.hideValues = false,
    required this.onAdd,
    required this.onDeleteTask,
    required this.onAddBudget,
    required this.onDeleteBudget,
    required this.onCancelSalary,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final Future<void> Function(String id) onDeleteTask;
  final VoidCallback onAddBudget;
  final ValueChanged<String> onDeleteBudget;
  final ValueChanged<String> onCancelSalary;

  @override
  State<PlanningPage> createState() => _PlanningPageState();
}

class _PlanningPageState extends State<PlanningPage> {
  String _money(int cents) =>
      widget.hideValues ? '••••••' : FinancialRules.formatBrl(cents);

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    if (store.classicLayout) return _buildClassic(context);
    final tokens = OrganizaDesignTokens.of(context);
    final buckets = store.salaryAllocationBuckets;
    final salary = store.salaryThisMonth;
    final allocated = store.allocatedSalaryPercent;
    final limits = [for (final b in buckets) store.allocationLimitInCents(b)];
    final spents = [for (final b in buckets) store.allocationSpentInCents(b)];
    final limitTotal = limits.fold(0, (sum, value) => sum + value);
    final spentTotal = spents.fold(0, (sum, value) => sum + value);
    var overCount = 0;
    for (var i = 0; i < buckets.length; i++) {
      if (spents[i] > limits[i]) overCount++;
    }
    final incomeHint = salary == 0
        ? 'Cadastre um salário em Finanças ou informe sua renda em '
            'Configurações.'
        : store.profileIncomeInCents > 0
            ? 'Renda informada no perfil, em Configurações.'
            : 'Soma dos salários deste mês cadastrados em Finanças.';
    final divisionStatus = allocated == 100
        ? 'Toda a renda tem destino. Arraste para reordenar.'
        : allocated > 100
            ? 'A divisão passa da renda em ${allocated - 100}%. '
                'Diminua alguma parte.'
            : 'Ainda faltam ${100 - allocated}% para dividir.';

    final divisions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PlanSectionTitle(
          title: 'Divisões da renda',
          count: buckets.length,
          subtitle: divisionStatus,
        ),
        if (store.canApplySalaryPreset) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Modelos prontos',
                  style: Theme.of(context).textTheme.labelLarge),
              for (final (name, essentials, goals, free)
                  in OrganizaStore.salaryPresets)
                ChoiceChip(
                  key: ValueKey('preset-$essentials-$goals-$free'),
                  label: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width - 150),
                    child: Text('$name · $essentials/$goals/$free',
                        overflow: TextOverflow.ellipsis),
                  ),
                  selected: _presetSelected(essentials, goals, free),
                  onSelected: (_) =>
                      store.applySalaryPreset(essentials, goals, free),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: buckets.length,
          onReorderItem: (oldIndex, newIndex) {
            store.reorderSalaryAllocationBucket(oldIndex, newIndex);
          },
          itemBuilder: (context, index) {
            final bucket = buckets[index];
            return _BucketRow(
              key: ValueKey(bucket.id),
              bucket: bucket,
              limitInCents: limits[index],
              spentInCents: spents[index],
              money: _money,
              onEdit: () => _openBucketDialog(bucket),
              onDelete: bucket.isSystem ? null : () => _deleteBucket(bucket.id),
              dragHandle: ReorderableDragStartListener(
                index: index,
                child: Tooltip(
                  message: 'Arrastar para reordenar',
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.drag_indicator_rounded, size: 20),
                  ),
                ),
              ),
            );
          },
        ),
        SizedBox(height: tokens.spaceXl),
        _CategoryLimits(
          store: store,
          money: _money,
          onAdd: widget.onAddBudget,
          onDelete: widget.onDeleteBudget,
        ),
      ],
    );

    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TaskPanel(
          store: store,
          onAdd: widget.onAdd,
          onDelete: widget.onDeleteTask,
        ),
        if (store.salarySchedules.isNotEmpty) ...[
          const SizedBox(height: 14),
          Panel(
            title: 'Salários programados',
            subtitle: 'Aparecem em Finanças no dia do pagamento',
            child: Column(
              children: [
                for (final schedule in store.salarySchedules)
                  DataListRow(
                    icon: Icons.event_repeat_rounded,
                    title: schedule.description,
                    subtitle: 'Todo dia ${schedule.paymentDay}',
                    value: _money(schedule.amountInCents),
                    trailing: IconButton(
                      tooltip: 'Cancelar salário recorrente',
                      onPressed: () => widget.onCancelSalary(schedule.id),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );

    return _Page(
      heading: const PageHeading(
        eyebrow: 'ORGANIZAÇÃO',
        title: 'Planejamento e orçamento',
        description: 'Diga quanto entra, decida como dividir e veja quanto '
            'ainda pode gastar em cada parte.',
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroSurface(
            key: const Key('plan-hero'),
            style: store.heroStylePreference,
            availableCents: limitTotal - spentTotal,
            child: _PlanHero(
              salary: salary,
              incomeHint: incomeHint,
              available: limitTotal - spentTotal,
              spent: spentTotal,
              allocated: allocated,
              overCount: overCount,
              buckets: buckets,
              money: _money,
              onAddDivision: () => _openBucketDialog(),
              onAddTask: widget.onAdd,
              onAddLimit: widget.onAddBudget,
            ),
          ),
          SizedBox(height: tokens.spaceXl),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1000 &&
                  MediaQuery.textScalerOf(context).scale(1) <= 1.3;
              if (!wide) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [divisions, SizedBox(height: tokens.spaceXl), side],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: divisions),
                  const SizedBox(width: 20),
                  SizedBox(width: 340, child: side),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Layout clássico: passos 1, 2 e 3 empilhados.
  Widget _buildClassic(BuildContext context) {
    final store = widget.store;
    final pending = store.tasks.where((task) => !task.isDone).length;
    final salary = store.salaryThisMonth;
    final allocated = store.allocatedSalaryPercent;
    return _Page(
      heading: PageHeading(
        eyebrow: 'ORGANIZAÇÃO',
        title: 'Planejamento e orçamento',
        description:
            'Diga quanto entra, decida como dividir e veja quanto ainda pode '
            'gastar em cada parte.',
        actions: [_primaryAction('Nova tarefa', widget.onAdd)],
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PlanStep(
            number: 1,
            title: 'Quanto entra por mês',
            subtitle: salary == 0
                ? 'Cadastre um salário em Finanças ou informe sua renda em '
                    'Configurações.'
                : store.profileIncomeInCents > 0
                    ? 'Renda informada no perfil, em Configurações.'
                    : 'Soma dos salários deste mês cadastrados em Finanças.',
            child: Text(
              widget.hideValues ? '••••••' : FinancialRules.formatBrl(salary),
              key: const ValueKey('plan-income'),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          _PlanStep(
            number: 2,
            title: 'Como dividir',
            subtitle: allocated == 100
                ? 'Toda a renda tem destino. Arraste para reordenar.'
                : allocated > 100
                    ? 'A divisão passa da renda em ${allocated - 100}%. '
                        'Diminua alguma parte.'
                    : 'Ainda faltam ${100 - allocated}% para dividir.',
            trailing: OutlinedButton.icon(
              onPressed: () => _openBucketDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nova divisão'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DistributionBar(
                  buckets: store.salaryAllocationBuckets,
                  allocated: allocated,
                ),
                if (store.canApplySalaryPreset) ...[
                  const SizedBox(height: 14),
                  Text('Modelos prontos',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (name, essentials, goals, free)
                          in OrganizaStore.salaryPresets)
                        ChoiceChip(
                          key: ValueKey('preset-$essentials-$goals-$free'),
                          label: ConstrainedBox(
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 150),
                            child: Text('$name · $essentials/$goals/$free',
                                overflow: TextOverflow.ellipsis),
                          ),
                          selected: _presetSelected(essentials, goals, free),
                          onSelected: (_) =>
                              store.applySalaryPreset(essentials, goals, free),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: store.salaryAllocationBuckets.length,
                  onReorderItem: (oldIndex, newIndex) {
                    store.reorderSalaryAllocationBucket(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final bucket = store.salaryAllocationBuckets[index];
                    return _BucketPlanRow(
                      key: ValueKey(bucket.id),
                      bucket: bucket,
                      limitInCents: store.allocationLimitInCents(bucket),
                      hideValues: widget.hideValues,
                      onEdit: () => _openBucketDialog(bucket),
                      onDelete: bucket.isSystem
                          ? null
                          : () => _deleteBucket(bucket.id),
                      dragHandle: ReorderableDragStartListener(
                        index: index,
                        child:
                            const Icon(Icons.drag_indicator_rounded, size: 20),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PlanStep(
            number: 3,
            title: 'Acompanhe o mês',
            subtitle: 'Despesas pagas nas categorias de cada divisão descontam '
                'do limite.',
            child: Column(
              children: [
                for (final bucket in store.salaryAllocationBuckets)
                  _BucketTrackCard(
                    bucket: bucket,
                    limitInCents: store.allocationLimitInCents(bucket),
                    spentInCents: store.allocationSpentInCents(bucket),
                    hideValues: widget.hideValues,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ExpansionTile(
              initiallyExpanded: store.budgets.isNotEmpty,
              title: const Text('Limites específicos por categoria'),
              subtitle: const Text(
                  'Opcional: acompanhe categorias individuais além das divisões da renda.'),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: widget.onAddBudget,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Novo limite específico'),
                  ),
                ),
                const SizedBox(height: 12),
                BudgetSection(
                    store: store,
                    hideValues: widget.hideValues,
                    onAdd: widget.onAddBudget,
                    onDelete: widget.onDeleteBudget,
                    compact: true),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (store.salarySchedules.isNotEmpty) ...[
            Panel(
              title: 'Salários programados',
              subtitle: 'Uma movimentação aparece somente no dia de pagamento',
              child: Column(
                  children: store.salarySchedules
                      .map((schedule) => DataListRow(
                          icon: Icons.event_repeat_rounded,
                          title: schedule.description,
                          subtitle:
                              'Todo dia ${schedule.paymentDay} · confirme o recebimento em Finanças',
                          value: widget.hideValues
                              ? '••••••'
                              : FinancialRules.formatBrl(
                                  schedule.amountInCents),
                          trailing: Semantics(
                              button: true,
                              label: 'Cancelar salário recorrente',
                              child: IconButton(
                                  tooltip: 'Cancelar salário recorrente',
                                  onPressed: () =>
                                      widget.onCancelSalary(schedule.id),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18)))))
                      .toList()),
            ),
            const SizedBox(height: 14),
          ],
          Panel(
            title: 'Tarefas',
            subtitle: '$pending pendente${pending == 1 ? '' : 's'}',
            child: store.tasks.isEmpty
                ? EmptyState(
                    icon: Icons.task_alt_rounded,
                    title: 'Nenhuma tarefa',
                    description: 'Crie tarefas simples para organizar o dia.',
                    actionLabel: 'Nova tarefa',
                    onAction: widget.onAdd)
                : Column(
                    children: store.tasks
                        .map((task) => CheckboxListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 3),
                              value: task.isDone,
                              onChanged: (value) {
                                if (value != null) {
                                  store.toggleTask(task, value);
                                }
                              },
                              title: Text(task.title,
                                  style: TextStyle(
                                      decoration: task.isDone
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: task.isDone
                                          ? Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant
                                          : null)),
                              controlAffinity: ListTileControlAffinity.leading,
                              secondary: Semantics(
                                button: true,
                                label: 'Excluir tarefa',
                                child: IconButton(
                                  onPressed: () => widget.onDeleteTask(task.id),
                                  tooltip: 'Excluir tarefa',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  bool _presetSelected(int essentials, int goals, int free) {
    final byId = {
      for (final item in widget.store.salaryAllocationBuckets)
        item.id: item.percent
    };
    return byId['essentials'] == essentials &&
        byId['goals'] == goals &&
        byId['free'] == free;
  }

  Future<void> _openBucketDialog([SalaryAllocationBucket? bucket]) async {
    final categories = widget.store.financeCategories
        .where((item) => item.type == TransactionType.expense)
        .map((item) => item.name)
        .toList();
    final value = await showDialog<_AllocationBucketInput>(
      context: context,
      builder: (_) => _AllocationBucketDialog(
        bucket: bucket,
        categories: categories,
      ),
    );
    if (value == null || !mounted) return;
    try {
      if (bucket == null) {
        widget.store.addSalaryAllocationBucket(
          name: value.name,
          percent: value.percent,
          iconKey: value.iconKey,
          colorValue: value.colorValue,
          linkedCategories: value.linkedCategories,
        );
      } else {
        widget.store.updateSalaryAllocationBucket(bucket.copyWith(
          name: value.name,
          percent: value.percent,
          iconKey: value.iconKey,
          colorValue: value.colorValue,
          linkedCategories: value.linkedCategories,
        ));
      }
    } on ArgumentError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message.toString())));
      }
    }
  }

  Future<void> _deleteBucket(String id) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Excluir divisão?'),
            content: const Text(
                'Os lançamentos e categorias vinculados serão preservados.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancelar')),
              FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Excluir')),
            ],
          ),
        ) ??
        false;
    if (confirmed) widget.store.deleteSalaryAllocationBucket(id);
  }
}

/// Título de seção da Organização, com contagem e uma linha de apoio.
class _PlanSectionTitle extends StatelessWidget {
  const _PlanSectionTitle({
    required this.title,
    required this.count,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final int count;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stacked = MediaQuery.sizeOf(context).width < 600 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$title ($count)',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!,
              style: TextStyle(
                  fontSize: 12.5, color: theme.colorScheme.onSurfaceVariant)),
        ],
      ],
    );
    if (stacked) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading,
            if (trailing != null) ...[const SizedBox(height: 8), trailing!],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: heading),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Destaque da Organização: quanto ainda pode gastar no mês.
class _PlanHero extends StatelessWidget {
  const _PlanHero({
    required this.salary,
    required this.incomeHint,
    required this.available,
    required this.spent,
    required this.allocated,
    required this.overCount,
    required this.buckets,
    required this.money,
    required this.onAddDivision,
    required this.onAddTask,
    required this.onAddLimit,
  });

  final int salary;
  final String incomeHint;
  final int available;
  final int spent;
  final int allocated;
  final int overCount;
  final List<SalaryAllocationBucket> buckets;
  final String Function(int cents) money;
  final VoidCallback onAddDivision;
  final VoidCallback onAddTask;
  final VoidCallback onAddLimit;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final over = available < 0;
    final muted =
        theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          over ? 'Passou do planejado no mês' : 'Ainda pode gastar no mês',
          style: theme.textTheme.labelLarge?.copyWith(
            color: scheme.onSurfaceVariant,
            letterSpacing: .3,
          ),
        ),
        SizedBox(height: tokens.spaceSm),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            money(over ? -available : available),
            key: const ValueKey('plan-available'),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1.4,
              color: over ? scheme.error : null,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(height: tokens.spaceXs),
        Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'Renda do mês: '),
            TextSpan(
              text: money(salary),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ]),
          key: const ValueKey('plan-income'),
          style: muted,
        ),
        Text(incomeHint, style: muted?.copyWith(fontSize: 12.5)),
        SizedBox(height: tokens.spaceMd),
        _DistributionBar(buckets: buckets, allocated: allocated),
        SizedBox(height: tokens.spaceMd),
        Wrap(
          spacing: tokens.spaceSm,
          runSpacing: tokens.spaceSm,
          children: [
            HeroPill(
              label: 'Dividido',
              value: '$allocated%',
              color: allocated == 100
                  ? tokens.positive
                  : allocated > 100
                      ? scheme.error
                      : tokens.warning,
            ),
            HeroPill(
                label: 'Gasto', value: money(spent), color: scheme.primary),
            if (overCount > 0)
              HeroPill(
                label: 'Acima do limite',
                value: '$overCount divis${overCount == 1 ? 'ão' : 'ões'}',
                color: scheme.error,
              ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        Wrap(
          spacing: tokens.spaceMd,
          runSpacing: tokens.spaceMd,
          children: [
            BankActionButton(
              icon: Icons.pie_chart_outline_rounded,
              label: 'Nova divisão',
              primary: true,
              onPressed: onAddDivision,
            ),
            BankActionButton(
              icon: Icons.add_task_rounded,
              label: 'Nova tarefa',
              onPressed: onAddTask,
            ),
            BankActionButton(
              icon: Icons.track_changes_rounded,
              label: 'Novo limite',
              onPressed: onAddLimit,
            ),
          ],
        ),
      ],
    );
  }
}

/// Uma divisão da renda: percentual, limite, gasto e quanto ainda pode gastar.
class _BucketRow extends StatelessWidget {
  const _BucketRow({
    super.key,
    required this.bucket,
    required this.limitInCents,
    required this.spentInCents,
    required this.money,
    required this.onEdit,
    required this.onDelete,
    required this.dragHandle,
  });

  final SalaryAllocationBucket bucket;
  final int limitInCents;
  final int spentInCents;
  final String Function(int cents) money;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final Widget dragHandle;

  @override
  Widget build(BuildContext context) {
    final color = Color(bucket.colorValue);
    final scheme = Theme.of(context).colorScheme;
    final available = limitInCents - spentInCents;
    final over = available < 0;
    final progress = limitInCents == 0
        ? (spentInCents > 0 ? 1.0 : 0.0)
        : (spentInCents / limitInCents).clamp(0.0, 1.0);
    final narrow = MediaQuery.sizeOf(context).width < 560 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final status = Text(
      over
          ? 'Passou ${money(-available)}'
          : 'Ainda pode gastar ${money(available)}',
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: over ? scheme.error : color,
      ),
    );
    final muted = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(alpha: .42),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(12)),
                      child: Icon(_allocationIcon(bucket.iconKey),
                          color: color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(children: [
                              TextSpan(text: bucket.name),
                              TextSpan(
                                text: '  ${bucket.percent}%',
                                style: TextStyle(color: color),
                              ),
                            ]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Gasto ${money(spentInCents)} de '
                            '${money(limitInCents)}',
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    if (!narrow) ...[const SizedBox(width: 12), status],
                    PopupMenuButton<String>(
                      tooltip: 'Opções da divisão',
                      onSelected: (value) {
                        if (value == 'edit') onEdit();
                        if (value == 'delete') onDelete?.call();
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'edit', child: Text('Editar')),
                        if (onDelete != null)
                          const PopupMenuItem(
                              value: 'delete', child: Text('Excluir')),
                      ],
                    ),
                    dragHandle,
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (narrow) ...[const SizedBox(height: 8), status],
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          color: over ? scheme.error : color,
                          backgroundColor: color.withValues(alpha: .13),
                        ),
                      ),
                      if (bucket.linkedCategories.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            for (final name in bucket.linkedCategories)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CategoryIcon(
                                      name: name,
                                      color: color,
                                      size: 13,
                                      boxed: false),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(name,
                                        overflow: TextOverflow.ellipsis,
                                        style: muted.copyWith(fontSize: 11.5)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarefas da Organização: pendentes primeiro, concluídas depois.
class _TaskPanel extends StatelessWidget {
  const _TaskPanel({
    required this.store,
    required this.onAdd,
    required this.onDelete,
  });

  final OrganizaStore store;
  final VoidCallback onAdd;
  final Future<void> Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tasks = [
      ...store.tasks.where((task) => !task.isDone),
      ...store.tasks.where((task) => task.isDone),
    ];
    final pending = store.tasks.where((task) => !task.isDone).length;
    return Panel(
      title: 'Tarefas',
      subtitle: pending == 0
          ? 'Nada pendente'
          : '$pending pendente${pending == 1 ? '' : 's'}',
      child: tasks.isEmpty
          ? EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'Nenhuma tarefa',
              description: 'Crie tarefas simples para organizar o dia.',
              actionLabel: 'Criar tarefa',
              onAction: onAdd,
            )
          : Column(
              children: [
                for (final task in tasks)
                  CheckboxListTile(
                    key: ValueKey('task-${task.id}'),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    value: task.isDone,
                    onChanged: (value) {
                      if (value != null) store.toggleTask(task, value);
                    },
                    title: Text(task.title,
                        style: TextStyle(
                            decoration:
                                task.isDone ? TextDecoration.lineThrough : null,
                            color:
                                task.isDone ? scheme.onSurfaceVariant : null)),
                    controlAffinity: ListTileControlAffinity.leading,
                    secondary: IconButton(
                      onPressed: () => onDelete(task.id),
                      tooltip: 'Excluir tarefa',
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Adicionar tarefa'),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Limites opcionais por categoria, em linhas compactas.
class _CategoryLimits extends StatelessWidget {
  const _CategoryLimits({
    required this.store,
    required this.money,
    required this.onAdd,
    required this.onDelete,
  });

  final OrganizaStore store;
  final String Function(int cents) money;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = clock.now();
    final budgets = store.budgets
        .where((item) => item.year == now.year && item.month == now.month)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PlanSectionTitle(
          title: 'Limites por categoria',
          count: budgets.length,
          subtitle: 'Opcional: acompanhe uma categoria além das divisões.',
          trailing: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Novo limite'),
          ),
        ),
        if (budgets.isEmpty)
          Text('Nenhum limite neste mês.',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant))
        else
          for (final budget in budgets)
            Builder(builder: (context) {
              final spent =
                  FinancialRules.budgetSpent(budget, store.transactions);
              final over = spent > budget.limitInCents;
              final ratio = budget.limitInCents == 0
                  ? (spent > 0 ? 1.0 : 0.0)
                  : (spent / budget.limitInCents).clamp(0.0, 1.0);
              final color = over
                  ? scheme.error
                  : ratio > .8
                      ? scheme.primary
                      : scheme.secondary;
              return Padding(
                key: ValueKey('limit-${budget.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    CategoryIcon(name: budget.category, color: color, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            children: [
                              Text(budget.category,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                '${money(spent)} de '
                                '${money(budget.limitInCents)}',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: over
                                        ? scheme.error
                                        : scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              color: color,
                              backgroundColor: color.withValues(alpha: .13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Excluir limite',
                      onPressed: () => onDelete(budget.id),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ],
                ),
              );
            }),
      ],
    );
  }
}

/// Um passo numerado da tela de Organização (layout clássico).
class _PlanStep extends StatelessWidget {
  const _PlanStep({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final int number;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final stacked = MediaQuery.sizeOf(context).width < 700 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text('$number',
                      style: TextStyle(
                          color: scheme.onPrimary,
                          fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 12.5, color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (trailing != null && !stacked) ...[
                  const SizedBox(width: 8),
                  trailing!,
                ],
              ],
            ),
            if (trailing != null && stacked) ...[
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerLeft, child: trailing!),
            ],
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

/// Barra única com a renda dividida nas cores de cada divisão.
class _DistributionBar extends StatelessWidget {
  const _DistributionBar({required this.buckets, required this.allocated});

  final List<SalaryAllocationBucket> buckets;
  final int allocated;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = allocated > 100 ? allocated : 100;
    final free = 100 - allocated;
    return Semantics(
      label:
          'Divisão da renda: ${buckets.map((b) => '${b.name} ${b.percent}%').join(', ')}'
          '${free > 0 ? ', sem destino $free%' : ''}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 22,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final bucket in buckets.where((b) => b.percent > 0))
                      Expanded(
                        flex: bucket.percent,
                        child: ColoredBox(color: Color(bucket.colorValue)),
                      ),
                    if (free > 0)
                      Expanded(
                        flex: free,
                        child: ColoredBox(
                            color: scheme.onSurface.withValues(alpha: .10)),
                      ),
                  ],
                ),
              ),
            ),
            if (allocated > 100)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Passou ${allocated - 100}% da renda ($allocated% de $total%).',
                  style: TextStyle(color: scheme.error, fontSize: 12),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final bucket in buckets)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(bucket.colorValue),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text('${bucket.name} ${bucket.percent}%',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12.5)),
                      ),
                    ],
                  ),
                if (free > 0)
                  Text('Sem destino $free%',
                      style: TextStyle(
                          fontSize: 12.5, color: scheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de uma divisão no passo "Como dividir".
class _BucketPlanRow extends StatelessWidget {
  const _BucketPlanRow({
    super.key,
    required this.bucket,
    required this.limitInCents,
    required this.hideValues,
    required this.onEdit,
    required this.onDelete,
    required this.dragHandle,
  });

  final SalaryAllocationBucket bucket;
  final int limitInCents;
  final bool hideValues;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final Widget dragHandle;

  @override
  Widget build(BuildContext context) {
    final color = Color(bucket.colorValue);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: scheme.surfaceContainerHighest.withValues(alpha: .42),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: color.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(11)),
                  child: Icon(_allocationIcon(bucket.iconKey),
                      color: color, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(bucket.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${bucket.percent}%',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w600,
                            fontSize: 16)),
                    Text(
                      hideValues
                          ? '••••••'
                          : FinancialRules.formatBrl(limitInCents),
                      style: TextStyle(
                          fontSize: 11.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opções da divisão',
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    if (value == 'delete') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Editar')),
                    if (onDelete != null)
                      const PopupMenuItem(
                          value: 'delete', child: Text('Excluir')),
                  ],
                ),
                dragHandle,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Acompanhamento de uma divisão no mês: quanto ainda pode gastar.
class _BucketTrackCard extends StatelessWidget {
  const _BucketTrackCard({
    required this.bucket,
    required this.limitInCents,
    required this.spentInCents,
    required this.hideValues,
  });

  final SalaryAllocationBucket bucket;
  final int limitInCents;
  final int spentInCents;
  final bool hideValues;

  String _money(int cents) =>
      hideValues ? '••••••' : FinancialRules.formatBrl(cents);

  @override
  Widget build(BuildContext context) {
    final color = Color(bucket.colorValue);
    final scheme = Theme.of(context).colorScheme;
    final available = limitInCents - spentInCents;
    final over = available < 0;
    final progress = limitInCents == 0
        ? (spentInCents > 0 ? 1.0 : 0.0)
        : (spentInCents / limitInCents).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 2,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_allocationIcon(bucket.iconKey), color: color, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(bucket.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              Text(
                over
                    ? 'Passou ${_money(-available)}'
                    : 'Ainda pode gastar ${_money(available)}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: over ? scheme.error : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: over ? scheme.error : color,
              backgroundColor: color.withValues(alpha: .13),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Gasto ${_money(spentInCents)} de ${_money(limitInCents)}',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          if (bucket.linkedCategories.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                for (final name in bucket.linkedCategories)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CategoryIcon(
                          name: name, color: color, size: 13, boxed: false),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant)),
                      )
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AllocationBucketInput {
  const _AllocationBucketInput({
    required this.name,
    required this.percent,
    required this.iconKey,
    required this.colorValue,
    required this.linkedCategories,
  });
  final String name;
  final int percent;
  final String iconKey;
  final int colorValue;
  final List<String> linkedCategories;
}

class _AllocationBucketDialog extends StatefulWidget {
  const _AllocationBucketDialog({required this.categories, this.bucket});
  final List<String> categories;
  final SalaryAllocationBucket? bucket;

  @override
  State<_AllocationBucketDialog> createState() =>
      _AllocationBucketDialogState();
}

class _AllocationBucketDialogState extends State<_AllocationBucketDialog> {
  static const _icons = ['home', 'target', 'sparkles', 'wallet', 'health'];
  static const _colors = [
    0xFF3D7A67,
    0xFF4F6BED,
    0xFFB64F21,
    0xFF7B5CC7,
    0xFFD14F68,
  ];
  late final _name = TextEditingController(text: widget.bucket?.name ?? '');
  late final _percent =
      TextEditingController(text: '${widget.bucket?.percent ?? 10}');
  late var _iconKey = widget.bucket?.iconKey ?? 'wallet';
  late var _colorValue = widget.bucket?.colorValue ?? _colors.first;
  late final Set<String> _selected = {
    ...?widget.bucket?.linkedCategories,
  };
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _percent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.bucket == null ? 'Nova divisão' : 'Editar divisão'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Nome'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _percent,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Percentual da renda', suffixText: '%'),
                ),
                const SizedBox(height: 16),
                Text('Ícone', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _icons
                      .map((key) => IconButton.filledTonal(
                            isSelected: _iconKey == key,
                            onPressed: () => setState(() => _iconKey = key),
                            icon: Icon(_allocationIcon(key)),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 14),
                Text('Cor', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: _colors
                      .map((value) => InkWell(
                            borderRadius: BorderRadius.circular(99),
                            onTap: () => setState(() => _colorValue = value),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Color(value),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: _colorValue == value
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                        : Colors.transparent,
                                    width: 2.5),
                              ),
                            ),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text('Categorias que consomem este limite',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: widget.categories
                      .map((name) => FilterChip(
                            label: Text(name),
                            selected: _selected.contains(name),
                            onSelected: (value) => setState(() => value
                                ? _selected.add(name)
                                : _selected.remove(name)),
                          ))
                      .toList(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(onPressed: _submit, child: const Text('Salvar')),
        ],
      );

  void _submit() {
    final percent = int.tryParse(_percent.text);
    if (_name.text.trim().isEmpty ||
        percent == null ||
        percent < 0 ||
        percent > 100) {
      setState(() => _error = 'Informe nome e percentual entre 0 e 100.');
      return;
    }
    Navigator.pop(
      context,
      _AllocationBucketInput(
        name: _name.text.trim(),
        percent: percent,
        iconKey: _iconKey,
        colorValue: _colorValue,
        linkedCategories: _selected.toList(),
      ),
    );
  }
}

IconData _allocationIcon(String key) => switch (key) {
      'home' => Icons.home_work_outlined,
      'target' => Icons.track_changes_rounded,
      'sparkles' => Icons.auto_awesome_outlined,
      'health' => Icons.favorite_outline_rounded,
      _ => Icons.account_balance_wallet_outlined,
    };

class SettingsPage extends StatelessWidget {
  const SettingsPage(
      {super.key,
      this.hideValues = false,
      required this.onThemeChanged,
      this.themePreference = 'dark',
      required this.quickPages,
      required this.onQuickPagesChanged,
      required this.profileName,
      required this.profileIncomeInCents,
      this.profilePhotoPath,
      required this.onEditProfile,
      required this.onExportBackup,
      required this.onRestoreBackup,
      this.onShowPrivacyPolicy,
      this.onManageCategoryIcons,
      this.animationsEnabled = true,
      this.onAnimationsChanged,
      this.sidebarTransparent = false,
      this.onSidebarTransparentChanged,
      this.classicLayout = false,
      this.onClassicLayoutChanged,
      this.onResetFinancialData});

  /// Abre o fluxo de apagar os dados financeiros (com cópia de segurança).
  final Future<void> Function()? onResetFinancialData;

  final bool sidebarTransparent;
  final ValueChanged<bool>? onSidebarTransparentChanged;
  final bool classicLayout;
  final ValueChanged<bool>? onClassicLayoutChanged;

  final VoidCallback? onShowPrivacyPolicy;
  final VoidCallback? onManageCategoryIcons;
  final bool animationsEnabled;
  final ValueChanged<bool>? onAnimationsChanged;
  final ValueChanged<String> onThemeChanged;
  final bool hideValues;
  final String themePreference;
  final List<int> quickPages;
  final ValueChanged<List<int>> onQuickPagesChanged;
  final String profileName;
  final int profileIncomeInCents;
  final String? profilePhotoPath;
  final VoidCallback onEditProfile;
  final Future<void> Function() onExportBackup;
  final Future<void> Function() onRestoreBackup;
  static const _quickLabels = <int, String>{
    0: 'Início',
    1: 'Finanças',
    2: 'Contas',
    3: 'Cartões',
    5: 'Investimentos',
    6: 'Organização',
    7: 'Metas',
    8: 'Relatórios',
    10: 'Assinaturas',
    11: 'Lista de desejos'
  };

  @override
  Widget build(BuildContext context) => _Page(
        heading: const PageHeading(
          eyebrow: 'PREFERÊNCIAS',
          title: 'Configurações',
          description: 'Aparência e parâmetros locais do Organiza.',
        ),
        content: Column(
          children: [
            if (MediaQuery.sizeOf(context).width >= 600) ...[
              Panel(
                title: 'Perfil local',
                subtitle:
                    'Uma identificação rápida, salva somente neste aparelho.',
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: .15),
                      backgroundImage:
                          LocalImageService.exists(profilePhotoPath)
                              ? FileImage(File(profilePhotoPath!))
                              : null,
                      child: LocalImageService.exists(profilePhotoPath)
                          ? null
                          : Icon(Icons.person_outline_rounded,
                              color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profileName.isEmpty
                                ? 'Ainda não configurado'
                                : profileName,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            profileIncomeInCents == 0
                                ? 'Adicione seu nome, renda e foto.'
                                : 'Renda mensal: ${hideValues ? '••••••' : FinancialRules.formatBrl(profileIncomeInCents)}',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: onEditProfile,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label:
                          Text(profileName.isEmpty ? 'Criar perfil' : 'Editar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            const Panel(
              title: 'Geral',
              child: DataListRow(
                icon: Icons.payments_outlined,
                title: 'Moeda e formato',
                subtitle: 'BRL · R\$ · dd/MM/yyyy',
                value: 'Brasil',
              ),
            ),
            const SizedBox(height: 14),
            AppearanceSection(
              themePreference: themePreference,
              onThemeChanged: onThemeChanged,
              sidebarTransparent: sidebarTransparent,
              onSidebarTransparentChanged: onSidebarTransparentChanged,
              classicLayout: classicLayout,
              onClassicLayoutChanged: onClassicLayoutChanged,
              animationsEnabled: animationsEnabled,
              onAnimationsChanged: onAnimationsChanged,
            ),
            const SizedBox(height: 14),
            if (MediaQuery.sizeOf(context).width < 600) ...[
              Panel(
                  title: 'Acesso rápido no celular',
                  subtitle:
                      'Escolha quatro áreas para a barra inferior. O botão Nova transação permanece no centro.',
                  child: Column(
                      children: List.generate(
                          4,
                          (slot) => Padding(
                                padding: const EdgeInsets.only(bottom: 9),
                                child: DropdownButtonFormField<int>(
                                    isExpanded: true,
                                    key: ValueKey(
                                        'quick-$slot-${quickPages[slot]}'),
                                    initialValue: quickPages[slot],
                                    decoration: InputDecoration(
                                        labelText: 'Atalho ${slot + 1}'),
                                    items: _quickLabels.entries
                                        .where((entry) =>
                                            entry.key == quickPages[slot] ||
                                            !quickPages.contains(entry.key))
                                        .map((entry) => DropdownMenuItem(
                                            value: entry.key,
                                            child: Text(entry.value)))
                                        .toList(),
                                    onChanged: (value) {
                                      if (value == null) return;
                                      final next = List<int>.of(quickPages);
                                      next[slot] = value;
                                      onQuickPagesChanged(next);
                                    }),
                              )))),
              const SizedBox(height: 14),
            ],
            if (onManageCategoryIcons != null) ...[
              Panel(
                title: 'Categorias',
                subtitle: 'Escolha um ícone pronto ou uma imagem sua para cada '
                    'categoria',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey('manage-category-icons'),
                    onPressed: onManageCategoryIcons,
                    icon: const Icon(Icons.category_outlined),
                    label: const Text('Ícones das categorias'),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Panel(
              title: 'Backup local',
              subtitle:
                  'Crie um arquivo protegido por senha para recuperar seus dados em outro dispositivo.',
              child: Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => onExportBackup(),
                    icon: const Icon(Icons.lock_outline_rounded),
                    label: const Text('Criar backup'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => onRestoreBackup(),
                    icon: const Icon(Icons.restore_rounded),
                    label: const Text('Restaurar backup'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Panel(
              title: 'Privacidade',
              child: DataListRow(
                icon: Icons.shield_outlined,
                title: 'Dados somente neste dispositivo',
                subtitle: 'Sem login online, analytics ou telemetria.',
                value: 'Local',
              ),
            ),
            const SizedBox(height: 14),
            Panel(
              title: 'Sobre o ${AppConstants.appName}',
              subtitle: AppConstants.appTagline,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DataListRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Versão',
                    subtitle: 'Aplicativo para Windows e Android',
                    value: AppConstants.appVersion,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 9,
                    runSpacing: 9,
                    children: [
                      if (onShowPrivacyPolicy != null)
                        OutlinedButton.icon(
                          onPressed: onShowPrivacyPolicy,
                          icon: const Icon(Icons.privacy_tip_outlined),
                          label: const Text('Política de privacidade'),
                        ),
                      OutlinedButton.icon(
                        onPressed: () => showLicensePage(
                          context: context,
                          applicationName: AppConstants.appName,
                          applicationVersion: AppConstants.appVersion,
                          applicationLegalese:
                              '© 2026 ${AppConstants.appName}. Todos os direitos reservados.',
                        ),
                        icon: const Icon(Icons.description_outlined),
                        label: const Text('Licenças de terceiros'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (onResetFinancialData != null) ...[
              const SizedBox(height: 14),
              Panel(
                title: 'Zona de perigo',
                subtitle: 'Apaga contas, lançamentos, cartões, metas, desejos, '
                    'tarefas e divisões. Perfil, pet, tema e layout ficam. '
                    'Uma cópia protegida é salva antes.',
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    key: const ValueKey('reset-financial-data'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                          color: Theme.of(context).colorScheme.error),
                    ),
                    onPressed: () => onResetFinancialData!(),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Apagar dados financeiros'),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
}

/// Selo das contas de investimento, que ficam fora do saldo disponível.
class _InvestmentAccountBadge extends StatelessWidget {
  const _InvestmentAccountBadge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.trending_up_rounded,
            size: 14, color: scheme.onSecondaryContainer),
        const SizedBox(width: 4),
        Flexible(
          child: Text('Fora do saldo disponível',
              style: TextStyle(
                  fontSize: 11.5, color: scheme.onSecondaryContainer)),
        ),
      ]),
    );
  }
}

class ComingSoonPage extends StatelessWidget {
  const ComingSoonPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Panel(
            title: title,
            subtitle: 'Módulo planejado',
            child: const EmptyState(
              icon: Icons.layers_outlined,
              title: 'Próxima etapa',
              description:
                  'Esta área ainda não registra dados. Contas, movimentações, cartões e tarefas já funcionam localmente.',
            ),
          ),
        ),
      );
}

class _Page extends StatelessWidget {
  const _Page({required this.heading, required this.content});

  final Widget heading;
  final Widget content;

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: ListView(
          padding: pagePadding(context),
          children: [heading, const SizedBox(height: 24), content],
        ),
      );
}

Widget _primaryAction(String label, VoidCallback onPressed) =>
    FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded, size: 18),
      label: Text(label),
    );

/// Miniatura de um tema em Aparência: desenha uma janela do app com as cores
/// reais do tema (barra lateral, título e cartões).
/// Seção "Aparência" no estilo de painel escuro: títulos em monoespaçada,
/// miniaturas grandes dos temas e chaves à direita.
class AppearanceSection extends StatelessWidget {
  const AppearanceSection({
    super.key,
    required this.themePreference,
    required this.onThemeChanged,
    this.sidebarTransparent = false,
    this.onSidebarTransparentChanged,
    this.classicLayout = false,
    this.onClassicLayoutChanged,
    this.animationsEnabled = true,
    this.onAnimationsChanged,
  });

  final String themePreference;
  final ValueChanged<String> onThemeChanged;
  final bool sidebarTransparent;
  final ValueChanged<bool>? onSidebarTransparentChanged;
  final bool classicLayout;
  final ValueChanged<bool>? onClassicLayoutChanged;
  final bool animationsEnabled;
  final ValueChanged<bool>? onAnimationsChanged;

  static const themes = [
    ('dark', 'Escuro'),
    ('light', 'Claro'),
    ('gold', 'Dourado'),
    ('twilight', 'Crepúsculo'),
    ('system', 'Automático'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final label = OrganizaTheme.mono.copyWith(
      fontSize: 15,
      color: scheme.onSurface,
      fontWeight: FontWeight.w500,
    );
    final hint = OrganizaTheme.mono.copyWith(
      fontSize: 13,
      color: scheme.onSurfaceVariant,
    );
    final systemReduced = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations;

    Widget toggleRow({
      required Key key,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool>? onChanged,
    }) =>
        MergeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: label),
                    const SizedBox(height: 4),
                    Text(subtitle, style: hint),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Switch(key: key, value: value, onChanged: onChanged),
            ],
          ),
        );

    return Container(
      key: const Key('appearance-section'),
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(
                scheme.surfaceContainerLow, Colors.white, dark ? .03 : 0)!,
            theme.cardTheme.color ?? scheme.surface,
          ],
        ),
        border: Border.all(
            color: dark
                ? Colors.white.withValues(alpha: .09)
                : scheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .35 : .06),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Aparência',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w400, letterSpacing: -.3),
          ),
          const SizedBox(height: 26),
          Text('Tema', style: label),
          const SizedBox(height: 4),
          Text('Escolha as cores da interface', style: hint),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth > 820
                ? 5
                : constraints.maxWidth > 480
                    ? 3
                    : 2;
            final width = (constraints.maxWidth - 14 * (columns - 1)) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final (id, name) in themes)
                  SizedBox(
                    width: width,
                    child: ThemePreviewOption(
                      key: ValueKey('theme-option-$id'),
                      themeId: id,
                      label: name,
                      selected: themePreference == id,
                      onTap: () => onThemeChanged(id),
                      large: true,
                    ),
                  ),
              ],
            );
          }),
          const SizedBox(height: 26),
          toggleRow(
            key: const ValueKey('sidebar-transparent-toggle'),
            title: 'Barra lateral',
            subtitle: 'Deixar a barra lateral transparente',
            value: sidebarTransparent,
            onChanged: onSidebarTransparentChanged,
          ),
          const SizedBox(height: 22),
          toggleRow(
            key: const ValueKey('classic-layout-toggle'),
            title: 'Layout clássico',
            subtitle:
                'Finanças, Cartões, Organização, Metas e Lista de desejos com a organização anterior',
            value: classicLayout,
            onChanged: onClassicLayoutChanged,
          ),
          const SizedBox(height: 22),
          toggleRow(
            key: const ValueKey('animations-toggle'),
            title: 'Animações',
            subtitle: systemReduced
                ? 'O Windows está com "reduzir movimento" ativo'
                : 'Movimentos, efeitos de vidro e transições',
            value: animationsEnabled,
            onChanged: onAnimationsChanged,
          ),
        ],
      ),
    );
  }
}

class ThemePreviewOption extends StatelessWidget {
  const ThemePreviewOption({
    super.key,
    required this.themeId,
    required this.label,
    required this.selected,
    required this.onTap,
    this.large = false,
  });

  final String themeId;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Miniatura que ocupa a largura disponível, como na seção Aparência.
  final bool large;

  static OrganizaPalette _palette(String id) => switch (id) {
        'light' => OrganizaPalette.light,
        'gold' => OrganizaPalette.gold,
        'twilight' => OrganizaPalette.twilight,
        _ => OrganizaPalette.graphite,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final preview = themeId == 'system'
        ? Row(
            children: [
              Expanded(
                  child: _Window(palette: _palette('light'), clipRight: true)),
              Expanded(
                  child: _Window(palette: _palette('dark'), clipLeft: true)),
            ],
          )
        : _Window(palette: _palette(themeId));
    return Semantics(
      button: true,
      selected: selected,
      label: 'Tema $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: large ? double.infinity : 132,
              height: large ? null : 86,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? scheme.onSurface : scheme.outlineVariant,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: large
                    ? AspectRatio(aspectRatio: 1.45, child: preview)
                    : preview,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color:
                        selected ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Window extends StatelessWidget {
  const _Window({
    required this.palette,
    this.clipLeft = false,
    this.clipRight = false,
  });

  final OrganizaPalette palette;
  final bool clipLeft;
  final bool clipRight;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget bar(double width, Color color) => Container(
          constraints: BoxConstraints(maxWidth: width),
          height: 4,
          margin: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        );
    return ColoredBox(
      color: p.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 0, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!clipLeft)
              SizedBox(
                width: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          width: 3,
                          height: 3,
                          margin: const EdgeInsets.only(right: 2, bottom: 8),
                          decoration: BoxDecoration(
                            color: p.textMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ]),
                    bar(16, p.textMuted.withValues(alpha: .6)),
                    bar(12, p.textMuted.withValues(alpha: .4)),
                    bar(14, p.textMuted.withValues(alpha: .4)),
                  ],
                ),
              ),
            Expanded(
              child: Container(
                margin: EdgeInsets.only(left: clipLeft ? 0 : 4, top: 6),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: p.card,
                  border: Border.all(color: p.hairline),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(8),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(18, p.text.withValues(alpha: .7)),
                    bar(30, p.textMuted.withValues(alpha: .4)),
                    const SizedBox(height: 4),
                    Row(children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Container(
                            height: 14,
                            margin: const EdgeInsets.only(right: 4),
                            decoration: BoxDecoration(
                              color: p.containerHigh,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                    ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
