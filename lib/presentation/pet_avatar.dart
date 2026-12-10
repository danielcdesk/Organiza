import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/pet_rules.dart';

/// O pet do Organiza: um robozinho cúbico com tela no rosto, antena e base
/// luminosa. A expressão muda com o humor e ele flutua devagar.
class PetAvatar extends StatefulWidget {
  const PetAvatar({
    super.key,
    required this.color,
    required this.mood,
    this.size = 120,
    this.locked = false,
  });

  final Color color;
  final PetMood mood;
  final double size;

  /// Visual ainda bloqueado: aparece apagado.
  final bool locked;

  @override
  State<PetAvatar> createState() => _PetAvatarState();
}

class _PetAvatarState extends State<PetAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || widget.locked) {
      _float.stop();
    } else if (kReleaseMode) {
      if (!_float.isAnimating) _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _float,
            builder: (context, _) => CustomPaint(
              painter: _PetPainter(
                color: widget.locked ? const Color(0xFF55555C) : widget.color,
                mood: widget.mood,
                bob: math.sin(_float.value * math.pi * 2),
                locked: widget.locked,
              ),
            ),
          ),
        ),
      );
}

class _PetPainter extends CustomPainter {
  const _PetPainter({
    required this.color,
    required this.mood,
    required this.bob,
    required this.locked,
  });

  final Color color;
  final PetMood mood;
  final double bob;
  final bool locked;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final lift = bob * s * .025;
    final light = Color.lerp(color, Colors.white, .35)!;
    final dark = Color.lerp(color, Colors.black, .35)!;

    // Base luminosa e sombra.
    final baseRect = Rect.fromCenter(
        center: Offset(s * .5, s * .86), width: s * .52, height: s * .12);
    canvas.drawOval(
      baseRect.inflate(s * .04),
      Paint()
        ..color = color.withValues(alpha: locked ? .08 : .28 - bob * .06)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .05),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRect, Radius.circular(s * .06)),
      Paint()
        ..shader = LinearGradient(colors: [
          light.withValues(alpha: .9),
          color.withValues(alpha: .7),
        ]).createShader(baseRect),
    );

    canvas.save();
    canvas.translate(0, -lift);

    // Bracinhos.
    final arm = Paint()..color = const Color(0xFFB9B9C2);
    for (final side in [-1.0, 1.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(s * (.5 + side * .36), s * .58),
            width: s * .1,
            height: s * .16,
          ),
          Radius.circular(s * .05),
        ),
        arm,
      );
    }

    // Antena com bolinha brilhante.
    final antennaTop = Offset(s * .5, s * .1);
    canvas.drawLine(
      Offset(s * .5, s * .2),
      antennaTop,
      Paint()
        ..color = const Color(0xFFB9B9C2)
        ..strokeWidth = s * .025
        ..strokeCap = StrokeCap.round,
    );
    if (!locked) {
      canvas.drawCircle(
        antennaTop,
        s * .06,
        Paint()
          ..color = light.withValues(alpha: .6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .03),
      );
    }
    canvas.drawCircle(antennaTop, s * .035, Paint()..color = light);

    // Corpo cúbico com brilho.
    final body = Rect.fromLTWH(s * .17, s * .19, s * .66, s * .6);
    final bodyShape = RRect.fromRectAndRadius(body, Radius.circular(s * .14));
    canvas.drawRRect(
      bodyShape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, color, dark],
          stops: const [0, .45, 1],
        ).createShader(body),
    );
    canvas.drawRRect(
      bodyShape.deflate(s * .02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .012
        ..color = Colors.white.withValues(alpha: .22),
    );

    // Tela do rosto.
    final screen = Rect.fromLTWH(s * .25, s * .31, s * .5, s * .3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(s * .08)),
      Paint()..color = const Color(0xFF141418),
    );
    _face(canvas, screen, s);

    canvas.restore();
  }

  void _face(Canvas canvas, Rect screen, double s) {
    final glow = locked ? const Color(0xFF6E6E78) : const Color(0xFFE9FFF4);
    final paint = Paint()
      ..color = glow
      ..strokeWidth = s * .03
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final left =
        Offset(screen.left + screen.width * .3, screen.center.dy - s * .02);
    final right =
        Offset(screen.left + screen.width * .7, screen.center.dy - s * .02);
    final eye = s * .045;
    if (locked) {
      // Cadeado simples no lugar do rosto.
      final lock = Rect.fromCenter(
          center: screen.center + Offset(0, s * .02),
          width: s * .12,
          height: s * .09);
      canvas.drawRRect(RRect.fromRectAndRadius(lock, Radius.circular(s * .02)),
          Paint()..color = glow);
      canvas.drawArc(
          Rect.fromCenter(
              center: lock.topCenter, width: s * .08, height: s * .09),
          math.pi,
          math.pi,
          false,
          paint..strokeWidth = s * .02);
      return;
    }
    switch (mood) {
      case PetMood.happy:
        // Olhos em arco (^ ^) e sorriso aberto.
        for (final c in [left, right]) {
          canvas.drawArc(
              Rect.fromCircle(center: c + Offset(0, eye * .5), radius: eye),
              math.pi * 1.1,
              math.pi * .8,
              false,
              paint);
        }
        canvas.drawArc(
          Rect.fromCenter(
              center: Offset(screen.center.dx, screen.center.dy + s * .03),
              width: s * .14,
              height: s * .09),
          .15,
          math.pi - .3,
          false,
          paint,
        );
      case PetMood.calm:
        for (final c in [left, right]) {
          canvas.drawCircle(c, eye * .7, Paint()..color = glow);
        }
        canvas.drawArc(
          Rect.fromCenter(
              center: Offset(screen.center.dx, screen.center.dy + s * .05),
              width: s * .1,
              height: s * .04),
          .2,
          math.pi - .4,
          false,
          paint,
        );
      case PetMood.worried:
        // Sobrancelhas inclinadas e boca torta.
        for (final (c, side) in [(left, -1.0), (right, 1.0)]) {
          canvas.drawCircle(
              c + Offset(0, eye * .3), eye * .6, Paint()..color = glow);
          canvas.drawLine(c + Offset(-eye * side, -eye * 1.2),
              c + Offset(eye * side, -eye * .6), paint);
        }
        final mouth = Path()
          ..moveTo(screen.center.dx - s * .06, screen.center.dy + s * .08)
          ..quadraticBezierTo(screen.center.dx, screen.center.dy + s * .04,
              screen.center.dx + s * .06, screen.center.dy + s * .08);
        canvas.drawPath(mouth, paint);
      case PetMood.tired:
        // Olhos semicerrados e boca reta.
        for (final c in [left, right]) {
          canvas.drawLine(c + Offset(-eye, 0), c + Offset(eye, 0), paint);
          canvas.drawArc(Rect.fromCircle(center: c, radius: eye * .8), 0,
              math.pi, false, paint..strokeWidth = s * .02);
          paint.strokeWidth = s * .03;
        }
        canvas.drawLine(
          Offset(screen.center.dx - s * .04, screen.center.dy + s * .07),
          Offset(screen.center.dx + s * .04, screen.center.dy + s * .07),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _PetPainter old) =>
      old.bob != bob ||
      old.color != color ||
      old.mood != mood ||
      old.locked != locked;
}
