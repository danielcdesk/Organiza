import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Paletas da esfera, do centro para as manchas.
const auraPalettes = <String, List<Color>>{
  // Saldo positivo: azuis frios com lilás.
  'cool': [
    Color(0xFFDDE9F2),
    Color(0xFF4F8FD8),
    Color(0xFF6A5BE2),
    Color(0xFFB8A6F0),
    Color(0xFF7FD3C8),
  ],
  // Saldo negativo: laranja, vermelho e roxo.
  'warm': [
    Color(0xFFFFB347),
    Color(0xFFF24F13),
    Color(0xFF8A2BE2),
    Color(0xFFE0367A),
    Color(0xFFFF8A3D),
  ],
  // Neutro (sem movimento): verde, amarelo e laranja suaves.
  'lime': [
    Color(0xFFF2E6A0),
    Color(0xFF9BE08C),
    Color(0xFFF29A4A),
    Color(0xFF6CC7A8),
    Color(0xFFE8C547),
  ],
};

/// Esfera de gradiente desfocada que gira devagar, como uma capa de disco.
/// Sem animações, fica parada.
class AuraOrb extends StatefulWidget {
  const AuraOrb({super.key, required this.palette, this.size = 220});

  /// Chave de [auraPalettes].
  final String palette;
  final double size;

  @override
  State<AuraOrb> createState() => _AuraOrbState();
}

class _AuraOrbState extends State<AuraOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _spin.stop();
    } else if (kReleaseMode) {
      // Gira para sempre só no app; nos testes uma volta curta basta.
      if (!_spin.isAnimating) _spin.repeat();
    } else if (_spin.value == 0) {
      _spin.forward();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = auraPalettes[widget.palette] ?? auraPalettes['cool']!;
    final blur = widget.size * .07;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _spin,
            builder: (context, _) => ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: CustomPaint(
                painter: _AuraPainter(colors: colors, turn: _spin.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.colors, required this.turn});

  final List<Color> colors;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .36;
    // Halo suave em volta.
    canvas.drawCircle(
      center,
      radius * 1.25,
      Paint()
        ..shader = RadialGradient(colors: [
          colors[2].withValues(alpha: .35),
          colors[2].withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: center, radius: radius * 1.25)),
    );
    canvas.save();
    canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: radius)));
    canvas.drawCircle(center, radius, Paint()..color = colors[0]);
    final angle = turn * math.pi * 2;
    for (var i = 1; i < colors.length; i++) {
      final a = angle * (i.isEven ? 1 : -1) + i * 1.3;
      final blob =
          center + Offset(math.cos(a), math.sin(a)) * radius * (.35 + i * .08);
      final blobRadius = radius * (.75 + (i % 2) * .2);
      canvas.drawCircle(
        blob,
        blobRadius,
        Paint()
          ..shader = RadialGradient(colors: [
            colors[i],
            colors[i].withValues(alpha: 0),
          ]).createShader(Rect.fromCircle(center: blob, radius: blobRadius)),
      );
    }
    // Faixa de luz diagonal, como nas capas.
    canvas.drawPath(
      Path()
        ..moveTo(center.dx - radius, center.dy + radius * .2)
        ..quadraticBezierTo(center.dx, center.dy - radius * .1,
            center.dx + radius, center.dy - radius * .7)
        ..lineTo(center.dx + radius, center.dy - radius * .45)
        ..quadraticBezierTo(center.dx, center.dy + radius * .15,
            center.dx - radius, center.dy + radius * .5)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .28),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.colors != colors;
}
