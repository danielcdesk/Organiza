import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../application/organiza_store.dart';
import '../domain/financial_rules.dart';
import '../domain/models.dart';
import 'dialogs.dart' show parseMoney;
import 'bank_widgets.dart';
import 'dashboard_page.dart' show HeroPill, HeroSurface;
import 'organiza_theme.dart';
import 'shared_widgets.dart';
import '../services/local_image_service.dart';

class ShoppingPage extends StatefulWidget {
  const ShoppingPage({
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
  final ValueChanged<ShoppingItem> onEdit;
  final Future<void> Function(String id) onDelete;

  @override
  State<ShoppingPage> createState() => _ShoppingPageState();
}

class _ShoppingPageState extends State<ShoppingPage> {
  var _filter = 0;
  late String _viewMode;

  @override
  void initState() {
    super.initState();
    _viewMode = widget.store.shoppingViewPreference;
  }

  Future<void> _setPurchased(ShoppingItem item, bool value) async {
    if (!value || widget.store.accounts.isEmpty) {
      widget.store.setShoppingItemPurchased(item.id, value);
      return;
    }
    final result = await showDialog<_PurchaseChoice>(
      context: context,
      builder: (_) => _PurchaseDialog(
        item: item,
        accounts: widget.store.accounts,
      ),
    );
    if (!mounted || result == null) return;
    if (result.accountId == null) {
      widget.store.setShoppingItemPurchased(item.id, true);
      return;
    }
    widget.store.purchaseShoppingItem(
      id: item.id,
      accountId: result.accountId!,
      amountInCents: result.amountInCents,
    );
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
      content: Text(
          'Despesa de ${FinancialRules.formatBrl(result.amountInCents)} registrada em Compras.'),
    ));
  }

  Future<void> _changeImage(ShoppingItem item) async {
    final imagePath = await LocalImageService.pickAndStore();
    if (imagePath != null) {
      widget.store.setShoppingItemImage(item.id, imagePath);
    }
  }

