import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api_client.dart';
import '../data/models.dart';
import 'workspace_state.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

/// Índice del tab activo en el shell de navegación -- vive fuera de NavShell
/// para que otras pantallas (p.ej. el CTA de "Ir a Ajustar modelos" en
/// Inicio) puedan cambiar de pestaña.
final tabIndexProvider = StateProvider<int>((ref) => 0);

final workspaceControllerProvider = AsyncNotifierProvider<WorkspaceController, WorkspaceData>(WorkspaceController.new);

class WorkspaceController extends AsyncNotifier<WorkspaceData> {
  @override
  Future<WorkspaceData> build() async {
    final api = ref.read(apiClientProvider);
    final dataset = await api.datosRealesDefault();
    final variablesDisponibles = kOrdenVariables.where(dataset.variables.contains).toList();

    // Primer arranque: se ajusta automaticamente con todo lo disponible para
    // que el dashboard de Inicio no arranque vacio. Cambios posteriores de
    // fuente/variables/modelos SI requieren presionar "Ejecutar ajuste" de
    // nuevo antes de reflejarse (igual que ajustado=False en la app Streamlit
    // tras cambiar la fuente de datos).
    return _ajustarYActualizar(
      api: api,
      dataset: dataset,
      variablesDisponibles: variablesDisponibles,
      variables: variablesDisponibles,
      modelos: kTodosLosModelos,
    );
  }

  Future<void> recargar() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  // Las acciones de abajo (cambiar fuente, subir archivo, ejecutar ajuste) NO
  // pasan por AsyncLoading/AsyncError a nivel del provider: si fallan (p.ej. un
  // Excel mal formado), el workspace actual debe seguir intacto -- el error se
  // relanza para que la pantalla que llamó lo muestre inline (snackbar/banner)
  // sin tirar todo el dashboard a la pantalla de error genérica.

  Future<void> usarDatosReales() async {
    final actual = state.requireValue;
    final api = ref.read(apiClientProvider);
    final dataset = await api.datosRealesDefault();
    state = AsyncData(_resetTrasNuevoDataset(actual, dataset));
  }

  Future<void> usarDatosSimulados() async {
    final actual = state.requireValue;
    final api = ref.read(apiClientProvider);
    final dataset = await api.datosSimulados();
    state = AsyncData(_resetTrasNuevoDataset(actual, dataset));
  }

  Future<void> subirArchivo({required List<int> bytes, required String nombreArchivo}) async {
    final actual = state.requireValue;
    final api = ref.read(apiClientProvider);
    final dataset = await api.subirDatosReales(bytes: bytes, nombreArchivo: nombreArchivo);
    state = AsyncData(_resetTrasNuevoDataset(actual, dataset));
  }

  WorkspaceData _resetTrasNuevoDataset(WorkspaceData? actual, DatasetResponse dataset) {
    final variablesDisponibles = kOrdenVariables.where(dataset.variables.contains).toList();
    final variablesSeleccionadas = variablesDisponibles.toSet();
    final modelosSeleccionados = actual?.modelosSeleccionados ?? kTodosLosModelos;
    return WorkspaceData(
      dataset: dataset,
      variablesDisponibles: variablesDisponibles,
      variablesSeleccionadas: variablesSeleccionadas,
      modelosSeleccionados: modelosSeleccionados,
      ultimoAjuste: null,
      hallazgo: null,
      mejoresPorVariable: const [],
    );
  }

  /// Corre /fit + el calculo del hallazgo principal para la seleccion dada,
  /// y deja el resultado como el estado activo del workspace.
  Future<void> ejecutarAjuste({required List<String> variables, required List<String> modelos}) async {
    if (variables.isEmpty || modelos.isEmpty) {
      throw const ApiException('Selecciona al menos una variable y un modelo antes de ajustar.');
    }
    final actual = state.requireValue;
    final api = ref.read(apiClientProvider);
    final nuevo = await _ajustarYActualizar(
      api: api,
      dataset: actual.dataset,
      variablesDisponibles: actual.variablesDisponibles,
      variables: variables,
      modelos: modelos,
    );
    state = AsyncData(nuevo);
  }

  Future<WorkspaceData> _ajustarYActualizar({
    required ApiClient api,
    required DatasetResponse dataset,
    required List<String> variablesDisponibles,
    required List<String> variables,
    required List<String> modelos,
  }) async {
    final fit = await api.ajustar(datos: dataset.datos, variables: variables, modelos: modelos);

    final mejores = <MejorAjusteVariable>[];
    for (final variable in variables) {
      final candidatos = fit.resultados.where((r) => r.variable == variable && r.esOk && r.r2 != null).toList();
      if (candidatos.isEmpty) continue;
      candidatos.sort((a, b) => b.r2!.compareTo(a.r2!));
      final mejor = candidatos.first;
      mejores.add(MejorAjusteVariable(variable: variable, grupo: mejor.grupo, modelo: mejor.modelo, r2: mejor.r2!));
    }

    final diasDisponibles = dataset.datos.map((r) => r.dat).toSet().toList()..sort();
    final diaFinal = diasDisponibles.isEmpty ? 0 : diasDisponibles.last;
    final hallazgo = await _calcularHallazgo(api, dataset, variables, diaFinal);

    return WorkspaceData(
      dataset: dataset,
      variablesDisponibles: variablesDisponibles,
      variablesSeleccionadas: variables.toSet(),
      modelosSeleccionados: modelos,
      ultimoAjuste: fit.resultados,
      hallazgo: hallazgo,
      mejoresPorVariable: mejores,
    );
  }

  Future<Hallazgo?> _calcularHallazgo(
    ApiClient api,
    DatasetResponse dataset,
    List<String> variables,
    int diaFinal,
  ) async {
    final candidatos = <Hallazgo>[];
    for (final variable in variables) {
      final controlVals =
          dataset.datos.where((r) => r.variable == variable && r.grupo == '-M' && r.dat == diaFinal).toList();
      final tratadoVals =
          dataset.datos.where((r) => r.variable == variable && r.grupo == '+M' && r.dat == diaFinal).toList();
      if (controlVals.length < 2 || tratadoVals.length < 2) continue;

      final mediaControl = controlVals.map((r) => r.valor).reduce((a, b) => a + b) / controlVals.length;
      final mediaTratado = tratadoVals.map((r) => r.valor).reduce((a, b) => a + b) / tratadoVals.length;
      if (mediaControl == 0) continue;
      final pct = (mediaTratado - mediaControl) / mediaControl * 100;

      try {
        final t = await api.ttest(datos: dataset.datos, variable: variable, dia: diaFinal);
        candidatos.add(Hallazgo(
          variable: variable,
          diaFinal: diaFinal,
          pctDiferencia: pct,
          p: t.p,
          significativo: t.significativo,
          nReplicas: t.nTratado,
        ));
      } catch (_) {
        // Sin suficientes réplicas para la prueba t en este día -- se omite
        // esta variable como candidata a hallazgo principal, no se inventa un p-valor.
      }
    }

    if (candidatos.isEmpty) return null;
    final significativos = candidatos.where((h) => h.significativo).toList();
    final pool = significativos.isNotEmpty ? significativos : candidatos;
    pool.sort((a, b) => b.pctDiferencia.abs().compareTo(a.pctDiferencia.abs()));
    return pool.first;
  }
}
