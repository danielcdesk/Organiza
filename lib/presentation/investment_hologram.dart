import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Um ponto do holograma: uma posição da carteira.
class HoloPoint {
  const HoloPoint({
    required this.label,
    required this.investedInCents,
    required this.currentInCents,
    required this.color,
  });

  final String label;
  final int investedInCents;
  final int currentInCents;
  final Color color;

  double get returnRate => investedInCents <= 0
      ? 0
      : (currentInCents - investedInCents) / investedInCents;
}

/// Modos de visualização, na ordem das abas.
const holoModes = [
  ('bubbles', 'Bolhas'),
  ('pins', 'Pinos'),
  ('waves', 'Ondas'),
];

/// Gráfico 3D em estilo holograma que muda de forma com a carteira:
/// - largura (x): quanto foi aplicado;
/// - profundidade (z): rentabilidade;
/// - altura (y): valor atual.
/// Arrastar gira a caixa. No app ela também gira devagar sozinha.
class InvestmentHologram extends StatefulWidget {
  const InvestmentHologram({
    super.key,
    required this.points,
    required this.mode,
    this.height = 300,
  });

  final List<HoloPoint> points;

  /// 'bubbles', 'pins' ou 'waves'.
  final String mode;
  final double height;

  @override
  State<InvestmentHologram> createState() => _InvestmentHologramState();
}

