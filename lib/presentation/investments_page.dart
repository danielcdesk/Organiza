import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/financial_rules.dart';
import '../domain/investment_rules.dart';
import '../domain/models.dart';
import 'bank_widgets.dart';
import 'investment_hologram.dart';
import 'shared_widgets.dart';

String _percent(double rate, {int decimals = 2}) =>
    (rate * 100).toStringAsFixed(decimals).replaceAll('.', ',');

class InvestmentsPage extends StatelessWidget {
  const InvestmentsPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<String> onEdit;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final positions = store.investments;
    final invested = InvestmentRules.totalInvested(positions);
    final current = InvestmentRules.currentBalance(positions);
    final profit = InvestmentRules.profit(positions);
    final rate = InvestmentRules.returnRate(positions);
    final positive = profit >= 0;
    String money(int value) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(value);

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Patrimônio e alocação',
          title: 'Minha carteira',
          description:
              'Consolide ativos, acompanhe rentabilidade e organize vencimentos de renda fixa.',
          actions: [
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Adicionar ativo'),
            ),
          ],
        ),
        const SizedBox(height: 26),
        if (positions.isEmpty)
          Panel(
            title: 'Sua carteira',
            subtitle: 'Sem integração bancária ou cotações em tempo real',
            child: EmptyState(
              icon: Icons.show_chart_rounded,
              title: 'Nenhum investimento cadastrado',
              description:
                  'Adicione uma posição com o valor investido e o saldo atual para acompanhar a rentabilidade.',
              actionLabel: 'Adicionar ativo',
              onAction: onAdd,
            ),
          )
        else ...[
          LayoutBuilder(
            builder: (context, constraints) {
              final summary = _PortfolioSummary(
                current: money(current),
                invested: money(invested),
                profit: money(profit),
                rate: rate,
                positive: positive,
                hideValues: hideValues,
              );
              final allocation = _AllocationPanel(
                  positions: positions, hideValues: hideValues);
              if (constraints.maxWidth < 600) return summary;
              if (constraints.maxWidth < 920) {
                return Column(
                  children: [summary, const SizedBox(height: 14), allocation],
                );
              }
              return SizedBox(
                height: 252,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 3, child: summary),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: allocation),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _HologramPanel(
            positions: positions,
            mode: store.investmentViewPreference,
            onModeChanged: store.saveInvestmentViewPreference,
          ),
          const SizedBox(height: 14),
          _PortfolioHighlights(
            positions: positions,
            current: current,
            profit: profit,
            rate: rate,
            today: store.clock.now(),
            hideValues: hideValues,
          ),
          const SizedBox(height: 14),
          _PositionsPanel(
            positions: positions,
            hideValues: hideValues,
            onEdit: onEdit,
            onDelete: onDelete,
          ),
          if (MediaQuery.sizeOf(context).width < 600) ...[
            const SizedBox(height: 14),
            _AllocationPanel(positions: positions, hideValues: hideValues),
          ],
          if (positions
              .any((item) => item.type == InvestmentType.fixedIncome)) ...[
            const SizedBox(height: 14),
            _FixedIncomePanel(
              positions: positions
                  .where((item) => item.type == InvestmentType.fixedIncome)
                  .toList(),
              hideValues: hideValues,
            ),
          ],
        ],
      ],
    );
  }
}

class _HologramPanel extends StatelessWidget {
  const _HologramPanel({
    required this.positions,
    required this.mode,
    required this.onModeChanged,
  });

  final List<InvestmentPosition> positions;
  final String mode;
  final ValueChanged<String> onModeChanged;

  static Color _classColor(InvestmentType type) => switch (type) {
        InvestmentType.fixedIncome => const Color(0xFF3DD68C),
        InvestmentType.stock => const Color(0xFF7C6CF0),
        InvestmentType.fund => const Color(0xFF4CB4E8),
        InvestmentType.etf => const Color(0xFFE0367A),
        InvestmentType.crypto => const Color(0xFFF5A524),
        _ => const Color(0xFFF0506E),
      };

