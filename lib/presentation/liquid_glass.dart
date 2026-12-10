import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Efeitos "liquid glass": superfície de vidro, água que balança e botão que
/// se enche de líquido. Sem desfoque de fundo, para manter o desempenho.
/// Todos respeitam `MediaQuery.disableAnimations` (preferência "Animações").

/// Superfície de vidro: gradiente translúcido, reflexo diagonal e borda clara.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    required this.tint,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.strength = 1,
  });

  final Widget child;
  final Color tint;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// 0..1 — quanto do reflexo/borda aparece (menos em superfícies grandes).
  final double strength;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tint, Colors.white, dark ? .10 : .30)!,
            tint,
            Color.lerp(tint, Colors.black, dark ? .25 : .08)!,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: (dark ? .14 : .55) * strength),
        ),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(tint, Colors.black, .5)!
                .withValues(alpha: dark ? .45 : .16),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: const Alignment(-1, -1),
                      end: const Alignment(.6, .4),
                      colors: [
                        Colors.white.withValues(alpha: .26 * strength),
                        Colors.white.withValues(alpha: .04 * strength),
                        Colors.transparent,
                      ],
                      stops: const [0, .42, .43],
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Água dentro de um contêiner. [level] vai de 0 (vazio) a 1 (cheio);
/// [tilt] de −1 a 1 inclina a superfície. A água balança quando o nível ou a
/// inclinação mudam e acalma em ~2,5 s; parada, mantém ondulação suave.
class LiquidFill extends StatefulWidget {
  const LiquidFill({
    super.key,
    required this.level,
    required this.color,
    this.tilt = 0,
  });

  final double level;
  final Color color;
  final double tilt;

  @override
  State<LiquidFill> createState() => _LiquidFillState();
}

class _LiquidFillState extends State<LiquidFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slosh = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
    value: 1,
  );
  bool _started = false;

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      if (!_reduced) _slosh.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(LiquidFill old) {
    super.didUpdateWidget(old);
    final moved = (widget.tilt - old.tilt).abs() > .12 ||
        (widget.level - old.level).abs() > .01;
    if (moved && !_reduced && _slosh.value > .35) _slosh.forward(from: 0);
  }

  @override
  void dispose() {
    _slosh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duration =
        _reduced ? Duration.zero : const Duration(milliseconds: 900);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.level.clamp(0, 1).toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, level, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: widget.tilt.clamp(-1, 1).toDouble()),
        duration: duration,
        curve: Curves.easeOutBack,
        builder: (context, tilt, _) => AnimatedBuilder(
          animation: _slosh,
          builder: (context, _) => CustomPaint(
            painter: _LiquidPainter(
              level: level,
              tilt: tilt,
              slosh: _reduced ? 1 : _slosh.value,
              color: widget.color,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({
    required this.level,
    required this.tilt,
    required this.slosh,
    required this.color,
  });

  final double level;
  final double tilt;

  /// 0 = início do balanço, 1 = água calma.
  final double slosh;
  final Color color;

  Path _wave(Size size, double amplitude, double phase, double frequency) {
    final base = size.height * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 4) {
      final t = x / size.width;
      final y = base +
          amplitude * math.sin(2 * math.pi * (t * frequency) + phase) +
          tilt * (t - .5) * size.height * .22;
      path.lineTo(x, y.clamp(0, size.height));
    }
    return path
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;
    final energy = math.pow(1 - slosh, 2).toDouble();
    final amplitude = 2.5 + 9 * energy;
    final phase = slosh * math.pi * 5;
    final rect = Offset.zero & size;
    canvas.drawPath(
      _wave(size, amplitude * .8, phase + 1.7, 1.1),
      Paint()..color = color.withValues(alpha: .28),
    );
    final front = _wave(size, amplitude, phase, 1.35);
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .55), color.withValues(alpha: .85)],
        ).createShader(rect),
    );
    // Brilho na superfície da água.
    canvas.drawPath(
      front,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: .45),
    );
  }

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.level != level ||
      old.tilt != tilt ||
      old.slosh != slosh ||
      old.color != color;
}

/// Botão que se enche de líquido ao ser pressionado e vira ✓ antes de
/// chamar [onCompleted]. Com animações desligadas, chama na hora.
class LiquidPayButton extends StatefulWidget {
  const LiquidPayButton({
    super.key,
    required this.label,
    required this.doneLabel,
    required this.onCompleted,
  });

  final String label;
  final String doneLabel;
  final VoidCallback onCompleted;

  @override
  State<LiquidPayButton> createState() => _LiquidPayButtonState();
}

class _LiquidPayButtonState extends State<LiquidPayButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  var _running = false;
  var _done = false;

  Future<void> _start() async {
    if (_running) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onCompleted();
      return;
    }
    setState(() => _running = true);
    await _fill.forward(from: 0);
    if (!mounted) return;
    setState(() => _done = true);
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (mounted) widget.onCompleted();
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: _done ? widget.doneLabel : widget.label,
      child: Material(
        color: scheme.primary.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _start,
          child: SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _fill,
                    builder: (context, _) => CustomPaint(
                      painter: _ButtonFillPainter(
                        progress: _fill.value,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Row(
                      key: ValueKey(_done),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_done) ...[
                          Icon(Icons.check_rounded,
                              size: 20, color: scheme.onPrimary),
                          const SizedBox(width: 8),
                        ],
                        AnimatedBuilder(
                          animation: _fill,
                          builder: (context, _) => Text(
                            _done ? widget.doneLabel : widget.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color.lerp(scheme.primary,
                                  scheme.onPrimary, _fill.value)!,
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _ButtonFillPainter extends CustomPainter {
  _ButtonFillPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final eased = Curves.easeInOutCubic.transform(progress);
    final front = size.width * eased * 1.08;
    final wobble = 7 * (1 - eased);
    final path = Path()..moveTo(0, 0);
    path.lineTo(front, 0);
    for (var y = 0.0; y <= size.height; y += 2) {
      path.lineTo(
          front +
              wobble * math.sin(y / size.height * math.pi * 2 + progress * 9),
          y);
    }
    path
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ButtonFillPainter old) =>
      old.progress != progress || old.color != color;
}
