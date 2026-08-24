import 'dart:math' as math;

import '../data/models.dart';

/// Punto de media ± desviación estándar de las réplicas para un día. Espejo
/// de media_sd_por_dia en backend/app/models/data.py, calculado del lado del
/// cliente porque ya tenemos los registros crudos en el workspace.
class MediaSdPunto {
  final int dat;
  final double media;
  final double sd;
  final int n;
  const MediaSdPunto({required this.dat, required this.media, required this.sd, required this.n});
}

List<MediaSdPunto> mediaSdPorDia(List<RegistroLargo> datos, String variable, String grupo) {
  final porDia = <int, List<double>>{};
  for (final r in datos) {
    if (r.variable != variable || r.grupo != grupo) continue;
    porDia.putIfAbsent(r.dat, () => []).add(r.valor);
  }
  final dias = porDia.keys.toList()..sort();
  return [
    for (final d in dias)
      MediaSdPunto(dat: d, media: _media(porDia[d]!), sd: _sdMuestral(porDia[d]!), n: porDia[d]!.length),
  ];
}

double _media(List<double> v) => v.reduce((a, b) => a + b) / v.length;

double _sdMuestral(List<double> v) {
  if (v.length < 2) return 0;
  final m = _media(v);
  final sumaCuadrados = v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b);
  return math.sqrt(sumaCuadrados / (v.length - 1));
}