  @override
  Widget build(BuildContext context) {
    final index = holoModes.indexWhere((item) => item.$1 == mode);
    final types = {for (final p in positions) p.type};
    return Panel(
      title: 'Holograma da carteira',
      subtitle: 'Altura = valor atual · profundidade = rentabilidade · '
          'arraste para girar',
      trailing: ExpandedTabs(
        key: const Key('hologram-modes'),
        tabs: const [
          ExpandedTab(Icons.bubble_chart_outlined, 'Bolhas'),
          ExpandedTab(Icons.push_pin_outlined, 'Pinos'),
          ExpandedTab(Icons.waves_rounded, 'Ondas'),
        ],
        selected: index < 0 ? 0 : index,
        onSelected: (value) => onModeChanged(holoModes[value].$1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InvestmentHologram(
            mode: mode,
            points: [
              for (final position in positions)
                HoloPoint(
                  label: position.name,
                  investedInCents: position.investedAmountInCents,
                  currentInCents: position.currentValueInCents,
                  color: _classColor(position.type),
                ),
            ],
          ),
          if (mode == 'bubbles') ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final type in types)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _classColor(type),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(investmentTypeName(type),
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PortfolioHighlights extends StatelessWidget {
  const _PortfolioHighlights({
    required this.positions,
    required this.current,
    required this.profit,
    required this.rate,
    required this.today,
    required this.hideValues,
  });

  final List<InvestmentPosition> positions;
  final int current;
  final int profit;
  final double rate;
  final DateTime today;
  final bool hideValues;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final largest = positions.reduce(
        (a, b) => b.currentValueInCents > a.currentValueInCents ? b : a);
    final share = current <= 0 ? 0.0 : largest.currentValueInCents / current;
    final day = DateTime(today.year, today.month, today.day);
    final upcoming = positions
        .where((item) =>
            item.maturityDate != null && !item.maturityDate!.isBefore(day))
        .toList()
      ..sort((a, b) => a.maturityDate!.compareTo(b.maturityDate!));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final positive = profit >= 0;
    final tiles = [
      KpiTile(
        icon: Icons.workspace_premium_outlined,
        label: 'Maior posição',
        value: largest.currentValueInCents,
        format: FinancialRules.formatBrl,
        color: scheme.primary,
        caption: '${largest.name} · ${(share * 100).round()}% da carteira',
        hideValues: hideValues,
      ),
      KpiTile(
        icon:
            positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
        label: 'Resultado',
        value: profit,
        format: (value) => FinancialRules.formatBrl(value, signed: true),
        color: positive ? const Color(0xFF3DD68C) : const Color(0xFFF0506E),
        caption: hideValues
            ? 'variação acumulada simples'
            : '${positive ? '+' : ''}${_percent(rate, decimals: 1)}% sobre o aplicado',
        hideValues: hideValues,
      ),
      next == null
          ? KpiTile(
              icon: Icons.layers_outlined,
              label: 'Posições',
              value: positions.length,
              format: (value) => value == 1 ? '1 ativo' : '$value ativos',
              color: const Color(0xFF4CB4E8),
              caption: 'Nenhum vencimento futuro informado',
            )
          : KpiTile(
              icon: Icons.event_outlined,
              label: 'Próximo vencimento',
              value: next.currentValueInCents,
              format: FinancialRules.formatBrl,
              color: const Color(0xFFF5A524),
              caption: '${next.name} · ${shortDate(next.maturityDate!)}',
              hideValues: hideValues,
            ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width > 820 ? 3 : (width > 520 ? 2 : 1);
        final tileWidth = (width - (columns - 1) * 12) / columns;
        return Wrap(
          key: const Key('investment-highlights'),
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final tile in tiles) SizedBox(width: tileWidth, child: tile),
          ],
        );
      },
    );
  }
}

class _PortfolioSummary extends StatelessWidget {
  const _PortfolioSummary({
    required this.current,
    required this.invested,
    required this.profit,
    required this.rate,
    required this.positive,
    required this.hideValues,
  });

  final String current;
  final String invested;
  final String profit;
  final double rate;
  final bool positive;
  final bool hideValues;

  @override
  Widget build(BuildContext context) => Panel(
        title: 'Carteira consolidada',
        subtitle: 'Valores informados manualmente · variação acumulada simples',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(current,
                    style: Theme.of(context).textTheme.displaySmall),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: (positive
                          ? const Color(0xFF258A5A)
                          : const Color(0xFFC94D4D))
                      .withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  hideValues
                      ? '••••••'
                      : '${positive ? '+' : ''}${_percent(rate, decimals: 1)}%',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: positive
                        ? const Color(0xFF258A5A)
                        : const Color(0xFFC94D4D),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                    child: _Value(label: 'Total aplicado', value: invested)),
                Expanded(
                  child: _Value(
                    label: 'Variação acumulada',
                    value: hideValues
                        ? '••••••'
                        : '${positive ? '+' : ''}${_percent(rate, decimals: 1)}%',
                    color: positive
                        ? const Color(0xFF258A5A)
                        : const Color(0xFFC94D4D),
                  ),
                ),
                Expanded(
                  child: _Value(
                    label: 'Resultado',
                    value: profit,
                    color: positive
                        ? const Color(0xFF258A5A)
                        : const Color(0xFFC94D4D),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _Value extends StatelessWidget {
  const _Value({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12)),
          const SizedBox(height: 5),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.fade,
              style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        ],
      );
}

class _AllocationPanel extends StatelessWidget {
  const _AllocationPanel({required this.positions, required this.hideValues});

  final List<InvestmentPosition> positions;
  final bool hideValues;

  static const _colors = [
    Color(0xFF7C6CF0),
    Color(0xFF3DD68C),
    Color(0xFFF5A524),
    Color(0xFF4CB4E8),
    Color(0xFFF0506E),
    Color(0xFF9D9DA6),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totals = <InvestmentType, int>{};
    for (final position in positions) {
      totals.update(
          position.type, (value) => value + position.currentValueInCents,
          ifAbsent: () => position.currentValueInCents);
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = totals.values.fold(0, (sum, value) => sum + value);
    return Panel(
      title: 'Alocação por classe',
      subtitle: 'Diversificação da carteira',
      child: Row(children: [
        DonutWithCenter(
          key: const Key('allocation-donut'),
          size: 128,
          thickness: 14,
          segments: [
            for (var index = 0; index < entries.length; index++)
              (
                math.max(0, entries[index].value).toDouble(),
                _colors[index % _colors.length],
              ),
          ],
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Total', style: theme.textTheme.bodySmall),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hideValues ? '••••••' : FinancialRules.formatBrl(total),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              Text(
                entries.length == 1 ? '1 classe' : '${entries.length} classes',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: List.generate(entries.length, (index) {
              final entry = entries[index];
              final share = total <= 0 ? 0 : entry.value / total;
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _colors[index % _colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(investmentTypeName(entry.key),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                  Text('${(share * 100).round()}%',
                      style: TextStyle(
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: theme.colorScheme.onSurfaceVariant)),
                ]),
              );
            }),
          ),
        ),
      ]),
    );
  }
}

class _PositionsPanel extends StatelessWidget {
  const _PositionsPanel(
      {required this.positions,
      required this.hideValues,
      required this.onEdit,
      required this.onDelete});

  final List<InvestmentPosition> positions;
  final bool hideValues;
  final ValueChanged<String> onEdit;
  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) => Panel(
        title: 'Posições',
        subtitle:
            '${positions.length} ativo${positions.length == 1 ? '' : 's'}',
        child: Column(children: [
          for (final position in positions)
            _PositionEntry(
              position: position,
              hideValues: hideValues,
              onEdit: () => onEdit(position.id),
              onDelete: () => onDelete(position.id),
            ),
        ]),
      );
}

class _PositionEntry extends StatelessWidget {
  const _PositionEntry(
      {required this.position,
      required this.hideValues,
      required this.onEdit,
      required this.onDelete});

