import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/coffea_theme.dart';

/// Dispersión de residuos (observado - predicho) vs día, para -M y +M del
/// modelo destacado, con línea de referencia en cero. Espejo visual de la
/// sección "Residuos" de la app Streamlit, dibujado a mano para mantener el
/// mismo lenguaje visual que curva_chart.dart.
class ResiduoChart extends StatelessWidget {
  final List<ResiduoPunto> residuosControl;
  final List<ResiduoPunto> residuosTratado;

  const ResiduoChart({super.key, required this.residuosControl, required this.residuosTratado});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, 190),
          painter: _ResiduoChartPainter(residuosControl: residuosControl, residuosTratado: residuosTratado),
        ),
      ),
    );
  }
}

class _ResiduoChartPainter extends CustomPainter {
  final List<ResiduoPunto> residuosControl;
  final List<ResiduoPunto> residuosTratado;

  _ResiduoChartPainter({required this.residuosControl, required this.residuosTratado});

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 34.0;
    const padRight = 8.0;
    const padTop = 12.0;
    const padBottom = 30.0;
    final rect = Rect.fromLTRB(padLeft, padTop, size.width - padRight, size.height - padBottom);
    if (rect.width <= 0 || rect.height <= 0) return;

    final todos = [...residuosControl, ...residuosTratado];
    if (todos.isEmpty) return;
    final diaMin = todos.map((p) => p.dat).reduce(math.min);
    final diaMax = todos.map((p) => p.dat).reduce(math.max);
    final absMax = todos.map((p) => p.residuo.abs()).reduce(math.max);
    final yMax = math.max(absMax * 1.25, 1e-6);

    double px(double dia) => diaMax == diaMin ? rect.center.dx : rect.left + (dia - diaMin) / (diaMax - diaMin) * rect.width;
    double py(double valor) => rect.center.dy - (valor / yMax) * (rect.height / 2);

    final gridPaint = Paint()
      ..color = CoffeaColors.border
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = rect.top + rect.height * i / 2;
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), gridPaint);
    }
    final zeroPaint = Paint()
      ..color = CoffeaColors.inkSubtle
      ..strokeWidth = 1.2;
    _dibujarPunteada(canvas, Offset(rect.left, py(0)), Offset(rect.right, py(0)), zeroPaint);

    _dibujarPuntos(canvas, residuosControl, px, py, CoffeaColors.piedra, relleno: false);
    _dibujarPuntos(canvas, residuosTratado, px, py, CoffeaColors.terracota, relleno: true);

    for (final d in {for (final p in todos) p.dat.round()}) {
      _texto(canvas, '$d', Offset(px(d.toDouble()), rect.bottom + 8), centrado: true);
    }
    _texto(canvas, yMax.toStringAsFixed(1), Offset(rect.left - 6, rect.top), alinearDerecha: true);
    _texto(canvas, '0', Offset(rect.left - 6, py(0)), alinearDerecha: true);
    _texto(canvas, (-yMax).toStringAsFixed(1), Offset(rect.left - 6, rect.bottom), alinearDerecha: true);
  }

  void _dibujarPuntos(Canvas canvas, List<ResiduoPunto> puntos, double Function(double) px, double Function(double) py,
      Color color, {required bool relleno}) {
    final borde = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fondo = Paint()..color = relleno ? color.withValues(alpha: 0.8) : Colors.white;
    for (final p in puntos) {
      final c = Offset(px(p.dat), py(p.residuo));
      canvas.drawCircle(c, 3.4, fondo);
      canvas.drawCircle(c, 3.4, borde);
    }
  }

  void _dibujarPunteada(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0, gap = 3.0;
    final total = (b - a).distance;
    final dir = (b - a) / total;
    double d = 0;
    while (d < total) {
      final p1 = a + dir * d;
      final p2 = a + dir * math.min(d + dash, total);
      canvas.drawLine(p1, p2, paint);
      d += dash + gap;
    }
  }

  void _texto(Canvas canvas, String texto, Offset pos, {bool centrado = false, bool alinearDerecha = false}) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: centrado ? TextAlign.center : (alinearDerecha ? TextAlign.right : TextAlign.left),
    ))
      ..pushStyle(ui.TextStyle(color: CoffeaColors.inkSubtle, fontSize: 8.5, fontFamily: 'IBM Plex Sans'))
      ..addText(texto);
    final p = builder.build()..layout(const ui.ParagraphConstraints(width: 200));
    double dx = pos.dx;
    if (centrado) {
      dx -= 100;
    } else if (alinearDerecha) {
      dx -= 200;
    }
    canvas.drawParagraph(p, Offset(dx, pos.dy - 5));
  }

  @override
  bool shouldRepaint(covariant _ResiduoChartPainter oldDelegate) =>
      oldDelegate.residuosControl != residuosControl || oldDelegate.residuosTratado != residuosTratado;
}
