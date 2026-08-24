import '../data/models.dart';

/// Mejor combinación (grupo, modelo) para una variable, por R² más alto entre
/// los ajustes con estado "ok" -- nunca se elige entre insuficiente/no_convergio.
class MejorAjusteVariable {
  final String variable;
  final String grupo;
  final String modelo;
  final double r2;

  const MejorAjusteVariable({required this.variable, required this.grupo, required this.modelo, required this.r2});
}

/// El "hallazgo principal" del dashboard: la variable con mayor diferencia
/// porcentual (+M vs -M) en el último día de muestreo, priorizando variables
/// con diferencia estadísticamente significativa (p < 0.05).
class Hallazgo {
  final String variable;
  final int diaFinal;
  final double pctDiferencia;
  final double p;
  final bool significativo;
  final int nReplicas;

  const Hallazgo({
    required this.variable,
    required this.diaFinal,
    required this.pctDiferencia,
    required this.p,
    required this.significativo,
    required this.nReplicas,
  });
}

class HomeData {
  final DatasetResponse dataset;
  final List<AjusteResultado> fit;
  final List<MejorAjusteVariable> mejoresPorVariable;
  final Hallazgo? hallazgo;
  final List<String> variablesFaltantes;
  final int diasCount;

  const HomeData({
    required this.dataset,
    required this.fit,
    required this.mejoresPorVariable,
    required this.hallazgo,
    required this.variablesFaltantes,
    required this.diasCount,
  });
}
