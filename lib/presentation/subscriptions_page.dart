import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/financial_rules.dart';
import 'shared_widgets.dart';
import 'subscription_platform_mark.dart';

class SubscriptionsPage extends StatelessWidget {
  const SubscriptionsPage(
      {super.key,
      required this.store,
      required this.hideValues,
      required this.onAdd,
      required this.onDelete,
      required this.onEdit,
      required this.onActiveChanged});
  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<String> onDelete;
  final ValueChanged<String> onEdit;
  final void Function(String id, bool active) onActiveChanged;

  @override
  Widget build(BuildContext context) {
    final active = store.subscriptions.where((item) => item.isActive).toList();
    final total = active.fold(0, (sum, item) => sum + item.amountInCents);
    final now = clock.now();
    DateTime nextDate(int day) {
      DateTime forMonth(int offset) {
        final month = DateTime(now.year, now.month + offset);
        final last = DateTime(month.year, month.month + 1, 0).day;
        return DateTime(month.year, month.month, day.clamp(1, last));
      }

      final thisMonth = forMonth(0);
      return thisMonth.isBefore(DateTime(now.year, now.month, now.day))
          ? forMonth(1)
          : thisMonth;
    }

    final upcoming = [
      ...active
    ]..sort((a, b) => nextDate(a.billingDay).compareTo(nextDate(b.billingDay)));
    final nextItem = upcoming.isEmpty ? null : upcoming.first;
    final next = nextItem == null ? null : nextDate(nextItem.billingDay);
    String money(int cents) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(cents);
    String dayMonth(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
    final paused = store.subscriptions.where((item) => !item.isActive);
    final ordered = [...upcoming, ...paused];
    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Recorrências',
          title: 'Assinaturas',
          description:
              'Organize cobranças recorrentes e saiba quanto já está comprometido no mês.',
          actions: [
            FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nova assinatura'))
          ],
        ),
        const SizedBox(height: 26),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: LayoutBuilder(builder: (context, constraints) {
              final metrics = <Widget>[
                _Metric(
                  label: 'Comprometido por mês',
                  value: money(total),
                  caption: active.length == 1
                      ? '1 assinatura ativa'
                      : '${active.length} assinaturas ativas',
                  color: Theme.of(context).colorScheme.primary,
                ),
                _Metric(
                  key: const Key('subscriptions-yearly'),
                  label: 'Custo em 12 meses',
                  value: money(total * 12),
                  caption: 'se nada mudar',
                ),
                _Metric(
                  key: const Key('subscriptions-next'),
                  label: 'Próxima cobrança',
                  value: next == null ? '—' : dayMonth(next),
                  caption: nextItem == null
                      ? 'nenhuma ativa'
                      : '${nextItem.name} · ${money(nextItem.amountInCents)}',
                ),
              ];
              if (constraints.maxWidth < 600) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    metrics[0],
                    const Divider(height: 25),
                    metrics[1],
                    const Divider(height: 25),
                    metrics[2],
                  ],
                );
              }
              return Row(children: [
                Expanded(child: metrics[0]),
                _Divider(),
                Expanded(child: metrics[1]),
                _Divider(),
                Expanded(child: metrics[2]),
              ]);
            }),
          ),
        ),
        const SizedBox(height: 14),
        Panel(
            title: 'Cobranças recorrentes',
            subtitle:
                '${active.length} ativa${active.length == 1 ? '' : 's'} · ${store.subscriptions.length - active.length} pausada${store.subscriptions.length - active.length == 1 ? '' : 's'}',
            child: store.subscriptions.isEmpty
                ? EmptyState(
                    icon: Icons.autorenew_rounded,
                    title: 'Organize suas assinaturas',
                    description:
                        'Adicione streaming, academia, seguros e outros compromissos fixos.',
                    actionLabel: 'Adicionar assinatura',
                    onAction: onAdd)
                : Column(
                    children: ordered
                        .map((item) => DataListRow(
                            icon: Icons.autorenew_rounded,
                            leading: Opacity(
                              opacity: item.isActive ? 1 : .55,
                              child: SubscriptionPlatformMark(
                                name: item.name,
                                category: item.category,
                                iconKey: item.iconKey,
                                customIconPath: item.customIconPath,
                              ),
                            ),
                            iconColor: Theme.of(context).colorScheme.primary,
                            title: item.name,
                            subtitle:
                                '${item.category} · ${item.isActive ? 'próxima em ${dayMonth(nextDate(item.billingDay))} · ${money(item.amountInCents * 12)} por ano' : 'pausada'}',
                            value: money(item.amountInCents),
                            valueColor: item.isActive
                                ? Theme.of(context).colorScheme.onSurface
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                            trailing: PopupMenuButton<String>(
                                tooltip: 'Ações da assinatura',
                                onSelected: (action) {
                                  if (action == 'edit') onEdit(item.id);
                                  if (action == 'toggle') {
                                    onActiveChanged(item.id, !item.isActive);
                                  }
                                  if (action == 'delete') onDelete(item.id);
                                },
                                itemBuilder: (_) => [
                                      const PopupMenuItem(
                                          value: 'edit', child: Text('Editar')),
                                      PopupMenuItem(
                                          value: 'toggle',
                                          child: Text(item.isActive
                                              ? 'Pausar'
                                              : 'Reativar')),
                                      const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Excluir')),
                                    ])))
                        .toList())),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.color,
  });
  final String label, value;
  final String? caption;
  final Color? color;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: color, fontWeight: FontWeight.w700)),
        if (caption != null) ...[
          const SizedBox(height: 2),
          Text(caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ]);
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 38, color: Theme.of(context).dividerColor);
}
