import 'package:flutter/material.dart';

import '../domain/financial_rules.dart';
import '../domain/models.dart';
import '../domain/spending_benchmark.dart';
import 'icon_gallery.dart';
import 'organiza_theme.dart';
import 'shared_widgets.dart';

/// Card "Gastos do mês" no estilo benchmark: total, variação contra o mês
/// anterior, barra contra a média de 6 meses, maiores categorias e a régua
/// da taxa de economia.
class SpendingBenchmarkCard extends StatelessWidget {
  const SpendingBenchmarkCard({
    super.key,
    required this.transactions,
    required this.month,
    required this.hideValues,
  });

  final List<TransactionRecord> transactions;
  final DateTime month;
  final bool hideValues;

  String _money(int cents) =>
      hideValues ? '••••••' : FinancialRules.formatBrl(cents);

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final data = SpendingBenchmark.of(transactions, month);
    if (!data.hasData) {
      return HairlineSection(
        title: 'Gastos do mês',
        child: Row(
          children: [
            Icon(Icons.insights_outlined,
                color: theme.colorScheme.onSurfaceVariant),
            SizedBox(width: tokens.spaceSm),
            const Expanded(
              child: Text(
                'Registre despesas para comparar seus gastos com os meses '
                'anteriores.',
              ),
            ),
          ],
        ),
      );
    }
    return HairlineSection(
      title: 'Gastos do mês',
      child: Column(
        key: const Key('spending-benchmark'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: tokens.spaceMd,
            runSpacing: tokens.spaceSm,
            children: [
              Text(
                _money(data.monthTotal),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              _ChangeBadge(change: data.changeVsPrevious),
            ],
          ),
          SizedBox(height: tokens.spaceLg),
          _CompareBars(
            month: data.monthTotal,
            average: data.averageSixMonths,
            monthLabel: _money(data.monthTotal),
            averageLabel: _money(data.averageSixMonths),
          ),
          if (data.topCategories.isNotEmpty) ...[
            SizedBox(height: tokens.spaceLg),
            Text('Maiores categorias', style: theme.textTheme.labelLarge),
            SizedBox(height: tokens.spaceSm),
            _CategoryBreakdown(
              entries: data.topCategories,
              total: data.monthTotal,
              money: _money,
            ),
          ],
          SizedBox(height: tokens.spaceLg),
          _SavingsScale(rate: data.savingsRate),
        ],
      ),
    );
  }
}

Duration _motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ms);

String _percent(double value) => '${(value * 100).round()}%';

class _ChangeBadge extends StatelessWidget {
  const _ChangeBadge({required this.change});

