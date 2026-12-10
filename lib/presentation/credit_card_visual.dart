import 'package:flutter/material.dart';

import '../domain/models.dart';
import 'shared_widgets.dart';

/// Cartão de crédito desenhado (chip, aproximação, bandeira e reflexo),
/// usado na tela Cartões e na Visão geral.
class CreditCardVisual extends StatelessWidget {
  const CreditCardVisual({
    super.key,
    required this.card,
    required this.hideValues,
    this.tilt = Offset.zero,
    this.bottomInset = 0,
  });

  final CreditCard card;
  final bool hideValues;
  final Offset tilt;

  /// Espaço extra embaixo, para o texto não ficar atrás do bolso da carteira.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final base =
        card.colorValue == 0 ? const Color(0xFF2B2B30) : Color(card.colorValue);
    final dark = Color.lerp(base, Colors.black, .4)!;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: .22)),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: .32),
            blurRadius: 30,
            offset: Offset(tilt.dx * -10, 14 + tilt.dy * 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(21),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color.lerp(base, Colors.white, .14)!, dark],
                  ),
                ),
              ),
            ),
            // Reflexo de vidro que se move com a inclinação.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-1 - tilt.dx * .6, -1 - tilt.dy * .6),
                      end: Alignment(.7 - tilt.dx * .6, .5 - tilt.dy * .6),
                      colors: [
                        Colors.white.withValues(alpha: .30),
                        Colors.white.withValues(alpha: .06),
                        Colors.transparent,
                      ],
                      stops: const [0, .45, .46],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -54,
              top: -70,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .085),
                    width: 34,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 22,
              bottom: -88,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .045),
                ),
              ),
            ),
            // O conteúdo é desenhado num tamanho de referência e escalado,
            // como a arte impressa de um cartão: nunca estoura.
            Positioned.fill(
              child: LayoutBuilder(builder: (context, constraints) {
                const referenceWidth = 400.0;
                final scale = constraints.maxWidth / referenceWidth;
                if (!scale.isFinite || scale <= 0) {
                  return const SizedBox.shrink();
                }
                return FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox(
                    width: referenceWidth,
                    height: constraints.maxHeight / scale,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          26, 22, 26, 22 + bottomInset / scale),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'ORGANIZA',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .92),
                                  fontSize: 12,
                                  letterSpacing: 1.3,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'CRÉDITO',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: .58),
                                  fontSize: 10,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Row(
                            children: [
                              _ChipVisual(),
                              SizedBox(width: 12),
                              Icon(
                                Icons.contactless_rounded,
                                color: Color(0xD9FFFFFF),
                                size: 25,
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            hideValues
                                ? '••••  ••••  ••••  ••••'
                                : '••••  ••••  ••••  ${card.lastFour}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'CARTÃO',
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: .5),
                                        fontSize: 9,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      card.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _CardBrandMark(brand: card.brand),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipVisual extends StatelessWidget {
  const _ChipVisual();

  @override
  Widget build(BuildContext context) => Container(
        width: 45,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFE2C982),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFB69E5B)),
        ),
        child: CustomPaint(painter: _ChipPainter()),
      );
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9E8647)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * .48, 0),
      Offset(size.width * .48, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * .5),
      Offset(size.width, size.height * .5),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .18,
          size.height * .19,
          size.width * .62,
          size.height * .62,
        ),
        const Radius.circular(4),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardBrandMark extends StatelessWidget {
  const _CardBrandMark({required this.brand});

  final CardBrand brand;

  @override
  Widget build(BuildContext context) {
    if (brand == CardBrand.mastercard) {
      return SizedBox(
        width: 43,
        height: 26,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              child: CircleAvatar(
                radius: 13,
                backgroundColor: Colors.white.withValues(alpha: .88),
              ),
            ),
            Positioned(
              right: 0,
              child: CircleAvatar(
                radius: 13,
                backgroundColor: Colors.white.withValues(alpha: .5),
              ),
            ),
          ],
        ),
      );
    }
    return Text(
      brandName(brand),
      style: const TextStyle(
        color: Colors.white,
        fontSize: 13,
        fontWeight: FontWeight.w800,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

/// Inclina o cartão em 3D seguindo o mouse.
class TiltableCreditCard extends StatefulWidget {
  const TiltableCreditCard({
    super.key,
    required this.card,
    required this.hideValues,
    this.bottomInset = 0,
  });

  final CreditCard card;
  final bool hideValues;
  final double bottomInset;

  @override
  State<TiltableCreditCard> createState() => _TiltableCreditCardState();
}

class _TiltableCreditCardState extends State<TiltableCreditCard> {
  Offset _tilt = Offset.zero;

  void _update(PointerEvent event, Size size) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final x = (event.localPosition.dx / size.width) * 2 - 1;
    final y = (event.localPosition.dy / size.height) * 2 - 1;
    setState(() => _tilt = Offset(x.clamp(-1, 1), y.clamp(-1, 1)));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          return MouseRegion(
            onHover: (event) => _update(event, size),
            onExit: (_) => setState(() => _tilt = Offset.zero),
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(end: _tilt),
              duration: const Duration(milliseconds: 180),
              builder: (context, tilt, child) => Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0012)
                  ..rotateX(-tilt.dy * .08)
                  ..rotateY(tilt.dx * .10),
                child: CreditCardVisual(
                  card: widget.card,
                  hideValues: widget.hideValues,
                  tilt: tilt,
                  bottomInset: widget.bottomInset,
                ),
              ),
            ),
          );
        },
      );
}
