import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/alert_rules.dart';
import '../domain/financial_rules.dart';
import 'motion.dart';

/// Botão redondo de ação no estilo de app de banco (Pix, Pagar, Transferir):
/// círculo com ícone e o nome embaixo. No hover o círculo se enche com a cor
/// de destaque e sobe levemente.
class BankActionButton extends StatefulWidget {
  const BankActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.size = 54,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final double size;

  @override
  State<BankActionButton> createState() => _BankActionButtonState();
}

class _BankActionButtonState extends State<BankActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    final active = _hovered || widget.primary;
    final background = widget.primary
        ? scheme.inverseSurface
        : _hovered
            ? scheme.primary
            : scheme.onSurface.withValues(alpha: .08);
    final foreground = widget.primary
        ? scheme.onInverseSurface
        : _hovered
            ? scheme.onPrimary
            : scheme.onSurface;
    return Semantics(
      button: true,
      label: widget.label,
      child: ExcludeSemantics(
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: InkWell(
            onTap: widget.onPressed,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: SizedBox(
                width: widget.size + 28,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: reduced ? Duration.zero : OrganizaMotion.fast,
                      curve: OrganizaMotion.curve,
                      width: widget.size,
                      height: widget.size,
                      transform: Matrix4.translationValues(
                          0, _hovered && !reduced ? -3 : 0, 0),
                      decoration: BoxDecoration(
                        color: background,
                        shape: BoxShape.circle,
                        boxShadow: active && !reduced
                            ? [
                                BoxShadow(
                                  color: (widget.primary
                                          ? scheme.inverseSurface
                                          : scheme.primary)
                                      .withValues(alpha: .25),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(widget.icon, color: foreground, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo de ícone que se expande numa pílula com o nome ao passar o
/// mouse ou receber foco.
class ExpandingIconButton extends StatefulWidget {
  const ExpandingIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  State<ExpandingIconButton> createState() => _ExpandingIconButtonState();
}

class _ExpandingIconButtonState extends State<ExpandingIconButton> {
  bool _expanded = false;

  void _set(bool value) {
    if (_expanded != value) setState(() => _expanded = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    final duration = reduced ? Duration.zero : OrganizaMotion.medium;
    return Semantics(
      button: true,
      label: widget.label,
      child: ExcludeSemantics(
        child: Tooltip(
          message: _expanded ? '' : widget.label,
          child: MouseRegion(
            onEnter: (_) => _set(true),
            onExit: (_) => _set(false),
            child: Focus(
              onFocusChange: _set,
              child: Material(
                color: _expanded
                    ? scheme.onSurface.withValues(alpha: .12)
                    : scheme.onSurface.withValues(alpha: .06),
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onPressed,
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    child: AnimatedSize(
                      duration: duration,
                      curve: OrganizaMotion.curve,
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: _expanded ? 14 : 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_expanded) ...[
                              Text(
                                widget.label,
                                style: theme.textTheme.labelLarge,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Icon(widget.icon, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloco de indicador: ícone e nome, valor contando, selo de tendência contra
/// o mês anterior e minigráfico dos últimos meses que se desenha ao abrir.
class KpiTile extends StatelessWidget {
  const KpiTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.format,
    required this.color,
    required this.caption,
    this.history = const [],
    this.invertTrend = false,
    this.hideValues = false,
  });

  final IconData icon;
  final String label;
  final int value;
  final String Function(int value) format;
  final Color color;
  final String caption;

  /// Valores mensais, do mais antigo ao atual (o último é o mês corrente).
  final List<int> history;

  /// Quando subir é ruim (despesas), o selo fica vermelho ao subir.
  final bool invertTrend;
  final bool hideValues;

  double? get _change {
    if (history.length < 2) return null;
    final previous = history[history.length - 2];
    if (previous == 0) return null;
    return (history.last - previous) / previous.abs();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final change = _change;
    final valueStyle = theme.textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      label: '$label: ${hideValues ? 'valor oculto' : format(value)}. $caption',
      child: ExcludeSemantics(
        child: HoverGlow(
          borderRadius: 18,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? scheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 14, color: color),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: hideValues
                      ? Text('••••••', style: valueStyle)
                      : CountUpText(
                          value: value,
                          fromZero: true,
                          format: format,
                          style: valueStyle,
                        ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                if (history.length >= 2) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 28,
                          child: Sparkline(values: history, color: color),
                        ),
                      ),
                      if (change != null && !hideValues) ...[
                        const SizedBox(width: 8),
                        _TrendBadge(change: change, invert: invertTrend),
                      ],
                    ],
                  ),
                ] else if (change != null && !hideValues) ...[
                  const SizedBox(height: 8),
                  _TrendBadge(change: change, invert: invertTrend),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrendBadge extends StatelessWidget {
  const _TrendBadge({required this.change, required this.invert});

  final double change;
  final bool invert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (change * 100).round();
    final up = percent > 0;
    final flat = percent == 0;
    final good = flat ? null : (up != invert);
    final color = good == null
        ? scheme.onSurfaceVariant
        : good
            ? scheme.secondary
            : scheme.error;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: .12),
        shape: const StadiumBorder(),
      ),
      child: Text(
        '${flat ? '' : up ? '▲ ' : '▼ '}${percent.abs()}%',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

/// Minigráfico de linha com área suave que se desenha da esquerda para a
/// direita.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color});

  final List<int> values;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (OrganizaMotion.reduced(context)) {
      return CustomPaint(painter: _SparkPainter(values, color, 1));
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) =>
          CustomPaint(painter: _SparkPainter(values, color, progress)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color, this.progress);

  final List<int> values;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0) return;
    final maxValue = values.map((v) => v.abs()).reduce(math.max);
    final minValue = values.map((v) => v.abs()).reduce(math.min);
    final span = math.max(1, maxValue - minValue);
    final points = <Offset>[
      for (var i = 0; i < values.length; i++)
        Offset(
          size.width * i / (values.length - 1),
          size.height -
              2 -
              (size.height - 4) * ((values[i].abs() - minValue) / span),
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final point = points[i];
      final midX = (prev.dx + point.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, point.dy, point.dx, point.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .22), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    if (progress >= 1) {
      canvas.drawCircle(points.last, 2.8, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.progress != progress || old.color != color || old.values != values;
}

/// Rosca com estatística no centro (ex.: total da carteira, % concluído).
/// Os segmentos crescem em sequência ao abrir.
class DonutWithCenter extends StatelessWidget {
  const DonutWithCenter({
    super.key,
    required this.segments,
    required this.center,
    this.size = 148,
    this.thickness = 16,
  });

  /// Pares (valor, cor). Valores negativos são ignorados.
  final List<(double, Color)> segments;
  final Widget center;
  final double size;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget paint(double progress) => CustomPaint(
          painter: _DonutPainter(segments, track, thickness, progress),
          child: Center(child: center),
        );
    return SizedBox.square(
      dimension: size,
      child: OrganizaMotion.reduced(context)
          ? paint(1)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => paint(progress),
            ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.segments, this.track, this.thickness, this.progress);

  final List<(double, Color)> segments;
  final Color track;
  final double thickness;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - thickness) / 2,
    );
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final total = segments.fold<double>(0, (sum, s) => sum + math.max(0, s.$1));
    if (total <= 0) return;
    const gap = .035;
    var start = -math.pi / 2;
    final sweepTotal = math.pi * 2 * progress;
    var drawn = 0.0;
    for (final (value, color) in segments) {
      if (value <= 0) continue;
      final full = math.pi * 2 * value / total;
      final sweep = math.min(full, sweepTotal - drawn);
      if (sweep <= 0) break;
      final visible = segments.where((s) => s.$1 > 0).length > 1
          ? math.max(0.0, sweep - gap)
          : sweep;
      canvas.drawArc(
        rect,
        start,
        visible,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thickness
          ..strokeCap = StrokeCap.butt
          ..color = color,
      );
      start += full;
      drawn += full;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.segments != segments;
}

/// Pilha de cartões: o selecionado aparece inteiro e os outros espiam por
/// trás, cada vez mais estreitos. Tocar num cartão de trás o traz para a
/// frente com uma animação de embaralhar. A base fica num bolso.
class CardWallet extends StatefulWidget {
  const CardWallet({
    super.key,
    required this.count,
    required this.selected,
    required this.onSelected,
    required this.faceBuilder,
    required this.labelBuilder,
    this.peek = 40,
    this.maxBehind = 3,
  });

  final int count;
  final int selected;
  final ValueChanged<int> onSelected;

  /// Desenha a face do cartão [index]. [front] indica o cartão da frente;
  /// [bottomInset] é a parte coberta pelo bolso.
  final Widget Function(
          BuildContext context, int index, bool front, double bottomInset)
      faceBuilder;

  /// Nome falado do cartão [index], para leitores de tela.
  final String Function(int index) labelBuilder;
  final double peek;
  final int maxBehind;

  static const cardRatio = 1.586;

  @override
  State<CardWallet> createState() => _CardWalletState();
}

class _CardWalletState extends State<CardWallet> {
  int? _hovered;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = widget.count;
    final selected = widget.selected.clamp(0, count - 1);
    final behind = [
      for (var i = 1; i < count && i <= widget.maxBehind; i++)
        (selected + i) % count,
    ];
    final reduced = OrganizaMotion.reduced(context);
    final duration =
        reduced ? Duration.zero : const Duration(milliseconds: 420);
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final cardWidth = math.min(width, 420.0);
      final cardHeight = cardWidth / CardWallet.cardRatio;
      final left = (width - cardWidth) / 2;
      const tucked = 18.0;
      const pocketHeight = 40.0;
      final frontTop = behind.length * widget.peek;
      final pocketTop = frontTop + cardHeight - tucked;

      // Posição de cada cartão: os de trás mais altos e mais estreitos.
      Rect rectFor(int index) {
        if (index == selected) {
          return Rect.fromLTWH(left, frontTop, cardWidth, cardHeight);
        }
        final depth = behind.indexOf(index);
        if (depth < 0) {
          // Escondido atrás de todos.
          final inset = (widget.maxBehind + 1) * 14.0;
          return Rect.fromLTWH(
              left + inset, 0, cardWidth - inset * 2, cardHeight);
        }
        final level = behind.length - depth; // 1 = logo atrás da frente
        final inset = level * 14.0;
        final lift = _hovered == index ? 8.0 : 0.0;
        return Rect.fromLTWH(
            left + inset,
            frontTop - level * widget.peek - lift,
            cardWidth - inset * 2,
            cardHeight);
      }

      // Pintura: o mais fundo primeiro, a frente por último.
      final order = [
        for (var i = 0; i < count; i++)
          if (i != selected && !behind.contains(i)) i,
        ...behind.reversed,
        selected,
      ];
      return SizedBox(
        key: const Key('card-wallet'),
        height: pocketTop + pocketHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final index in order)
              AnimatedPositioned.fromRect(
                key: ValueKey('wallet-slot-$index'),
                duration: duration,
                curve: Curves.easeOutCubic,
                rect: rectFor(index),
                child: AnimatedOpacity(
                  duration: duration,
                  opacity: index == selected || behind.contains(index) ? 1 : 0,
                  child: MouseRegion(
                    cursor: index == selected
                        ? MouseCursor.defer
                        : SystemMouseCursors.click,
                    onEnter: (_) => setState(() => _hovered = index),
                    onExit: (_) => setState(() => _hovered = null),
                    child: Semantics(
                      button: index != selected,
                      selected: index == selected,
                      label: widget.labelBuilder(index),
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          key: Key('wallet-card-$index'),
                          onTap: index == selected
                              ? null
                              : () => widget.onSelected(index),
                          child: widget.faceBuilder(
                              context, index, index == selected, tucked),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: pocketTop,
              height: pocketHeight,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        scheme.surfaceContainerHighest,
                        scheme.surfaceContainerHigh,
                      ],
                    ),
                    border: Border.all(color: scheme.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .3),
                        blurRadius: 16,
                        offset: const Offset(0, -6),
                      ),
                    ],
                  ),
                  child: Center(
                    child: count > 1
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < count; i++)
                                AnimatedContainer(
                                  duration: duration,
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 3),
                                  width: i == selected ? 18 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: i == selected
                                        ? scheme.primary
                                        : scheme.outline.withValues(alpha: .6),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                            ],
                          )
                        : Container(
                            width: 44,
                            height: 4,
                            decoration: BoxDecoration(
                              color: scheme.outline.withValues(alpha: .5),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

/// Opção do [ThemeSwitcher].
class ThemeSwitcherOption {
  const ThemeSwitcherOption(this.id, this.icon, this.label);

  final String id;
  final IconData icon;
  final String label;
}

const themeSwitcherOptions = [
  ThemeSwitcherOption('dark', Icons.dark_mode_outlined, 'Escuro'),
  ThemeSwitcherOption('light', Icons.light_mode_outlined, 'Claro'),
  ThemeSwitcherOption('gold', Icons.auto_awesome_outlined, 'Dourado'),
  ThemeSwitcherOption('twilight', Icons.wb_twilight_outlined, 'Crepúsculo'),
  ThemeSwitcherOption('system', Icons.brightness_auto_outlined, 'Automático'),
];

/// Seletor de tema em cápsula com um indicador que desliza até o ícone
/// escolhido.
class ThemeSwitcher extends StatelessWidget {
  const ThemeSwitcher({
    super.key,
    required this.selected,
    required this.onChanged,
    this.options = themeSwitcherOptions,
  });

  final String selected;
  final ValueChanged<String> onChanged;
  final List<ThemeSwitcherOption> options;

  static const _item = 32.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final index = options.indexWhere((item) => item.id == selected);
    final reduced = OrganizaMotion.reduced(context);
    return Container(
      key: const Key('theme-switcher'),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .45),
        borderRadius: BorderRadius.circular(_item),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: SizedBox(
        width: _item * options.length,
        height: _item,
        child: Stack(
          children: [
            if (index >= 0)
              AnimatedPositioned(
                duration: reduced ? Duration.zero : OrganizaMotion.medium,
                curve: Curves.easeOutBack,
                left: index * _item,
                top: 0,
                width: _item,
                height: _item,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.inverseSurface,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Row(
              children: [
                for (final option in options)
                  Tooltip(
                    message: option.label,
                    child: Semantics(
                      button: true,
                      selected: option.id == selected,
                      label: 'Tema ${option.label}',
                      child: ExcludeSemantics(
                        child: InkResponse(
                          key: Key('theme-switch-${option.id}'),
                          onTap: () => onChanged(option.id),
                          radius: _item / 2,
                          child: SizedBox.square(
                            dimension: _item,
                            child: AnimatedSwitcher(
                              duration:
                                  reduced ? Duration.zero : OrganizaMotion.fast,
                              child: Icon(
                                option.icon,
                                key: ValueKey(option.id == selected),
                                size: 17,
                                color: option.id == selected
                                    ? scheme.onInverseSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Sino com a contagem de avisos; abre a lista de notificações.
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.alerts,
    required this.hideValues,
    required this.onOpen,
  });

  final List<FinanceAlert> alerts;
  final bool hideValues;
  final ValueChanged<FinanceAlert> onOpen;

  static IconData iconFor(FinanceAlertKind kind) => switch (kind) {
        FinanceAlertKind.overdue => Icons.error_outline_rounded,
        FinanceAlertKind.invoice => Icons.credit_card_rounded,
        FinanceAlertKind.subscription => Icons.autorenew_rounded,
        FinanceAlertKind.budget => Icons.pie_chart_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = alerts.length;
    return MenuAnchor(
      alignmentOffset: const Offset(-260, 6),
      style: MenuStyle(
        padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outlineVariant),
        )),
      ),
      menuChildren: [
        SizedBox(
          width: 320,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child:
                      Text('Notificações', style: theme.textTheme.titleSmall),
                ),
                if (count > 0)
                  Text(
                    count == 1 ? '1 aviso' : '$count avisos',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        if (count == 0)
          SizedBox(
            width: 320,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded,
                      color: scheme.onSurfaceVariant),
                  const SizedBox(height: 6),
                  Text('Tudo em dia por aqui',
                      style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          )
        else
          for (var index = 0; index < alerts.length; index++)
            FadeSlideIn(
              delay: Duration(milliseconds: 40 * index),
              child: SizedBox(
                width: 320,
                child: MenuItemButton(
                  key: Key('alert-$index'),
                  onPressed: () => onOpen(alerts[index]),
                  style: const ButtonStyle(
                    padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  ),
                  leadingIcon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (alerts[index].kind == FinanceAlertKind.overdue ||
                                  alerts[index].kind == FinanceAlertKind.budget
                              ? scheme.error
                              : scheme.primary)
                          .withValues(alpha: .14),
                    ),
                    child: Icon(
                      iconFor(alerts[index].kind),
                      size: 17,
                      color: alerts[index].kind == FinanceAlertKind.overdue ||
                              alerts[index].kind == FinanceAlertKind.budget
                          ? scheme.error
                          : scheme.primary,
                    ),
                  ),
                  trailingIcon: Text(
                    hideValues
                        ? '••••'
                        : FinancialRules.formatBrl(alerts[index].amountInCents),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        alerts[index].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      Text(alerts[index].detail,
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ),
      ],
      builder: (context, menu, _) => IconButton(
        key: const Key('notification-bell'),
        tooltip: count == 0
            ? 'Notificações'
            : 'Notificações: ${count == 1 ? '1 aviso' : '$count avisos'}',
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          child: Icon(count > 0
              ? Icons.notifications_active_outlined
              : Icons.notifications_none_rounded),
        ),
      ),
    );
  }
}

/// Aba do [ExpandedTabs].
class ExpandedTab {
  const ExpandedTab(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// Abas em ícones redondos; a selecionada se expande e mostra o nome.
class ExpandedTabs extends StatelessWidget {
  const ExpandedTabs({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<ExpandedTab> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    final duration = reduced ? Duration.zero : OrganizaMotion.medium;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < tabs.length; index++)
            Tooltip(
              message: index == selected ? '' : tabs[index].label,
              child: Semantics(
                button: true,
                selected: index == selected,
                label: tabs[index].label,
                child: ExcludeSemantics(
                  child: InkWell(
                    key: Key('expanded-tab-$index'),
                    onTap: () => onSelected(index),
                    customBorder: const StadiumBorder(),
                    child: AnimatedContainer(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: index == selected
                            ? scheme.inverseSurface
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: AnimatedSize(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tabs[index].icon,
                              size: 18,
                              color: index == selected
                                  ? scheme.onInverseSurface
                                  : scheme.onSurfaceVariant,
                            ),
                            if (index == selected) ...[
                              const SizedBox(width: 7),
                              Text(
                                tabs[index].label,
                                style: TextStyle(
                                  color: scheme.onInverseSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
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

/// Opção do [AnimatedSelect].
class SelectOption<T> {
  const SelectOption({required this.value, required this.label, this.leading});

  final T value;
  final String label;
  final Widget? leading;
}

/// Campo de escolha com menu que abre com a seta girando e as opções
/// entrando em sequência.
class AnimatedSelect<T> extends StatefulWidget {
  const AnimatedSelect({
    super.key,
    required this.label,
    required this.icon,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final List<SelectOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  State<AnimatedSelect<T>> createState() => _AnimatedSelectState<T>();
}

class _AnimatedSelectState<T> extends State<AnimatedSelect<T>> {
  final _controller = MenuController();
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    final current = widget.options.firstWhere(
      (item) => item.value == widget.value,
      orElse: () => widget.options.first,
    );
    return LayoutBuilder(
      builder: (context, constraints) => MenuAnchor(
        controller: _controller,
        onOpen: () => setState(() => _open = true),
        onClose: () => setState(() => _open = false),
        alignmentOffset: const Offset(0, 6),
        style: MenuStyle(
          minimumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 0)),
          maximumSize: WidgetStatePropertyAll(Size(constraints.maxWidth, 360)),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(6)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: scheme.outlineVariant),
          )),
        ),
        menuChildren: [
          for (var index = 0; index < widget.options.length; index++)
            FadeSlideIn(
              delay: Duration(milliseconds: 30 * index),
              child: MenuItemButton(
                key: Key('select-option-$index'),
                leadingIcon: widget.options[index].leading,
                trailingIcon: widget.options[index].value == widget.value
                    ? Icon(Icons.check_rounded, size: 18, color: scheme.primary)
                    : null,
                onPressed: () => widget.onChanged(widget.options[index].value),
                child: Text(widget.options[index].label),
              ),
            ),
        ],
        builder: (context, controller, _) => Semantics(
          button: true,
          label: '${widget.label}: ${current.label}',
          child: ExcludeSemantics(
            child: InkWell(
              key: const Key('animated-select'),
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              child: AnimatedContainer(
                duration: reduced ? Duration.zero : OrganizaMotion.fast,
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _open ? scheme.primary : scheme.outline,
                    width: _open ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(widget.icon, size: 20, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(widget.label, style: theme.textTheme.labelSmall),
                          Row(
                            children: [
                              if (current.leading != null) ...[
                                current.leading!,
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Text(
                                  current.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? .5 : 0,
                      duration: reduced ? Duration.zero : OrganizaMotion.medium,
                      curve: Curves.easeOutBack,
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Área tracejada para escolher um arquivo. Ao passar o mouse a borda acende
/// e o ícone sobe; com arquivo escolhido mostra a miniatura e "Trocar".
class UploadDropzone extends StatefulWidget {
  const UploadDropzone({
    super.key,
    required this.onPick,
    this.title = 'Clique para escolher uma imagem',
    this.hint = 'PNG, JPG, WEBP ou GIF · até 10 MB',
    this.imagePath,
    this.icon = Icons.cloud_upload_outlined,
  });

  final VoidCallback onPick;
  final String title;
  final String hint;
  final String? imagePath;
  final IconData icon;

  @override
  State<UploadDropzone> createState() => _UploadDropzoneState();
}

class _UploadDropzoneState extends State<UploadDropzone> {
  var _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    final path = widget.imagePath;
    final hasImage = path != null && File(path).existsSync();
    final active = _hover;
    return Semantics(
      button: true,
      label: hasImage ? 'Trocar imagem' : widget.title,
      child: ExcludeSemantics(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            key: const Key('upload-dropzone'),
            onTap: widget.onPick,
            child: CustomPaint(
              painter: _DashedBorderPainter(
                color: active ? scheme.primary : scheme.outline,
                radius: 16,
              ),
              child: AnimatedContainer(
                duration: reduced ? Duration.zero : OrganizaMotion.fast,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: active
                      ? scheme.primary.withValues(alpha: .07)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    if (hasImage)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(path),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      AnimatedSlide(
                        offset: active ? const Offset(0, -.12) : Offset.zero,
                        duration:
                            reduced ? Duration.zero : OrganizaMotion.medium,
                        curve: Curves.easeOutBack,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: scheme.primary.withValues(alpha: .14),
                          ),
                          child: Icon(widget.icon, color: scheme.primary),
                        ),
                      ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasImage ? 'Imagem escolhida' : widget.title,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hasImage ? 'Clique para trocar' : widget.hint,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(.7),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, math.min(distance + 6, metric.length)),
          paint,
        );
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