  final InvestmentPosition position;
  final bool hideValues;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final result =
        position.currentValueInCents - position.investedAmountInCents;
    final positive = result >= 0;
    final resultColor =
        positive ? const Color(0xFF258A5A) : const Color(0xFFC94D4D);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border:
            Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconTile(
              icon: investmentTypeIcon(position.type),
              color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(position.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(_positionSubtitle(position),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          )),
          PopupMenuButton<String>(
            tooltip: 'Ações de ${position.name}',
            onSelected: (action) => action == 'edit' ? onEdit() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Editar posição')),
              PopupMenuItem(value: 'delete', child: Text('Excluir posição')),
            ],
          ),
        ]),
        const SizedBox(height: 15),
        LayoutBuilder(builder: (context, constraints) {
          final metricWidth = constraints.maxWidth < 600
              ? (constraints.maxWidth - 12) / 2
              : (constraints.maxWidth - 24) / 3;
          return Wrap(spacing: 12, runSpacing: 14, children: [
            _PositionMetric(
              width: metricWidth,
              label: 'Total aplicado',
              value: hideValues
                  ? '••••••'
                  : FinancialRules.formatBrl(position.investedAmountInCents),
            ),
            _PositionMetric(
              width: metricWidth,
              label: 'Valor atual',
              value: hideValues
                  ? '••••••'
                  : FinancialRules.formatBrl(position.currentValueInCents),
            ),
            _PositionMetric(
              width: metricWidth,
              label: 'Variação acumulada',
              value: hideValues
                  ? '••••••'
                  : '${positive ? '+' : ''}${FinancialRules.formatBrl(result)}',
              detail: hideValues
                  ? null
                  : '${positive ? '+' : ''}${_percent(InvestmentRules.positionReturnRate(position))}%',
              color: resultColor,
            ),
          ]);
        }),
        if (position.quotedRateBasisPoints != null) ...[
          const SizedBox(height: 13),
          Text(
              hideValues
                  ? 'Taxa informada: ••••••'
                  : 'Taxa informada: ${_percent(position.quotedRateBasisPoints! / 10000)}% ${position.quotedRatePeriod == InvestmentRatePeriod.monthly ? 'ao mês' : 'ao ano'}',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ]),
    );
  }
}