  final double? change;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final value = change;
    if (value == null) {
      return Text('sem mês anterior para comparar',
          style: theme.textTheme.bodySmall);
    }
    final rounded = (value * 100).round();
    final Color color;
    final IconData icon;
    final String text;
    if (rounded < 0) {
      color = tokens.positive;
      icon = Icons.arrow_downward_rounded;
      text = '${_percent(-value)} menos que o mês anterior';
    } else if (rounded > 0) {
      color = theme.colorScheme.error;
      icon = Icons.arrow_upward_rounded;
      text = '${_percent(value)} mais que o mês anterior';
    } else {
      color = theme.colorScheme.onSurfaceVariant;
      icon = Icons.drag_handle_rounded;
      text = 'igual ao mês anterior';
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              text,
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompareBars extends StatelessWidget {
  const _CompareBars({
    required this.month,
    required this.average,
    required this.monthLabel,
    required this.averageLabel,
  });

  final int month;
  final int average;
  final String monthLabel;
  final String averageLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = month > average ? month : average;
    double share(int value) => top == 0 ? 0 : value / top;
    final over = average > 0 && month > average;
    return Column(
      children: [
        _Bar(
          label: 'Este mês',
          value: monthLabel,
          share: share(month),
          color: over ? scheme.error : scheme.primary,
        ),
        const SizedBox(height: 10),
        _Bar(
          label: 'Média 6 meses',
          value: average == 0 ? 'sem histórico' : averageLabel,
          share: share(average),
          color: scheme.onSurfaceVariant.withValues(alpha: .55),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.value,
    required this.share,
    required this.color,
  });

  final String label;
  final String value;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
            Text(
              value,
              style: theme.textTheme.labelLarge?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: theme.colorScheme.onSurface.withValues(alpha: .07),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: share.clamp(0, 1).toDouble()),
                  duration: _motion(context, 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value,
                    heightFactor: 1,
                    child: ColoredBox(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Régua da taxa de economia: −10% a 30%+, em quatro faixas.
class _SavingsScale extends StatelessWidget {
  const _SavingsScale({required this.rate});

  final double? rate;

  static const _bands = [
    Color(0xFFE5484D), // abaixo de 0%
    Color(0xFFF08C2E), // 0–10%
    Color(0xFFE8C547), // 10–20%
    Color(0xFF30A46C), // 20% ou mais
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = rate;
    if (value == null) {
      return Text(
        'Sem receitas neste mês para calcular a taxa de economia.',
        style: theme.textTheme.bodySmall,
      );
    }
    final band = value < 0
        ? 0
        : value < .10
            ? 1
            : value < .20
                ? 2
                : 3;
    final position = ((value + .10) / .40).clamp(0, 1).toDouble();
    return Semantics(
      label: 'Taxa de economia: ${_percent(value)}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Taxa de economia',
                      style: theme.textTheme.labelLarge),
                ),
                Text(
                  _percent(value),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: _bands[band],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return SizedBox(
                  height: 22,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 7,
                        height: 8,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < _bands.length; i++)
                                Expanded(
                                  child: ColoredBox(
                                    color: _bands[i]
                                        .withValues(alpha: i == band ? 1 : .35),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: position),
                        duration: _motion(context, 900),
                        curve: Curves.easeOutBack,
                        builder: (context, t, _) => Positioned(
                          left: (width * t.clamp(0, 1)) - 11,
                          top: 0,
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: _bands[band], width: 4),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                height: 16,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (index, tick)
                        in const ['0', '10%', '20%', '30%+'].indexed)
                      Positioned(
                        left: constraints.maxWidth * (index + 1) / 4 -
                            (index == 3 ? 30 : 12),
                        child: Text(tick, style: theme.textTheme.labelSmall),
                      ),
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

/// Cores fixas e vivas da divisão por categoria, independentes do tema.
const breakdownColors = [
  Color(0xFF7C6CF0),
  Color(0xFF3DD68C),
  Color(0xFFF5A524),
  Color(0xFFF0506E),
  Color(0xFF4CB4E8),
];

/// Maiores categorias como no "Budget breakdown" das referências: um bloco
/// por categoria com faixa de cor no topo e uma barra segmentada abaixo.
class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({
    required this.entries,
    required this.total,
    required this.money,
  });

  final List<MapEntry<String, int>> entries;
  final int total;
  final String Function(int) money;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    double share(int value) => total <= 0 ? 0 : value / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, entry) in entries.indexed)
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 132, maxWidth: 220),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border(
                      top: BorderSide(
                        color: breakdownColors[index % breakdownColors.length],
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CategoryIcon(name: entry.key, size: 14, boxed: false),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              entry.key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${(share(entry.value) * 100).toStringAsFixed(1).replaceAll('.', ',')}% · ${money(entry.value)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 5,
            child: Row(
              children: [
                for (final (index, entry) in entries.indexed) ...[
                  if (index > 0) const SizedBox(width: 4),
                  Expanded(
                    flex: (share(entry.value) * 1000).round().clamp(1, 1000),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: breakdownColors[index % breakdownColors.length],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
                if (entries.isNotEmpty)
                  Builder(builder: (context) {
                    final rest = 1 -
                        entries.fold<double>(
                            0, (sum, e) => sum + share(e.value));
                    if (rest <= .005) return const SizedBox.shrink();
                    return Expanded(
                      flex: (rest * 1000).round().clamp(1, 1000),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