  /// Layout clássico: números em caixas e um quadro único de itens.
  Widget _buildClassic(BuildContext context) {
    final items = widget.store.shoppingItems;
    final pending = items.where((item) => !item.isPurchased).toList()
      ..sort((a, b) {
        final priority = b.priority.index.compareTo(a.priority.index);
        return priority != 0 ? priority : b.createdAt.compareTo(a.createdAt);
      });
    final purchased = items.where((item) => item.isPurchased).toList();
    final visible = switch (_filter) {
      1 => pending,
      2 => purchased,
      _ => [...pending, ...purchased],
    };
    final plannedTotal = pending.fold<int>(
      0,
      (total, item) => total + item.estimatedTotalInCents,
    );

    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeading(
          eyebrow: 'Organização de compras',
          title: 'Lista de desejos',
          description:
              'Planeje o que comprar sem confundir intenção com despesa realizada.',
          actions: [
            FilledButton.icon(
              onPressed: widget.onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Adicionar item'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _ShoppingMetric(
                width: constraints.maxWidth,
                label: 'Itens na lista',
                value: '${pending.length}',
                icon: Icons.list_alt_outlined,
              ),
              _ShoppingMetric(
                width: constraints.maxWidth,
                label: 'Valor estimado',
                value: widget.hideValues
                    ? '••••••'
                    : FinancialRules.formatBrl(plannedTotal),
                icon: Icons.sell_outlined,
              ),
              _ShoppingMetric(
                width: constraints.maxWidth,
                label: 'Comprados',
                value: '${purchased.length}',
                icon: Icons.check_circle_outline_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          title: 'Seus itens',
          subtitle: 'Ao marcar como comprado, você pode registrar a despesa.',
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                      value: 'list',
                      icon: Icon(Icons.view_list_rounded),
                      label: Text('Lista')),
                  ButtonSegment(
                      value: 'cards',
                      icon: Icon(Icons.grid_view_rounded),
                      label: Text('Cards')),
                ],
                selected: {_viewMode},
                onSelectionChanged: (value) {
                  final next = value.first;
                  setState(() => _viewMode = next);
                  widget.store.saveShoppingViewPreference(next);
                },
              ),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 0, label: Text('Todos')),
                  ButtonSegment(value: 1, label: Text('Na lista')),
                  ButtonSegment(value: 2, label: Text('Comprados')),
                ],
                selected: {_filter},
                onSelectionChanged: (value) =>
                    setState(() => _filter = value.first),
              ),
            ],
          ),
          child: visible.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: _filter == 0
                      ? 'Sua lista está vazia'
                      : 'Nenhum item nesta seleção',
                  description: _filter == 0
                      ? 'Adicione um desejo ou uma compra planejada para começar.'
                      : 'Alterne o filtro para ver os outros itens.',
                  actionLabel: _filter == 0 ? 'Adicionar item' : null,
                  onAction: _filter == 0 ? widget.onAdd : null,
                )
              : _viewMode == 'cards'
                  ? _ShoppingGrid(
                      items: visible,
                      hideValues: widget.hideValues,
                      onChanged: _setPurchased,
                      onEdit: widget.onEdit,
                      onDelete: (item) => widget.onDelete(item.id),
                      onChangeImage: (item) async {
                        final imagePath =
                            await LocalImageService.pickAndStore();
                        if (imagePath != null) {
                          widget.store.setShoppingItemImage(item.id, imagePath);
                        }
                      },
                    )
                  : Column(
                      children: [
                        for (final item in visible)
                          _ShoppingRow(
                            item: item,
                            hideValues: widget.hideValues,
                            onChanged: (value) => _setPurchased(item, value),
                            onEdit: () => widget.onEdit(item),
                            onDelete: () => widget.onDelete(item.id),
                            onChangeImage: () async {
                              final imagePath =
                                  await LocalImageService.pickAndStore();
                              if (imagePath != null) {
                                widget.store
                                    .setShoppingItemImage(item.id, imagePath);
                              }
                            },
                          ),
                      ],
                    ),
        ),
        const SizedBox(height: 14),
        Panel(
          title: 'Do planejamento ao fluxo',
          child: Text(
            'O valor estimado é apenas uma referência. Depois da compra, registre a despesa em Finanças usando a conta, categoria e valor efetivamente pagos.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.store.classicLayout) return _buildClassic(context);
    final tokens = OrganizaDesignTokens.of(context);
    final items = widget.store.shoppingItems;
    final pending = items.where((item) => !item.isPurchased).toList()
      ..sort((a, b) {
        final priority = b.priority.index.compareTo(a.priority.index);
        return priority != 0 ? priority : b.createdAt.compareTo(a.createdAt);
      });
    final purchased = items.where((item) => item.isPurchased).toList();
    final plannedTotal = pending.fold<int>(
      0,
      (total, item) => total + item.estimatedTotalInCents,
    );
    final highCount =
        pending.where((item) => item.priority == ShoppingPriority.high).length;
    // Grupos na ordem de exibição: prioridades da lista e, no fim, comprados.
    final groups = <(String, List<ShoppingItem>)>[
      if (_filter != 2)
        for (final priority in ShoppingPriority.values.reversed)
          (
            _priorityName(priority),
            pending.where((item) => item.priority == priority).toList(),
          ),
      if (_filter != 1) ('Comprados', purchased),
    ].where((group) => group.$2.isNotEmpty).toList();

    Widget groupBody(List<ShoppingItem> group) => _viewMode == 'cards'
        ? _ShoppingGrid(
            items: group,
            hideValues: widget.hideValues,
            onChanged: _setPurchased,
            onEdit: widget.onEdit,
            onDelete: (item) => widget.onDelete(item.id),
            onChangeImage: _changeImage,
          )
        : _GroupBlock(
            children: [
              for (final item in group)
                _ShoppingRow(
                  item: item,
                  hideValues: widget.hideValues,
                  onChanged: (value) => _setPurchased(item, value),
                  onEdit: () => widget.onEdit(item),
                  onDelete: () => widget.onDelete(item.id),
                  onChangeImage: () => _changeImage(item),
                ),
            ],
          );

    return ListView(
      padding: pagePadding(context),
      children: [
        const PageHeading(
          eyebrow: 'Organização de compras',
          title: 'Lista de desejos',
          description:
              'Planeje o que comprar sem confundir intenção com despesa realizada.',
        ),
        const SizedBox(height: 24),
        HeroSurface(
          key: const Key('wishlist-hero'),
          style: widget.store.heroStylePreference,
          child: _WishlistHero(
            plannedTotal: plannedTotal,
            pendingCount: pending.length,
            purchasedCount: purchased.length,
            highCount: highCount,
            hideValues: widget.hideValues,
            onAdd: widget.onAdd,
          ),
        ),
        SizedBox(height: tokens.spaceLg),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Todos')),
                ButtonSegment(value: 1, label: Text('Na lista')),
                ButtonSegment(value: 2, label: Text('Comprados')),
              ],
              selected: {_filter},
              onSelectionChanged: (value) =>
                  setState(() => _filter = value.first),
            ),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: 'list',
                    icon: Icon(Icons.view_list_rounded),
                    label: Text('Lista')),
                ButtonSegment(
                    value: 'cards',
                    icon: Icon(Icons.grid_view_rounded),
                    label: Text('Cards')),
              ],
              selected: {_viewMode},
              onSelectionChanged: (value) {
                final next = value.first;
                setState(() => _viewMode = next);
                widget.store.saveShoppingViewPreference(next);
              },
            ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        if (groups.isEmpty)
          Panel(
            title: 'Seus itens',
            child: EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: _filter == 0
                  ? 'Sua lista está vazia'
                  : 'Nenhum item nesta seleção',
              description: _filter == 0
                  ? 'Adicione um desejo ou uma compra planejada para começar.'
                  : 'Alterne o filtro para ver os outros itens.',
              actionLabel: _filter == 0 ? 'Adicionar item' : null,
              onAction: _filter == 0 ? widget.onAdd : null,
            ),
          )
        else
          for (final (index, group) in groups.indexed) ...[
            if (index > 0) SizedBox(height: tokens.spaceLg),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${group.$1} (${group.$2.length})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            groupBody(group.$2),
          ],
      ],
    );
  }
}

