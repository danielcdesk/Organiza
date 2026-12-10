import 'package:flutter/material.dart';

/// Primitivos de movimento do Organiza.
///
/// Todos respeitam `MediaQuery.disableAnimations`, que o app liga quando a
/// preferência "Animações" está desligada ou o sistema pede menos movimento:
/// nesse caso o estado final aparece direto, sem animar.
abstract final class OrganizaMotion {
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 300);
  static const stagger = Duration(milliseconds: 40);
  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Entra esmaecendo e deslizando alguns pixels para cima.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 8,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.delay + OrganizaMotion.medium,
  );
  late final Animation<double> _animation = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMicroseconds /
          (widget.delay + OrganizaMotion.medium).inMicroseconds,
      1,
      curve: OrganizaMotion.curve,
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (OrganizaMotion.reduced(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _animation,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _animation.value,
          child: Transform.translate(
            offset: Offset(0, (1 - _animation.value) * widget.offset),
            child: child,
          ),
        ),
      );
}

/// Envolve cada item em [FadeSlideIn] com atraso crescente (cascata).
/// Espaçadores (`SizedBox` sem filho) passam direto.
List<Widget> staggered(List<Widget> children, {int maxSteps = 8}) {
  var step = 0;
  return [
    for (final child in children)
      if (child is SizedBox && child.child == null)
        child
      else
        FadeSlideIn(
          delay: OrganizaMotion.stagger * (step < maxSteps ? step++ : step),
          child: child,
        ),
  ];
}

/// Texto de valor que conta do anterior até o novo.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.textAlign,
    this.fromZero = false,
  });

  /// Conta a partir de zero na primeira exibição.
  final bool fromZero;
  final int value;
  final String Function(int value) format;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    if (OrganizaMotion.reduced(context)) {
      return Text(format(value), style: style, textAlign: textAlign);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: fromZero ? 0 : null, end: value.toDouble()),
      duration: OrganizaMotion.slow,
      curve: OrganizaMotion.curve,
      builder: (context, current, _) => Text(
        format(current.round()),
        style: style,
        textAlign: textAlign,
      ),
    );
  }
}

/// Barra fina arredondada que se enche até [value] (0..1).
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 6,
    this.trackColor,
  });

  final double value;
  final Color color;
  final double height;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final track =
        trackColor ?? Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double fill) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: SizedBox(
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: track),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fill,
                  child: ColoredBox(color: color),
                ),
              ],
            ),
          ),
        );
    if (OrganizaMotion.reduced(context)) return bar(target);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: OrganizaMotion.slow,
      curve: OrganizaMotion.curve,
      builder: (context, fill, _) => bar(fill),
    );
  }
}

/// Acende a borda e eleva levemente o conteúdo ao passar o mouse.
class HoverGlow extends StatefulWidget {
  const HoverGlow({
    super.key,
    required this.child,
    this.borderRadius = 20,
  });

  final Widget child;
  final double borderRadius;

  @override
  State<HoverGlow> createState() => _HoverGlowState();
}

class _HoverGlowState extends State<HoverGlow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reduced = OrganizaMotion.reduced(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: reduced ? Duration.zero : OrganizaMotion.fast,
        curve: OrganizaMotion.curve,
        transform:
            Matrix4.translationValues(0, _hovered && !reduced ? -2 : 0, 0),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: _hovered ? scheme.outline : Colors.transparent,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

/// Troca de conteúdo (páginas, abas) com fade-through: some, depois o novo
/// entra subindo levemente.
class FadeThroughSwitcher extends StatelessWidget {
  const FadeThroughSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (OrganizaMotion.reduced(context)) return child;
    return AnimatedSwitcher(
      duration: OrganizaMotion.medium,
      switchInCurve: OrganizaMotion.curve,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, .012), end: Offset.zero)
              .animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Texto cujos dígitos embaralham e assentam da esquerda para a direita ao
/// aparecer e quando o valor muda. Só os dígitos que mudaram embaralham.
/// O texto final é sempre exatamente [text].
class ShuffleText extends StatefulWidget {
  const ShuffleText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<ShuffleText> createState() => _ShuffleTextState();
}

class _ShuffleTextState extends State<ShuffleText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  String _previous = '';

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant ShuffleText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _previous = oldWidget.text;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isDigit(String char) =>
      char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;

  String _frame(double t) {
    if (t >= 1) return widget.text;
    final chars = widget.text.split('');
    final digits = chars.where(_isDigit).length;
    var seen = 0;
    final tick = (t * 24).floor();
    final buffer = StringBuffer();
    for (var i = 0; i < chars.length; i++) {
      final char = chars[i];
      if (!_isDigit(char)) {
        buffer.write(char);
        continue;
      }
      final unchanged = i < _previous.length &&
          _previous.length == chars.length &&
          _previous[i] == char;
      final settleAt = .35 + .65 * (digits <= 1 ? 1 : seen / (digits - 1));
      seen++;
      if (unchanged || t >= settleAt) {
        buffer.write(char);
      } else {
        buffer.write((tick * 7 + i * 3) % 10);
      }
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(widget.text, style: widget.style);
    if (OrganizaMotion.reduced(context)) return text;
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) =>
              Text(_frame(_controller.value), style: widget.style),
        ),
      ),
    );
  }
}
