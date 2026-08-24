import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../theme/coffea_theme.dart';
import '../../util/estadisticas.dart';

/// Gráfica de curva ajustada + banda de confianza 95% + puntos observados
/// (media ± DE), replicando la sección "Resultados" de la app Streamlit pero
/// dibujada a mano con CustomPainter para igualar el lenguaje visual del
/// diseño aprobado (líneas + banda + marcadores, sin un chart library
/// genérico). -M se dibuja punteado/hueco, +M sólido/relleno.
class CurvaChart extends StatelessWidget {
  final List<CurvaPunto> curvaControl;
  final List<CurvaPunto> curvaTratado;
  final List<MediaSdPunto> puntosControl;
  final List<MediaSdPunto> puntosTratado;
  final bool mostrarBanda;

  const CurvaChart({
    super.key,
    required this.curvaControl,
    required this.curvaTratado,
    required this.puntosControl,
    required this.puntosTratado,
    this.mostrarBanda = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, 210),
          painter: _CurvaChartPainter(
            curvaControl: curvaControl,
            curvaTratado: curvaTratado,
            puntosControl: puntosControl,
            puntosTratado: puntosTratado,
            mostrarBanda: mostrarBanda,
          ),
        ),
      ),
    );
  }
}

class _CurvaChartPainter extends CustomPainter {
  final List<CurvaPunto> curvaControl;
  final List<CurvaPunto> curvaTratado;
  final List<MediaSdPunto> puntosControl;
  final List<MediaSdPunto> puntosTratado;
  final bool mostrarBanda;

  _CurvaChartPainter({
    required this.curvaControl,
    required this.curvaTratado,
    required this.puntosControl,
    required this.puntosTratado,
    required this.mostrarBanda,
  });

  static const _colorTratado = CoffeaColors.terracota;
  static const _colorControl = CoffeaColors.piedra;

  @override
  void paint(Canvas canvas, Size size) {
    const padLeft = 34.0;
    const padRight = 8.0;
    const padTop = 10.0;
    const padBottom = 34.0;
    final chartRect = Rect.fromLTRB(padLeft, padTop, size.width - padRight, size.height - padBottom);
    if (chartRect.width <= 0 || chartRect.height <= 0) return;

    final dias = <int>{
      ...puntosControl.map((p) => p.dat),
      ...puntosTratado.map((p) => p.dat),
    }.toList()
      ..sort();
    if (dias.isEmpty) return;
    final diaMin = dias.first.toDouble();
    final diaMax = dias.last.toDouble();

    final extremosObs = <double>[];
    for (final p in [...puntosControl, ...puntosTratado]) {
      extremosObs.add(p.media - p.sd);
      extremosObs.add(p.media + p.sd);
    }
    if (extremosObs.isEmpty) return;
    final yObsMin = extremosObs.reduce(math.min);
    final yObsMax = extremosObs.reduce(math.max);
    final rangoObs = math.max(yObsMax - yObsMin, 1e-6);
    final yMin = yObsMin - 0.22 * rangoObs;
    final yMax = yObsMax + 0.30 * rangoObs;

    double px(double dia) {
      if (diaMax == diaMin) return chartRect.center.dx;
      return chartRect.left + (dia - diaMin) / (diaMax - diaMin) * chartRect.width;
    }

    double py(double valor) {
      final t = (valor - yMin) / (yMax - yMin);
      return chartRect.bottom - t * chartRect.height;
    }

    _dibujarGrid(canvas, chartRect, yMin, yMax, py);
    _dibujarEjeX(canvas, chartRect, dias, px);

    if (mostrarBanda) {
      _dibujarBanda(canvas, chartRect, curvaControl, px, py, _colorControl);
      _dibujarBanda(canvas, chartRect, curvaTratado, px, py, _colorTratado);
    }
    _dibujarCurva(canvas, curvaControl, px, py, _colorControl, punteada: true);
    _dibujarCurva(canvas, curvaTratado, px, py, _colorTratado, punteada: false);

    _dibujarPuntos(canvas, puntosControl, px, py, _colorControl, relleno: false);
    _dibujarPuntos(canvas, puntosTratado, px, py, _colorTratado, relleno: true);
  }