// --- Layout clássico da Lista de desejos ---

class _ShoppingMetric extends StatelessWidget {
  const _ShoppingMetric({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final itemWidth = width > 900
        ? (width - 28) / 3
        : width > 620
            ? (width - 14) / 2
            : width;
    return SizedBox(
      width: itemWidth,
      height: 112,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon,
                  size: 19, color: Theme.of(context).colorScheme.primary),
              const Spacer(),
              Text(label,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 12)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card principal: quanto falta comprar e o atalho para adicionar.
class _WishlistHero extends StatelessWidget {
  const _WishlistHero({
    required this.plannedTotal,
    required this.pendingCount,
    required this.purchasedCount,
    required this.highCount,
    required this.hideValues,
    required this.onAdd,
  });

  final int plannedTotal;
  final int pendingCount;
  final int purchasedCount;
  final int highCount;
  final bool hideValues;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Falta comprar',
          style: theme.textTheme.labelLarge
              ?.copyWith(color: muted, letterSpacing: .3),
        ),
        SizedBox(height: tokens.spaceSm),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            hideValues ? '••••••' : FinancialRules.formatBrl(plannedTotal),
            key: const Key('wishlist-total'),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1.4,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        SizedBox(height: tokens.spaceXs),
        Text(
          'em $pendingCount ${pendingCount == 1 ? 'item' : 'itens'} na lista',
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        SizedBox(height: tokens.spaceMd),
        Wrap(
          spacing: tokens.spaceSm,
          runSpacing: tokens.spaceSm,
          children: [
            HeroPill(
              label: 'Comprados',
              value: '$purchasedCount',
              color: tokens.positive,
            ),
            if (highCount > 0)
              HeroPill(
                label: 'Prioridade alta',
                value: '$highCount',
                color: tokens.warning,
              ),
          ],
        ),
        SizedBox(height: tokens.spaceLg),
        BankActionButton(
          icon: Icons.add_rounded,
          label: 'Adicionar item',
          primary: true,
          onPressed: onAdd,
        ),
        SizedBox(height: tokens.spaceMd),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, size: 16, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'O valor é só uma estimativa. Ao marcar como comprado, você pode registrar a despesa real em Finanças.',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Bloco com borda para os itens de um grupo na visão em lista.
class _GroupBlock extends StatelessWidget {
  const _GroupBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = OrganizaDesignTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _ShoppingGrid extends StatelessWidget {
  const _ShoppingGrid({
    required this.items,
    required this.hideValues,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
    required this.onChangeImage,
  });

  final List<ShoppingItem> items;
  final bool hideValues;
  final void Function(ShoppingItem item, bool value) onChanged;
  final ValueChanged<ShoppingItem> onEdit;
  final void Function(ShoppingItem item) onDelete;
  final Future<void> Function(ShoppingItem item) onChangeImage;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 920
              ? 3
              : constraints.maxWidth > 580
                  ? 2
                  : 1;
          final gap = 12.0;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final item in items)
                SizedBox(
                  width: width,
                  child: _WishlistCard(
                    item: item,
                    hideValues: hideValues,
                    onChanged: (value) => onChanged(item, value),
                    onEdit: () => onEdit(item),
                    onDelete: () => onDelete(item),
                    onChangeImage: () => onChangeImage(item),
                  ),
                ),
            ],
          );
        },
      );
}

