import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../state/workspace_state.dart';
import '../../theme/coffea_theme.dart';
import '../../util/ajustes.dart';
import '../common/sin_ajustar_view.dart';

class _DatosConclusiones {
  final Map<String, TTestResultado?> ttestPorVariable;
  final List<String> sugerencias;
  const _DatosConclusiones({required this.ttestPorVariable, required this.sugerencias});
}

/// "Discusión y conclusiones": para cada variable, mejor modelo por grupo,
/// diferencia % al día final (evaluada con la curva ajustada de +M) y si la
/// prueba t la confirma como significativa -- más conclusiones y sugerencias
/// generales. Espejo de la sección homónima en app.py.
class ConclusionesScreen extends ConsumerStatefulWidget {
  const ConclusionesScreen({super.key});

  @override
  ConsumerState<ConclusionesScreen> createState() => _ConclusionesScreenState();
}

class _ConclusionesScreenState extends ConsumerState<ConclusionesScreen> {
  Future<_DatosConclusiones>? _futuro;
  String? _tokenCargado;

  Future<_DatosConclusiones> _cargar(WorkspaceData data) async {
    final api = ref.read(apiClientProvider);
    final variables = data.mejoresPorVariable.map((m) => m.variable).toList();
    final diasDisponibles = data.dataset.datos.map((r) => r.dat).toSet().toList()..sort();
    final diaFinal = diasDisponibles.isEmpty ? 0 : diasDisponibles.last;

    final resultados = await Future.wait(variables.map((v) async {
      try {
        return MapEntry(v, await api.ttest(datos: data.dataset.datos, variable: v, dia: diaFinal));
      } catch (_) {
        return MapEntry(v, null);
      }
    }));
    final sugerencias = await api.sugerencias(fuente: data.dataset.fuente);
    return _DatosConclusiones(ttestPorVariable: Map.fromEntries(resultados), sugerencias: sugerencias);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(workspaceControllerProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator(color: CoffeaColors.terracota)),
      error: (err, _) => Center(
        child: Text(err is ApiException ? err.message : 'No se pudo cargar el workspace.', style: CoffeaTextStyles.sans(color: CoffeaColors.inkMuted)),
      ),
      data: (data) {
        if (!data.ajustado) {
          return SinAjustarView(
            icono: Icons.article_outlined,
            titulo: 'Aún no se ha ajustado ningún modelo',
            mensaje: 'Ve a Datos y configuración para elegir variables y modelos, y ejecutar el ajuste.',
            onIrADatos: () => ref.read(tabIndexProvider.notifier).state = 1,
          );
        }
        final token = '${data.dataset.fuente}|${data.dataset.datos.length}|${data.ultimoAjuste.hashCode}';
        if (token != _tokenCargado) {
          _tokenCargado = token;
          _futuro = _cargar(data);
        }
        return FutureBuilder<_DatosConclusiones>(
          future: _futuro,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: CoffeaColors.terracota));
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('No se pudieron cargar las conclusiones: ${snapshot.error}', textAlign: TextAlign.center, style: CoffeaTextStyles.sans(color: CoffeaColors.inkMuted)),
                ),
              );
            }
            return _Contenido(data: data, extra: snapshot.data!);
          },
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  final WorkspaceData data;
  final _DatosConclusiones extra;
  const _Contenido({required this.data, required this.extra});

  @override
  Widget build(BuildContext context) {
    final diasDisponibles = data.dataset.datos.map((r) => r.dat).toSet().toList()..sort();
    final diaFinal = diasDisponibles.isEmpty ? 0 : diasDisponibles.last;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        Text('Interpretación de los resultados', style: CoffeaTextStyles.serif(fontSize: 24, letterSpacing: -0.3)),
        const SizedBox(height: 16),
        for (final m in data.mejoresPorVariable) _TarjetaVariable(variable: m.variable, diaFinal: diaFinal, resultados: data.ultimoAjuste!, ttest: extra.ttestPorVariable[m.variable]),
        const SizedBox(height: 4),
        _TarjetaEstatica(
          eyebrow: 'CONCLUSIONES',
          items: const [
            'Los tres modelos se ajustan razonablemente, pero conviene comparar R² y RMSE por variable antes de elegir el definitivo, en vez de asumir que uno domina siempre.',
            'La elección final entre Logístico y Gompertz debe basarse en cuál describe mejor el patrón biológico observado, no solo en R²/RMSE.',
            'El grupo +M muestra consistentemente valores más altos que −M, lo que apoyaría la hipótesis de que la inoculación con HMA favorece el crecimiento.',
          ],
          numerada: true,
        ),
        const SizedBox(height: 14),
        _TarjetaEstatica(eyebrow: 'SUGERENCIAS', items: extra.sugerencias, numerada: false),
      ],
    );
  }
}

