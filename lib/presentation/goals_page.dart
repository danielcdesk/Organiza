import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/financial_rules.dart';
import '../domain/goal_rules.dart';
import '../domain/models.dart';
import 'bank_widgets.dart';
import 'dashboard_page.dart' show HeroPill, HeroSurface;
import 'organiza_theme.dart';
import 'shared_widgets.dart';

class GoalsPage extends StatelessWidget {
  const GoalsPage({
    super.key,
    required this.store,
    required this.hideValues,
    required this.onAdd,
    required this.onContribute,
    required this.onDelete,
  });

  final OrganizaStore store;
  final bool hideValues;
  final VoidCallback onAdd;
  final ValueChanged<FinancialGoal> onContribute;
  final ValueChanged<String> onDelete;

  /// Layout clássico: resumo em faixa e metas em grade.
  Widget _buildClassic(BuildContext context) {
    final goals = store.financialGoals;
    final saved = goals.fold(0, (sum, item) => sum + item.savedInCents);
    final target = goals.fold(0, (sum, item) => sum + item.targetInCents);
    final completed =
        goals.where((item) => item.savedInCents >= item.targetInCents).length;
    String money(int cents) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(cents);

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Planos que cabem na vida real',
          title: 'Metas',
          description:
              'Transforme objetivos em valores claros, acompanhe o avanço e registre cada aporte.',
          actions: [
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Nova meta'),
            ),
          ],
        ),
        const SizedBox(height: 26),
        _GoalOverview(
          saved: money(saved),
          target: money(target),
          completed: completed,
          total: goals.length,
          progress: target == 0 ? 0 : (saved / target).clamp(0, 1),
        ),
        const SizedBox(height: 14),
        if (goals.isEmpty)
          Panel(
            title: 'Seus objetivos',
            subtitle: 'Comece por uma reserva, viagem ou compra importante',
            child: EmptyState(
              icon: Icons.flag_outlined,
              title: 'Nenhuma meta criada',
              description:
                  'Defina um valor, um prazo opcional e acompanhe seu progresso sem planilhas paralelas.',
              actionLabel: 'Criar primeira meta',
              onAction: onAdd,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth >= 1040
                  ? (constraints.maxWidth - 28) / 3
                  : constraints.maxWidth >= 680
                      ? (constraints.maxWidth - 14) / 2
                      : constraints.maxWidth;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: goals
                    .map((goal) => SizedBox(
                          width: width,
                          child: _ClassicGoalCard(
                            goal: goal,
                            hideValues: hideValues,
                            onContribute: () => onContribute(goal),
                            onDelete: () => onDelete(goal.id),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (store.classicLayout) return _buildClassic(context);
    final tokens = OrganizaDesignTokens.of(context);
    final goals = store.financialGoals;
    final saved = goals.fold(0, (sum, item) => sum + item.savedInCents);
    final target = goals.fold(0, (sum, item) => sum + item.targetInCents);
    final active =
        goals.where((item) => item.savedInCents < item.targetInCents).toList();
    final done =
        goals.where((item) => item.savedInCents >= item.targetInCents).toList();
    final today = clock.now();
    final monthly = active.fold(
      0,
      (sum, goal) =>
          sum +
          (GoalRules.monthlyContribution(
                targetInCents: goal.targetInCents,
                savedInCents: goal.savedInCents,
                deadline: goal.deadline,
                today: today,
              ) ??
              0),
    );

    Widget grid(List<FinancialGoal> items) => LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth >= 820
                ? (constraints.maxWidth - 14) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final goal in items)
                  SizedBox(
                    width: width,
                    child: _GoalCard(
                      goal: goal,
                      hideValues: hideValues,
                      onContribute: () => onContribute(goal),
                      onDelete: () => onDelete(goal.id),
                    ),
                  ),
              ],
            );
          },
        );

    return ListView(
      padding: pagePadding(context),
      children: [
        const PageHeading(
          eyebrow: 'Planos que cabem na vida real',
          title: 'Metas',
          description:
              'Transforme objetivos em valores claros, acompanhe o avanço e registre cada aporte.',
        ),
        const SizedBox(height: 24),
        HeroSurface(
          key: const Key('goals-hero'),
          style: store.heroStylePreference,
          availableCents: saved,
          child: _GoalsHero(
            saved: saved,
            target: target,
            completed: done.length,
            total: goals.length,
            monthly: monthly,
            hideValues: hideValues,
            onAdd: onAdd,
          ),
        ),
        SizedBox(height: tokens.spaceXl),
        if (goals.isEmpty)
          Panel(
            title: 'Seus objetivos',
            subtitle: 'Comece por uma reserva, viagem ou compra importante',
            child: EmptyState(
              icon: Icons.flag_outlined,
              title: 'Nenhuma meta criada',
              description:
                  'Defina um valor, um prazo opcional e acompanhe seu progresso sem planilhas paralelas.',
              actionLabel: 'Criar primeira meta',
              onAction: onAdd,
            ),
          )
        else ...[
          if (active.isNotEmpty) ...[
            _SectionTitle(title: 'Em andamento', count: active.length),
            grid(active),
          ],
          if (done.isNotEmpty) ...[
            if (active.isNotEmpty) SizedBox(height: tokens.spaceXl),
            _SectionTitle(title: 'Concluídas', count: done.length),
            grid(done),
          ],
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          '$title ($count)',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      );
}

/// Anel de progresso com a porcentagem (ou um ✓) no meio.
class _GoalRing extends StatelessWidget {
  const _GoalRing({required this.progress, required this.size});

  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final done = progress >= 1;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: value,
              strokeWidth: size / 10,
              strokeCap: StrokeCap.round,
              color: done ? tokens.positive : scheme.primary,
              backgroundColor: scheme.onSurface.withValues(alpha: .1),
            ),
            Center(
              child: done
                  ? Icon(Icons.check_rounded,
                      size: size * .4, color: tokens.positive)
                  : Text(
                      '${(value * 100).round()}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: size * .2,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalsHero extends StatelessWidget {
  const _GoalsHero({
    required this.saved,
    required this.target,
    required this.completed,
    required this.total,
    required this.monthly,
    required this.hideValues,
    required this.onAdd,
  });

  final int saved;
  final int target;
  final int completed;
  final int total;
  final int monthly;
  final bool hideValues;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    String money(int cents) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(cents);
    final narrow = MediaQuery.sizeOf(context).width < 480;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reservado nas metas',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      letterSpacing: .3,
                    ),
                  ),
                  SizedBox(height: tokens.spaceSm),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      money(saved),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -1.4,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.spaceXs),
                  Text(
                    'de ${money(target)} em objetivos',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: tokens.spaceMd),
            _GoalRing(
              progress: target == 0 ? 0 : (saved / target).clamp(0, 1),
              size: narrow ? 64 : 88,
            ),
          ],
        ),
        SizedBox(height: tokens.spaceMd),
        Wrap(
          spacing: tokens.spaceSm,
          runSpacing: tokens.spaceSm,
          children: [
            HeroPill(
              label: 'Concluídas',
              value: '$completed de $total',
              color: tokens.positive,
            ),
            if (monthly > 0)
              HeroPill(
                label: 'Guardar por mês',
                value: money(monthly),
                color: theme.colorScheme.primary,
              ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        BankActionButton(
          icon: Icons.add_rounded,
          label: 'Nova meta',
          primary: true,
          onPressed: onAdd,
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.hideValues,
    required this.onContribute,
    required this.onDelete,
  });

  final FinancialGoal goal;
  final bool hideValues;
  final VoidCallback onContribute;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ratio =
        (goal.savedInCents / goal.targetInCents).clamp(0, 1).toDouble();
    final remaining = goal.targetInCents - goal.savedInCents;
    final done = remaining <= 0;
    final deadline = goal.deadline;
    final days = deadline?.difference(clock.now()).inDays;
    String money(int cents) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(cents);
    final monthly = GoalRules.monthlyContribution(
      targetInCents: goal.targetInCents,
      savedInCents: goal.savedInCents,
      deadline: deadline,
      today: clock.now(),
    );
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5);
    final String? plan = done
        ? null
        : monthly != null
            ? 'Guarde ${money(monthly)} por mês para chegar lá até ${deadline!.month.toString().padLeft(2, '0')}/${deadline.year}'
            : deadline == null
                ? 'Defina um prazo para ver quanto guardar por mês'
                : 'Prazo vencido: faltam ${money(remaining)}';
    final narrow = MediaQuery.sizeOf(context).width < 480;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _GoalRing(progress: ratio, size: narrow ? 56 : 68),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(goalIcon(goal.iconKey),
                        size: 18,
                        color: done
                            ? OrganizaDesignTokens.of(context).positive
                            : scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(goal.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (done) const StatusPill(label: 'Concluída'),
                    PopupMenuButton<String>(
                      tooltip: 'Ações da meta',
                      onSelected: (value) {
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'delete', child: Text('Excluir meta')),
                      ],
                    ),
                  ]),
                  Text(
                    '${goal.category} · ${money(goal.savedInCents)} de ${money(goal.targetInCents)}',
                    style: muted,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    deadline == null
                        ? 'Sem prazo'
                        : days! < 0
                            ? 'Prazo encerrado'
                            : '$days dias restantes',
                    style: muted,
                  ),
                  if (plan != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('goal-plan'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color:
                            (monthly != null ? scheme.primary : scheme.outline)
                                .withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        Icon(
                          monthly != null
                              ? Icons.calendar_month_outlined
                              : Icons.info_outline_rounded,
                          size: 17,
                          color: monthly != null
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(plan,
                              style: Theme.of(context).textTheme.bodySmall),
                        ),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        onPressed: done ? null : onContribute,
                        icon: Icon(
                            done ? Icons.check_rounded : Icons.add_rounded,
                            size: 17),
                        label: Text(
                            done ? 'Objetivo alcançado' : 'Registrar aporte'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Layout clássico de Metas ---

class _GoalOverview extends StatelessWidget {
  const _GoalOverview({
    required this.saved,
    required this.target,
    required this.completed,
    required this.total,
    required this.progress,
  });

  final String saved;
  final String target;
  final int completed;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => SizedBox(
                  width: 70,
                  height: 70,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Theme.of(context).dividerColor,
                      ),
                      Text('${(value * 100).round()}%',
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Patrimônio reservado',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                    const SizedBox(height: 5),
                    Text(saved,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                                fontWeight: FontWeight.w600,
                                letterSpacing: -.6)),
                    const SizedBox(height: 5),
                    Text('de $target em objetivos',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$completed de $total',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('concluídas',
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _ClassicGoalCard extends StatelessWidget {
  const _ClassicGoalCard({
    required this.goal,
    required this.hideValues,
    required this.onContribute,
    required this.onDelete,
  });

  final FinancialGoal goal;
  final bool hideValues;
  final VoidCallback onContribute;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ratio =
        (goal.savedInCents / goal.targetInCents).clamp(0, 1).toDouble();
    final remaining = goal.targetInCents - goal.savedInCents;
    final done = remaining <= 0;
    final deadline = goal.deadline;
    final days = deadline?.difference(clock.now()).inDays;
    String money(int cents) =>
        hideValues ? '••••••' : FinancialRules.formatBrl(cents);
    final monthly = GoalRules.monthlyContribution(
      targetInCents: goal.targetInCents,
      savedInCents: goal.savedInCents,
      deadline: deadline,
      today: clock.now(),
    );
    final scheme = Theme.of(context).colorScheme;
    final String? plan = done
        ? null
        : monthly != null
            ? 'Guarde ${money(monthly)} por mês para chegar lá até ${deadline!.month.toString().padLeft(2, '0')}/${deadline.year}'
            : deadline == null
                ? 'Defina um prazo para ver quanto guardar por mês'
                : 'Prazo vencido: faltam ${money(remaining)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              IconTile(
                  icon: goalIcon(goal.iconKey),
                  color: done
                      ? const Color(0xFF258A5A)
                      : Theme.of(context).colorScheme.primary),
              const Spacer(),
              if (done) const StatusPill(label: 'Concluída'),
              PopupMenuButton<String>(
                tooltip: 'Ações da meta',
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'delete', child: Text('Excluir meta')),
                ],
              ),
            ]),
            const SizedBox(height: 18),
            Text(goal.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
                '${goal.category} · ${money(goal.savedInCents)} de ${money(goal.targetInCents)}',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 18),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ratio),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 9,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Text('${(ratio * 100).round()}% alcançado',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(
                deadline == null
                    ? 'Sem prazo'
                    : days! < 0
                        ? 'Prazo encerrado'
                        : '$days dias restantes',
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ]),
            if (plan != null) ...[
              const SizedBox(height: 14),
              Container(
                key: const Key('goal-plan'),
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: (monthly != null ? scheme.primary : scheme.outline)
                      .withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  Icon(
                    monthly != null
                        ? Icons.calendar_month_outlined
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: monthly != null
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(plan,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: done ? null : onContribute,
                icon: Icon(done ? Icons.check_rounded : Icons.add_rounded,
                    size: 17),
                label: Text(done ? 'Objetivo alcançado' : 'Registrar aporte'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData goalIcon(String key) => switch (key) {
      'home' => Icons.home_work_outlined,
      'travel' => Icons.flight_takeoff_rounded,
      'education' => Icons.school_outlined,
      'car' => Icons.directions_car_outlined,
      _ => Icons.savings_outlined,
    };