class _WishlistCard extends StatefulWidget {
  const _WishlistCard({
    required this.item,
    required this.hideValues,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
    required this.onChangeImage,
  });

  final ShoppingItem item;
  final bool hideValues;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Future<void> Function() onChangeImage;

  @override
  State<_WishlistCard> createState() => _WishlistCardState();
}

class _WishlistCardState extends State<_WishlistCard> {
  var _hovered = false;
  var _revealed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final hasImage = LocalImageService.exists(item.imagePath);
    final reveal = _hovered || _revealed;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => setState(() => _revealed = !_revealed),
              child: SizedBox(
                height: 184,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasImage)
                      Image.file(File(item.imagePath!), fit: BoxFit.cover)
                    else
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: .3),
                              Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Icon(Icons.photo_outlined,
                            size: 42,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                    AnimatedOpacity(
                      opacity: reveal ? 1 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: .12),
                              Colors.black.withValues(alpha: .86),
                            ],
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              item.description.trim().isEmpty
                                  ? 'Sem descrição. Toque para voltar ao item.'
                                  : item.description,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Material(
                        color: Colors.black.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(10),
                        child: IconButton(
                          onPressed: widget.onChangeImage,
                          tooltip: 'Trocar foto',
                          color: Colors.white,
                          icon:
                              const Icon(Icons.photo_camera_outlined, size: 18),
                        ),
                      ),
                    ),
                    if (item.isPurchased)
                      Positioned(
                        top: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D9B67),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Comprado',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration:
                          item.isPurchased ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity} un. · ${_priorityName(item.priority)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (item.estimatedUnitPriceInCents != null)
                        Text(
                          widget.hideValues
                              ? '••••••'
                              : FinancialRules.formatBrl(
                                  item.estimatedTotalInCents),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Checkbox(
                        value: item.isPurchased,
                        onChanged: (value) {
                          if (value != null) widget.onChanged(value);
                        },
                        visualDensity: VisualDensity.compact,
                      ),
                      const Text('Já comprei', style: TextStyle(fontSize: 12)),
                      const Spacer(),
                      IconButton(
                        onPressed: widget.onEdit,
                        tooltip: 'Editar item',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: widget.onDelete,
                        tooltip: 'Excluir item',
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 18),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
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

class _ShoppingRow extends StatelessWidget {
  const _ShoppingRow({
    required this.item,
    required this.hideValues,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
    required this.onChangeImage,
  });

  final ShoppingItem item;
  final bool hideValues;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Future<void> Function() onChangeImage;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Row(
            children: [
              if (LocalImageService.exists(item.imagePath))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.file(
                      File(item.imagePath!),
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                    ),
                  ),
                )
              else
                Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest
                        .withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(Icons.photo_outlined,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              Checkbox(
                value: item.isPurchased,
                onChanged: (value) {
                  if (value != null) onChanged(value);
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: item.isPurchased
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.quantity} un. · ${_priorityName(item.priority)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.estimatedUnitPriceInCents != null)
                Text(
                  hideValues
                      ? '••••••'
                      : FinancialRules.formatBrl(item.estimatedTotalInCents),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              PopupMenuButton<String>(
                tooltip: 'Ações de ${item.name}',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'photo') onChangeImage();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(value: 'photo', child: Text('Trocar foto')),
                  PopupMenuItem(value: 'delete', child: Text('Excluir')),
                ],
              ),
            ],
          ),
          const Divider(height: 12),
        ],
      );
}

String _priorityName(ShoppingPriority priority) => switch (priority) {
      ShoppingPriority.low => 'Pode esperar',
      ShoppingPriority.normal => 'Normal',
      ShoppingPriority.high => 'Prioridade alta',
    };

class ShoppingInput {
  const ShoppingInput({
    required this.name,
    required this.quantity,
    required this.estimatedUnitPriceInCents,
    required this.priority,
    this.imagePath,
    this.description = '',
  });

  final String name;
  final int quantity;
  final int? estimatedUnitPriceInCents;
  final ShoppingPriority priority;
  final String? imagePath;
  final String description;
}

class ShoppingDialog extends StatefulWidget {
  const ShoppingDialog({super.key, this.item});

  final ShoppingItem? item;

  @override
  State<ShoppingDialog> createState() => _ShoppingDialogState();
}