class _TarjetaVariable extends StatelessWidget {
  final String variable;
  final int diaFinal;
  final List<AjusteResultado> resultados;
  final TTestResultado? ttest;
  const _TarjetaVariable({required this.variable, required this.diaFinal, required this.resultados, required this.ttest});

  @override
  Widget build(BuildContext context) {
    final mejorControl = mejorResultado(resultados, variable, '-M');
    final mejorTratado = mejorResultado(resultados, variable, '+M');

    final lineas = <String>[];
    if (mejorControl != null) {
      lineas.add('Grupo −M: mejor ajuste con ${mejorControl.modelo} (R² = ${mejorControl.r2!.toStringAsFixed(3)}).');
    } else {
      lineas.add('Grupo −M: no hay suficientes días de datos para ajustar una curva.');
    }
    if (mejorTratado != null) {
      lineas.add('Grupo +M: mejor ajuste con ${mejorTratado.modelo} (R² = ${mejorTratado.r2!.toStringAsFixed(3)}).');
    } else {
      lineas.add('Grupo +M: no hay suficientes días de datos para ajustar una curva.');
    }

    if (mejorTratado != null && mejorControl != null && mejorTratado.curva.isNotEmpty && mejorControl.curva.isNotEmpty) {
      final valorControl = mejorControl.curva.last.y;
      final valorTratado = mejorTratado.curva.last.y;
      if (valorControl > 0) {
        final diffPct = (valorTratado - valorControl) / valorControl * 100;
        final unidad = unidades[variable] ?? '';
        lineas.add(
          'Con el modelo ${mejorTratado.modelo}, al día $diaFinal la ${(nombreVariable[variable] ?? variable).toLowerCase()} estimada es '
          '${valorControl.toStringAsFixed(2)} $unidad (−M) frente a ${valorTratado.toStringAsFixed(2)} $unidad (+M) — '
          'diferencia de ${diffPct >= 0 ? '+' : ''}${diffPct.toStringAsFixed(1)}%.',
        );
      }
    }

    if (ttest != null) {
      lineas.add(
        'La prueba t (día final) ${ttest!.significativo ? 'confirma' : 'no confirma'} que la diferencia sea estadísticamente '
        'significativa (p = ${ttest!.p.toStringAsFixed(4)}).',
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: CoffeaColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nombreVariable[variable] ?? variable, style: CoffeaTextStyles.eyebrow(color: CoffeaColors.terracota)),
          const SizedBox(height: 8),
          for (final linea in lineas)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text('•  $linea', style: CoffeaTextStyles.sans(fontSize: 12, color: CoffeaColors.espresso, letterSpacing: 0)),
            ),
        ],
      ),
    );
  }
}

class _TarjetaEstatica extends StatelessWidget {
  final String eyebrow;
  final List<String> items;
  final bool numerada;
  const _TarjetaEstatica({required this.eyebrow, required this.items, required this.numerada});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: CoffeaColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow, style: CoffeaTextStyles.eyebrow()),
          const SizedBox(height: 10),
          for (int i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                numerada ? '${i + 1}. ${items[i]}' : '•  ${items[i]}',
                style: CoffeaTextStyles.sans(fontSize: 12, color: CoffeaColors.espresso),
              ),
            ),
        ],
      ),
    );
  }
}
