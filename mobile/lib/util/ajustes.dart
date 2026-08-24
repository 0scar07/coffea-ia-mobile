import '../data/models.dart';

/// Mejor resultado (mayor R²) entre los ajustes "ok" de una variable/grupo
/// dados. null si ninguno de los 3 modelos pudo ajustarse.
AjusteResultado? mejorResultado(List<AjusteResultado> resultados, String variable, String grupo) {
  AjusteResultado? mejor;
  for (final r in resultados) {
    if (r.variable != variable || r.grupo != grupo || !r.esOk || r.r2 == null) continue;
    if (mejor == null || r.r2! > mejor.r2!) mejor = r;
  }
  return mejor;
}

AjusteResultado? buscarResultado(List<AjusteResultado> resultados, String variable, String grupo, String modelo) {
  for (final r in resultados) {
    if (r.variable == variable && r.grupo == grupo && r.modelo == modelo) return r;
  }
  return null;
}
