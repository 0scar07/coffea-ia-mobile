import 'package:flutter/material.dart';

import 'coffea_theme.dart';

/// La marca de Coffea IA: un grano de café dibujado como óvalo + hendidura
/// central, la misma forma usada para el ícono de la app (ver
/// mobile/assets/icon/). Se dibuja con CustomPainter en vez de un asset
/// rasterizado para que quede nítido a cualquier tamaño/densidad y para que
/// el badge del logo dentro de la app use exactamente la misma marca que el
/// ícono del launcher -- antes eran cosas distintas (un ícono de Material
/// genérico vs. la marca real), lo que rompía la coherencia de marca.
class CoffeaMark extends StatelessWidget {
  final double size;
  final Color color;
  final double strokeWidth;

  const CoffeaMark({super.key, this.size = 15, this.color = const Color(0xFFD9724F), double? strokeWidth})
      : strokeWidth = strokeWidth ?? size * (1.7 / 24);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CoffeaMarkPainter(color: color, strokeWidth: strokeWidth)),
    );
  }
}

/// Badge cuadrado oscuro con la marca adentro -- el tratamiento usado en la
/// barra superior de las pantallas y en el splash.
class CoffeaLogoBadge extends StatelessWidget {
  final double size;
  const CoffeaLogoBadge({super.key, this.size = 29});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: CoffeaColors.espresso, borderRadius: BorderRadius.circular(size * 0.34)),
      alignment: Alignment.center,
      child: CoffeaMark(size: size * 0.52),
    );
  }
}

class _CoffeaMarkPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  const _CoffeaMarkPainter({required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-32 * 3.1415926535 / 180);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 6.6 * 2 * scale, height: 9 * 2 * scale), paint);
    canvas.restore();

    Offset p(double x, double y) => Offset(x * scale, y * scale) - Offset(12 * scale, 12 * scale);
    final crease = Path()
      ..moveTo(p(10.02, 13.87).dx, p(10.02, 13.87).dy)
      ..cubicTo(
        p(11.34, 12.55).dx, p(11.34, 12.55).dy,
        p(12.66, 11.34).dx, p(12.66, 11.34).dy,
        p(13.98, 10.13).dx, p(13.98, 10.13).dy,
      );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.drawPath(crease, paint..strokeWidth = strokeWidth * (1.3 / 1.7));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoffeaMarkPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
