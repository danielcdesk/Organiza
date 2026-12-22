import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/financial_rules.dart';
import '../domain/insight_rules.dart';
import 'shared_widgets.dart';

/// Achados do mês, calculados no aparelho a partir do que foi lançado.
class InsightsPage extends StatelessWidget {
  const InsightsPage({
    super.key,
    required this.store,
    required this.hideValues,
  });

  final OrganizaStore store;
  final bool hideValues;

  /// Valores em reais dentro dos textos dos achados (ex.: "R$ 1.234,56").
  static final _moneyPattern = RegExp(r'-?R\$\s?[\d.]+,\d{2}');

  @override
  Widget build(BuildContext context) {
    final insights = InsightRules.build(
      transactions: store.transactions,
      cards: store.creditCards,
      purchases: store.cardPurchases,
      subscriptions: store.subscriptions,
      budgets: store.budgets,
      goals: store.financialGoals,
      today: clock.now(),
    );
    final count = switch (insights.length) {
      0 => 'Nenhum achado este mês',
      1 => '1 achado este mês',
      final n => '$n achados este mês',
    };
    return ListView(
      padding: pagePadding(context),
      children: [
        const PageHeading(
          eyebrow: 'Análise',
          title: 'Análises',
          description:
              'Achados calculados no seu aparelho a partir do que você lançou.',
        ),
        const SizedBox(height: 26),
        Panel(
          title: 'O que chamou atenção',
          subtitle: count,
          child: insights.isEmpty
              ? const EmptyState(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Tudo em ordem por aqui',
                  description:
                      'Lance suas movimentações, assinaturas e metas para receber achados sobre o mês.',
                )
              : LayoutBuilder(builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  const gap = 12.0;
                  final width = wide
                      ? (constraints.maxWidth - gap) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final insight in insights)
                        SizedBox(
                          width: width,
                          child: _InsightTile(
                            insight: insight,
                            detail: hideValues
                                ? insight.detail
                                    .replaceAll(_moneyPattern, '••••••')
                                : insight.detail,
                            value: hideValues
                                ? '••••••'
                                : FinancialRules.formatBrl(
                                    insight.amountInCents),
                          ),
                        ),
                    ],
                  );
                }),
        ),
      ],
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.insight,
    required this.detail,
    required this.value,
  });

  final Insight insight;
  final String detail;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (color, icon, label) = switch (insight.severity) {
      InsightSeverity.attention => (
          scheme.error,
          Icons.error_outline_rounded,
          'Atenção'
        ),
      InsightSeverity.warning => (
          scheme.tertiary,
          Icons.trending_up_rounded,
          'Aviso'
        ),
      InsightSeverity.tip => (
          scheme.primary,
          Icons.lightbulb_outline_rounded,
          'Dica'
        ),
    };
    return Semantics(
      label: '$label: ${insight.title}',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: .28)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    insight.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