class _InvestmentHologramState extends State<InvestmentHologram>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  double _yaw = -.6;
  double _drift = 0;
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _intro.value = 1;
      _ticker?.stop();
    } else if (kReleaseMode && _ticker == null) {
      // Giro lento contínuo só no app; nos testes a cena fica parada.
      _ticker = createTicker((elapsed) {
        setState(() => _drift = elapsed.inMilliseconds / 1000 * .12);
      })
        ..start();
    }
  }

  @override
  void didUpdateWidget(covariant InvestmentHologram oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode &&
        !MediaQuery.disableAnimationsOf(context)) {
      _intro.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.points.length;
    final best = widget.points.isEmpty
        ? null
        : widget.points.reduce((a, b) => a.returnRate >= b.returnRate ? a : b);
    return Semantics(
      label: 'Holograma da carteira com $count '
          '${count == 1 ? 'posição' : 'posições'}'
          '${best == null ? '' : '. Maior rentabilidade: ${best.label}'}',
      child: ExcludeSemantics(
        child: GestureDetector(
          key: const Key('investment-hologram'),
          onHorizontalDragUpdate: (details) =>
              setState(() => _yaw += details.delta.dx * .01),
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: const Color(0xFF050507),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: .08)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AnimatedBuilder(
                  animation: _intro,
                  builder: (context, _) => CustomPaint(
                    size: Size.infinite,
                    painter: _HoloPainter(
                      points: widget.points,
                      mode: widget.mode,
                      yaw: _yaw + _drift,
                      progress: Curves.easeOutCubic.transform(_intro.value),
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

class _Vec {
  const _Vec(this.x, this.y, this.z);
  final double x, y, z;
}

class _HoloPainter extends CustomPainter {
  _HoloPainter({
    required this.points,
    required this.mode,
    required this.yaw,
    required this.progress,
  });

  final List<HoloPoint> points;
  final String mode;
  final double yaw;
  final double progress;

  static const _pitch = .52;
  static const _grid = Color(0xFF3DD68C);

  late Size _size;
  late double _scale;

  /// Projeta um ponto do cubo [-1, 1]³ na tela.
  Offset _project(_Vec v) {
    final cosY = math.cos(yaw), sinY = math.sin(yaw);
    final x1 = v.x * cosY - v.z * sinY;
    final z1 = v.x * sinY + v.z * cosY;
    final cosP = math.cos(_pitch), sinP = math.sin(_pitch);
    // Câmera olhando de cima: o fundo da caixa sobe na tela.
    final y2 = v.y * cosP + z1 * sinP;
    final z2 = -v.y * sinP + z1 * cosP;
    final perspective = 3.2 / (3.2 + z2);
    return Offset(
      _size.width / 2 + x1 * _scale * perspective,
      _size.height * .5 - y2 * _scale * perspective,
    );
  }

  double _depth(_Vec v) => v.x * math.sin(yaw) + v.z * math.cos(yaw) + v.y * .1;

  @override
  void paint(Canvas canvas, Size size) {
    _size = size;
    _scale = math.min(size.width * .25, size.height * .33);
    _drawBox(canvas);
    if (points.isEmpty) return;
    switch (mode) {
      case 'pins':
        _drawPins(canvas);
      case 'waves':
        _drawWaves(canvas);
      default:
        _drawBubbles(canvas);
    }
  }

  void _drawBox(Canvas canvas) {
    final line = Paint()
      ..color = _grid.withValues(alpha: .16)
      ..strokeWidth = 1;
    final edge = Paint()
      ..color = _grid.withValues(alpha: .32)
      ..strokeWidth = 1.2;
    const steps = 5;
    for (var i = 0; i <= steps; i++) {
      final t = -1 + 2 * i / steps;
      // Chão.
      canvas.drawLine(_project(_Vec(t, -1, -1)), _project(_Vec(t, -1, 1)),
          i == 0 || i == steps ? edge : line);
      canvas.drawLine(_project(_Vec(-1, -1, t)), _project(_Vec(1, -1, t)),
          i == 0 || i == steps ? edge : line);
    }
    // Paredes de trás, escolhidas pelo ângulo para nunca tapar os dados.
    final backZ = math.cos(yaw) >= 0 ? 1.0 : -1.0;
    final backX = math.sin(yaw) >= 0 ? 1.0 : -1.0;
    for (var i = 0; i <= steps; i++) {
      final t = -1 + 2 * i / steps;
      canvas.drawLine(
          _project(_Vec(t, -1, backZ)), _project(_Vec(t, 1, backZ)), line);
      canvas.drawLine(
          _project(_Vec(-1, t, backZ)), _project(_Vec(1, t, backZ)), line);
      canvas.drawLine(
          _project(_Vec(backX, -1, t)), _project(_Vec(backX, 1, t)), line);
      canvas.drawLine(
          _project(_Vec(backX, t, -1)), _project(_Vec(backX, t, 1)), line);
    }
  }

  ({double minR, double maxR, int maxValue, int maxInvested}) _ranges() {
    var minR = points.first.returnRate, maxR = minR;
    var maxValue = 1, maxInvested = 1;
    for (final p in points) {
      minR = math.min(minR, p.returnRate);
      maxR = math.max(maxR, p.returnRate);
      maxValue = math.max(maxValue, p.currentInCents);
      maxInvested = math.max(maxInvested, p.investedInCents);
    }
    return (
      minR: minR,
      maxR: maxR,
      maxValue: maxValue,
      maxInvested: maxInvested
    );
  }

  /// Coordenadas no cubo para cada posição.
  List<(_Vec, HoloPoint)> _positions() {
    final r = _ranges();
    final spread = math.max(.0001, r.maxR - r.minR);
    final result = <(_Vec, HoloPoint)>[];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      // Com poucos pontos, espalha pelo índice para não empilhar.
      final x = points.length == 1
          ? 0.0
          : -.8 +
              1.6 * (p.investedInCents / r.maxInvested) * .7 +
              (i / (points.length - 1)) * .48 -
              .24;
      final z =
          r.maxR == r.minR ? 0.0 : -.8 + 1.6 * (p.returnRate - r.minR) / spread;
      final y = -1 + 1.8 * (p.currentInCents / r.maxValue) * progress;
      result.add((_Vec(x.clamp(-.9, .9), y, z), p));
    }
    return result;
  }

  void _drawBubbles(Canvas canvas) {
    final r = _ranges();
    final items = _positions()
      ..sort((a, b) => _depth(b.$1).compareTo(_depth(a.$1)));
    for (final (v, p) in items) {
      final center = _project(v);
      final radius = (10 + 30 * math.sqrt(p.currentInCents / r.maxValue)) *
          progress *
          (_scale / 160);
      canvas.drawCircle(
        center,
        radius * 1.6,
        Paint()
          ..color = p.color.withValues(alpha: .25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.4),
            colors: [
              Color.lerp(p.color, Colors.white, .55)!,
              p.color,
              Color.lerp(p.color, Colors.black, .45)!,
            ],
            stops: const [0, .55, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      // Sombra no chão.
      final floor = _project(_Vec(v.x, -1, v.z));
      canvas.drawOval(
        Rect.fromCenter(
            center: floor, width: radius * 1.6, height: radius * .5),
        Paint()..color = p.color.withValues(alpha: .18),
      );
    }
  }

  void _drawPins(Canvas canvas) {
    final items = _positions()
      ..sort((a, b) => _depth(b.$1).compareTo(_depth(a.$1)));
    for (final (v, p) in items) {
      final top = _project(v);
      final base = _project(_Vec(v.x, -1, v.z));
      final color = p.returnRate >= 0 ? _grid : const Color(0xFFF0506E);
      canvas.drawLine(
        base,
        top,
        Paint()
          ..color = color.withValues(alpha: .55)
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(
        top,
        14,
        Paint()
          ..color = color.withValues(alpha: .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(top, 6, Paint()..color = color);
      canvas.drawCircle(top, 2.5, Paint()..color = Colors.white);
      canvas.drawCircle(base, 2, Paint()..color = color.withValues(alpha: .6));
    }
  }

  void _drawWaves(Canvas canvas) {
    final r = _ranges();
    final spread = math.max(.0001, r.maxR - r.minR);
    // Uma crista por posição, empilhadas em profundidade; cada uma tem um
    // pico na sua rentabilidade, com altura pelo valor atual.
    const ridges = 14;
    for (var k = ridges - 1; k >= 0; k--) {
      final z = -.9 + 1.8 * k / (ridges - 1);
      final t = k / (ridges - 1);
      final color =
          Color.lerp(const Color(0xFF5B3FE0), const Color(0xFF3DD68C), 1 - t)!;
      final path = Path();
      final fill = Path();
      for (var s = 0; s <= 48; s++) {
        final x = -1 + 2 * s / 48;
        var h = 0.0;
        for (var i = 0; i < points.length; i++) {
          final p = points[i];
          final center = r.maxR == r.minR
              ? -.6 + 1.2 * (points.length == 1 ? .5 : i / (points.length - 1))
              : -.85 + 1.7 * (p.returnRate - r.minR) / spread;
          final weight = p.currentInCents / r.maxValue;
          // Cada crista tem uma mistura própria, dando o relevo.
          final mix = .55 + .45 * math.sin(k * .9 + i * 1.7);
          final dx = (x - center) / .28;
          h += weight * mix * math.exp(-dx * dx);
        }
        final y = -1 + math.min(1.7, h * 1.3) * progress;
        final point = _project(_Vec(x, y, z));
        if (s == 0) {
          path.moveTo(point.dx, point.dy);
          fill.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
          fill.lineTo(point.dx, point.dy);
        }
      }
      final right = _project(_Vec(1, -1, z));
      final left = _project(_Vec(-1, -1, z));
      fill
        ..lineTo(right.dx, right.dy)
        ..lineTo(left.dx, left.dy)
        ..close();
      canvas.drawPath(fill,
          Paint()..color = const Color(0xFF050507).withValues(alpha: .85));
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HoloPainter old) =>
      old.yaw != yaw ||
      old.progress != progress ||
      old.mode != mode ||
      old.points != points;
}
