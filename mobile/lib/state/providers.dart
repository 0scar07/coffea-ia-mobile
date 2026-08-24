import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api_client.dart';
import '../data/models.dart';
import 'home_state.dart';

const kTodasLasVariables = ['altura', 'biomasa', 'area_foliar', 'hojas', 'diametro'];
const kOrdenVariables = ['altura', 'biomasa', 'area_foliar', 'hojas'];

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final homeControllerProvider = AsyncNotifierProvider<HomeController, HomeData>(HomeController.new);

class HomeController extends AsyncNotifier<HomeData> {
  @override
  Future<HomeData> build() => _cargar();

  Future<void> recargar() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_cargar);
  }

  Future<HomeData> _cargar() async {
    final api = ref.read(apiClientProvider);

    final dataset = await api.datosRealesDefault();
    final variablesDisponibles = kOrdenVariables.where(dataset.variables.contains).toList();

    if (variablesDisponibles.isEmpty) {
      throw const ApiException('El dataset no tiene ninguna de las variables esperadas.');
    }

    final fit = await api.ajustar(datos: dataset.datos, variables: variablesDisponibles);

    final mejores = <MejorAjusteVariable>[];
    for (final variable in variablesDisponibles) {
      final candidatos = fit.resultados.where((r) => r.variable == variable && r.esOk && r.r2 != null).toList();
      if (candidatos.isEmpty) continue;
      candidatos.sort((a, b) => b.r2!.compareTo(a.r2!));
      final mejor = candidatos.first;
      mejores.add(MejorAjusteVariable(variable: variable, grupo: mejor.grupo, modelo: mejor.modelo, r2: mejor.r2!));
    }

    final diasDisponibles = dataset.datos.map((r) => r.dat).toSet().toList()..sort();
    final diaFinal = diasDisponibles.isEmpty ? 0 : diasDisponibles.last;

    final hallazgo = await _calcularHallazgo(api, dataset, variablesDisponibles, diaFinal);

    final variablesFaltantes = kTodasLasVariables.where((v) => !dataset.variables.contains(v)).toList();

    return HomeData(
      dataset: dataset,
      fit: fit.resultados,
      mejoresPorVariable: mejores,
      hallazgo: hallazgo,
      variablesFaltantes: variablesFaltantes,
      diasCount: diasDisponibles.length,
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