class _ShoppingDialogState extends State<ShoppingDialog> {
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _quantity =
      TextEditingController(text: '${widget.item?.quantity ?? 1}');
  late final _price = TextEditingController(
      text: widget.item?.estimatedUnitPriceInCents == null
          ? ''
          : (widget.item!.estimatedUnitPriceInCents! / 100)
              .toStringAsFixed(2)
              .replaceAll('.', ','));
  late final _description =
      TextEditingController(text: widget.item?.description ?? '');
  late var _priority = widget.item?.priority ?? ShoppingPriority.normal;
  String? _error;
  late String? _imagePath = widget.item?.imagePath;

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.item == null ? 'Adicionar à lista' : 'Editar item'),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Item',
                  hintText: 'Ex.: fones de ouvido',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quantity,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration:
                          const InputDecoration(labelText: 'Quantidade'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _price,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                          labelText: 'Preço por unidade (R\$)',
                          helperText: 'Opcional'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ShoppingPriority>(
                initialValue: _priority,
                decoration: const InputDecoration(labelText: 'Prioridade'),
                items: ShoppingPriority.values
                    .map((value) => DropdownMenuItem(
                          value: value,
                          child: Text(_priorityName(value)),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _priority = value!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _description,
                maxLines: 3,
                maxLength: 240,
                decoration: const InputDecoration(
                  labelText: 'Descrição',
                  hintText: 'Detalhes, tamanho, cor ou motivo do desejo',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 4),
              UploadDropzone(
                onPick: _pickImage,
                imagePath: _imagePath,
                title: 'Adicionar foto (opcional)',
                icon: Icons.add_photo_alternate_outlined,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: _submit,
              child: Text(widget.item == null ? 'Adicionar' : 'Salvar')),
        ],
      );

  void _submit() {
    final quantity = int.tryParse(_quantity.text);
    final price = _price.text.trim().isEmpty ? null : parseMoney(_price.text);
    if (_name.text.trim().isEmpty ||
        quantity == null ||
        quantity < 1 ||
        quantity > 9999 ||
        (_price.text.trim().isNotEmpty && (price == null || price < 0))) {
      setState(() => _error = 'Revise item, quantidade e valor estimado.');
      return;
    }
    Navigator.pop(
      context,
      ShoppingInput(
        name: _name.text.trim(),
        quantity: quantity,
        estimatedUnitPriceInCents: price,
        priority: _priority,
        imagePath: _imagePath,
        description: _description.text.trim(),
      ),
    );
  }

  Future<void> _pickImage() async {
    final imagePath = await LocalImageService.pickAndStore();
    if (imagePath != null && mounted) setState(() => _imagePath = imagePath);
  }
}

class _PurchaseChoice {
  const _PurchaseChoice({this.accountId, this.amountInCents = 0});

  /// Nulo quando a pessoa só quer marcar como comprado.
  final String? accountId;
  final int amountInCents;
}

class _PurchaseDialog extends StatefulWidget {
  const _PurchaseDialog({required this.item, required this.accounts});

  final ShoppingItem item;
  final List<Account> accounts;

  @override
  State<_PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends State<_PurchaseDialog> {
  late final TextEditingController _amount;
  late String _accountId = widget.accounts.first.id;
  String? _error;

  @override
  void initState() {
    super.initState();
    final estimate = widget.item.estimatedTotalInCents;
    _amount = TextEditingController(
      text: estimate <= 0
          ? ''
          : FinancialRules.formatBrl(estimate).replaceAll('R\$', '').trim(),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _register() {
    final cents = parseMoney(_amount.text);
    if (cents == null || cents <= 0) {
      setState(() => _error = 'Informe quanto você pagou.');
      return;
    }
    Navigator.pop(
      context,
      _PurchaseChoice(accountId: _accountId, amountInCents: cents),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Registrar a compra?'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Lance "${widget.item.name}" como despesa paga em Compras.',
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('purchase-amount'),
                controller: _amount,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Valor pago',
                  prefixText: 'R\$ ',
                  errorText: _error,
                ),
                onSubmitted: (_) => _register(),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('purchase-account'),
                initialValue: _accountId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Conta'),
                items: [
                  for (final account in widget.accounts)
                    DropdownMenuItem(
                      value: account.id,
                      child:
                          Text(account.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _accountId = value);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('purchase-only-mark'),
            onPressed: () => Navigator.pop(context, const _PurchaseChoice()),
            child: const Text('Só marcar'),
          ),
          FilledButton(
            key: const Key('purchase-register'),
            onPressed: _register,
            child: const Text('Registrar despesa'),
          ),
        ],
      );
}