  void _dibujarGrid(Canvas canvas, Rect rect, double yMin, double yMax, double Function(double) py) {
    final paint = Paint()
      ..color = CoffeaColors.border
      ..strokeWidth = 1;
    const nLineas = 4;
    for (int i = 0; i <= nLineas; i++) {
      final valor = yMin + (yMax - yMin) * i / nLineas;
      final y = py(valor);
      canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), paint);
      if (i == 0 || i == nLineas || i == nLineas ~/ 2) {
        _dibujarTexto(
          canvas,
          valor.toStringAsFixed(valor.abs() >= 100 ? 0 : (valor.abs() >= 10 ? 0 : 1)),
          Offset(rect.left - 6, y),
          alinearDerecha: true,
          tamano: 8.5,
          color: CoffeaColors.axisLabel,
        );
      }
    }
  }

  void _dibujarEjeX(Canvas canvas, Rect rect, List<int> dias, double Function(double) px) {
    for (final d in dias) {
      _dibujarTexto(
        canvas,
        '$d',
        Offset(px(d.toDouble()), rect.bottom + 8),
        centrado: true,
        tamano: 9,
        color: CoffeaColors.inkSubtle,
      );
    }
    _dibujarTexto(
      canvas,
      'DÍAS DESPUÉS DEL TRASPLANTE',
      Offset(rect.center.dx, rect.bottom + 22),
      centrado: true,
      tamano: 7.5,
      color: CoffeaColors.disabled,
      espaciado: 0.8,
    );
  }

  void _dibujarBanda(Canvas canvas, Rect rect, List<CurvaPunto> curva, double Function(double) px,
      double Function(double) py, Color color) {
    if (curva.isEmpty || curva.any((p) => p.ciBajo == null || p.ciAlto == null)) return;
    final banda = Path();
    for (int i = 0; i < curva.length; i++) {
      final x = px(curva[i].t);
      final yAlto = py(curva[i].ciAlto!);
      if (i == 0) {
        banda.moveTo(x, yAlto);
      } else {
        banda.lineTo(x, yAlto);
      }
    }
    for (int i = curva.length - 1; i >= 0; i--) {
      final x = px(curva[i].t);
      final yBajo = py(curva[i].ciBajo!);
      banda.lineTo(x, yBajo);
    }
    banda.close();
    canvas.drawPath(banda, Paint()..color = color.withValues(alpha: 0.14));
  }

  void _dibujarCurva(Canvas canvas, List<CurvaPunto> curva, double Function(double) px, double Function(double) py,
      Color color, {required bool punteada}) {
    if (curva.isEmpty) return;
    final path = Path();
    for (int i = 0; i < curva.length; i++) {
      final x = px(curva[i].t);
      final y = py(curva[i].y);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = punteada ? 1.8 : 2.6
      ..strokeCap = StrokeCap.round;
    if (punteada) {
      canvas.drawPath(_aPunteada(path, 1.5, 4.5), paint);
    } else {
      canvas.drawPath(path, paint);
    }
  }

  Path _aPunteada(Path original, double onLen, double offLen) {
    final dest = Path();
    for (final metric in original.computeMetrics()) {
      double distancia = 0;
      bool dibujar = true;
      while (distancia < metric.length) {
        final siguiente = distancia + (dibujar ? onLen : offLen);
        if (dibujar) {
          dest.addPath(metric.extractPath(distancia, math.min(siguiente, metric.length)), Offset.zero);
        }
        distancia = siguiente;
        dibujar = !dibujar;
      }
    }
    return dest;
  }

  void _dibujarPuntos(Canvas canvas, List<MediaSdPunto> puntos, double Function(double) px, double Function(double) py,
      Color color, {required bool relleno}) {
    final lineaError = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final borde = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final fondo = Paint()..color = relleno ? color : Colors.white;

    for (final p in puntos) {
      final x = px(p.dat.toDouble());
      final yMedia = py(p.media);
      if (p.sd > 0) {
        canvas.drawLine(Offset(x, py(p.media - p.sd)), Offset(x, py(p.media + p.sd)), lineaError);
      }
      canvas.drawCircle(Offset(x, yMedia), relleno ? 4.2 : 3.6, fondo);
      canvas.drawCircle(Offset(x, yMedia), relleno ? 4.2 : 3.6, borde);
    }
  }

  void _dibujarTexto(
    Canvas canvas,
    String texto,
    Offset posicion, {
    bool centrado = false,
    bool alinearDerecha = false,
    double tamano = 9,
    Color color = CoffeaColors.inkSubtle,
    double espaciado = 0,
  }) {
    final builder = ui.ParagraphBuilder(ui.ParagraphStyle(
      textAlign: centrado ? TextAlign.center : (alinearDerecha ? TextAlign.right : TextAlign.left),
    ))
      ..pushStyle(ui.TextStyle(
        color: color,
        fontSize: tamano,
        fontFamily: 'IBM Plex Sans',
        letterSpacing: espaciado,
      ))
      ..addText(texto);
    final paragraph = builder.build()..layout(const ui.ParagraphConstraints(width: 200));
    double dx = posicion.dx;
    if (centrado) {
      dx -= 100;
    } else if (alinearDerecha) {
      dx -= 200;
    }
    canvas.drawParagraph(paragraph, Offset(dx, posicion.dy - tamano / 2 - 1));
  }

  @override
  bool shouldRepaint(covariant _CurvaChartPainter oldDelegate) {
    return oldDelegate.curvaControl != curvaControl ||
        oldDelegate.curvaTratado != curvaTratado ||
        oldDelegate.puntosControl != puntosControl ||
        oldDelegate.puntosTratado != puntosTratado;
  }
}
