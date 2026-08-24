import '../data/models.dart';

const kTodasLasVariables = ['altura', 'biomasa', 'area_foliar', 'hojas', 'diametro'];
const kOrdenVariables = ['altura', 'biomasa', 'area_foliar', 'hojas', 'diametro'];
const kTodosLosModelos = ['Exponencial', 'Logístico', 'Gompertz'];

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

/// Estado global equivalente a st.session_state en la app Streamlit: el
/// dataset activo y la ultima configuracion/resultado de ajuste, compartido
/// entre Inicio (solo lectura) y Datos y configuración (panel de control).
class WorkspaceData {
  final DatasetResponse dataset;
  final List<String> variablesDisponibles;
  final Set<String> variablesSeleccionadas;
  final List<String> modelosSeleccionados;

  /// null = todavía no se ha ejecutado ningún ajuste sobre la configuración actual.
  final List<AjusteResultado>? ultimoAjuste;
  final Hallazgo? hallazgo;
  final List<MejorAjusteVariable> mejoresPorVariable;

  bool get ajustado => ultimoAjuste != null;

  const WorkspaceData({
    required this.dataset,
    required this.variablesDisponibles,
    required this.variablesSeleccionadas,
    required this.modelosSeleccionados,
    required this.ultimoAjuste,
    required this.hallazgo,
    required this.mejoresPorVariable,
  });

  WorkspaceData copyWith({
    DatasetResponse? dataset,
    List<String>? variablesDisponibles,
    Set<String>? variablesSeleccionadas,
    List<String>? modelosSeleccionados,
    List<AjusteResultado>? ultimoAjuste,
    bool clearAjuste = false,
    Hallazgo? hallazgo,
    bool clearHallazgo = false,
    List<MejorAjusteVariable>? mejoresPorVariable,
  }) {
    return WorkspaceData(
      dataset: dataset ?? this.dataset,
      variablesDisponibles: variablesDisponibles ?? this.variablesDisponibles,
      variablesSeleccionadas: variablesSeleccionadas ?? this.variablesSeleccionadas,
      modelosSeleccionados: modelosSeleccionados ?? this.modelosSeleccionados,
      ultimoAjuste: clearAjuste ? null : (ultimoAjuste ?? this.ultimoAjuste),
      hallazgo: clearHallazgo ? null : (hallazgo ?? this.hallazgo),
      mejoresPorVariable: mejoresPorVariable ?? (clearAjuste ? const [] : this.mejoresPorVariable),
    );
  }
}