class _PositionMetric extends StatelessWidget {
  const _PositionMetric(
      {required this.width,
      required this.label,
      required this.value,
      this.detail,
      this.color});

  final double width;
  final String label;
  final String value;
  final String? detail;
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 4),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        if (detail != null)
          Text(detail!,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ]));
}

String _positionSubtitle(InvestmentPosition position) {
  final details = <String>[investmentTypeName(position.type)];
  if (position.fixedIncomeType != null) {
    details.add(fixedIncomeTypeName(position.fixedIncomeType!));
  }
  if (position.institutionName != null) details.add(position.institutionName!);
  if (position.yieldPaymentDay != null) {
    details.add('Rendimento: dia ${position.yieldPaymentDay}');
  }
  return details.join(' · ');
}

class _FixedIncomePanel extends StatelessWidget {
  const _FixedIncomePanel({required this.positions, required this.hideValues});

  final List<InvestmentPosition> positions;
  final bool hideValues;

  @override
  Widget build(BuildContext context) {
    final sorted = List<InvestmentPosition>.of(positions)
      ..sort((a, b) {
        if (a.maturityDate == null) return 1;
        if (b.maturityDate == null) return -1;
        return a.maturityDate!.compareTo(b.maturityDate!);
      });
    return Panel(
      title: 'Renda fixa',
      subtitle: 'Tipos, emissores e próximos vencimentos',
      trailing: StatusPill(
          label: positions.length == 1
              ? '1 posição'
              : '${positions.length} posições'),
      child: Column(
        children: sorted.map((position) {
          final maturity = position.maturityDate;
          return DataListRow(
            icon: Icons.lock_clock_outlined,
            iconColor: Theme.of(context).colorScheme.primary,
            title: position.name,
            subtitle: [
              fixedIncomeTypeName(
                  position.fixedIncomeType ?? FixedIncomeType.other),
              position.institutionName ?? 'Emissor não informado',
              maturity == null
                  ? 'Sem vencimento informado'
                  : 'Vence em ${shortDate(maturity)}',
              if (position.quotedRateBasisPoints != null)
                hideValues
                    ? 'Taxa informada ••••••'
                    : '${_percent(position.quotedRateBasisPoints! / 10000)}% ${position.quotedRatePeriod == InvestmentRatePeriod.monthly ? 'ao mês' : 'ao ano'}',
              if (position.yieldPaymentDay != null)
                'Crédito dia ${position.yieldPaymentDay}',
            ].join(' · '),
            value: hideValues
                ? '••••••'
                : FinancialRules.formatBrl(position.currentValueInCents),
          );
        }).toList(),
      ),
    );
  }
}
