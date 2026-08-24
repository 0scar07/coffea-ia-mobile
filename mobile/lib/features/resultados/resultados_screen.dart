import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../state/workspace_state.dart';
import '../../theme/coffea_theme.dart';
import '../../util/estadisticas.dart';
import 'curva_chart.dart';

/// Pantalla 3 -- "Resultados de ajuste": para la variable seleccionada,
/// muestra la curva ajustada del mejor modelo (+M vs -M, con banda IC 95% y
/// puntos observados media±DE) y la tabla comparativa de los 3 modelos.
class ResultadosScreen extends ConsumerStatefulWidget {
  const ResultadosScreen({super.key});

  @override
  ConsumerState<ResultadosScreen> createState() => _ResultadosScreenState();
}

class _ResultadosScreenState extends ConsumerState<ResultadosScreen> {
  String? _variableSeleccionada;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(workspaceControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: CoffeaColors.terracota)),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                err is ApiException ? err.message : 'No se pudo cargar el workspace.',
                style: CoffeaTextStyles.sans(color: CoffeaColors.inkMuted),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (data) {
            if (!data.ajustado) {
              return _SinAjustarView(onIrADatos: () => ref.read(tabIndexProvider.notifier).state = 1);
            }
            final variables = data.mejoresPorVariable.map((m) => m.variable).toList();
            if (variables.isEmpty) {
              return Center(
                child: Text('Ningún modelo pudo ajustarse con la configuración actual.',
                    style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint), textAlign: TextAlign.center),
              );
            }
            if (_variableSeleccionada == null || !variables.contains(_variableSeleccionada)) {
              _variableSeleccionada = variables.first;
            }
            return _ResultadosView(
              data: data,
              variables: variables,
              variableSeleccionada: _variableSeleccionada!,
              onSeleccionar: (v) => setState(() => _variableSeleccionada = v),
            );
          },
        ),
      ),
    );
  }
}

class _SinAjustarView extends StatelessWidget {
  final VoidCallback onIrADatos;
  const _SinAjustarView({required this.onIrADatos});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.show_chart_rounded, size: 34, color: CoffeaColors.piedra),
            const SizedBox(height: 14),
            Text('Aún no se ha ajustado ningún modelo', textAlign: TextAlign.center, style: CoffeaTextStyles.serif(fontSize: 19)),
            const SizedBox(height: 8),
            Text(
              'Ve a Datos y configuración para elegir variables y modelos, y ejecutar el ajuste.',
              textAlign: TextAlign.center,
              style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.inkFaint),
            ),
            const SizedBox(height: 18),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: CoffeaColors.terracota),
              onPressed: onIrADatos,
              child: const Text('Ir a Datos y configuración'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultadosView extends StatelessWidget {
  final WorkspaceData data;
  final List<String> variables;
  final String variableSeleccionada;
  final ValueChanged<String> onSeleccionar;

  const _ResultadosView({
    required this.data,
    required this.variables,
    required this.variableSeleccionada,
    required this.onSeleccionar,
  });

  AjusteResultado? _resultado(String variable, String grupo, String modelo) {
    for (final r in data.ultimoAjuste!) {
      if (r.variable == variable && r.grupo == grupo && r.modelo == modelo) return r;
    }
    return null;
  }

  /// Mejor modelo para +M (o -M si +M no tiene ningún ajuste válido) de la
  /// variable dada, por R² más alto entre los "ok".
  String? _mejorModeloTratado(String variable) {
    AjusteResultado? mejor;
    for (final grupo in ['+M', '-M']) {
      for (final modelo in kTodosLosModelos) {
        final r = _resultado(variable, grupo, modelo);
        if (r == null || !r.esOk || r.r2 == null) continue;
        if (mejor == null || r.r2! > mejor.r2!) mejor = r;
      }
      if (mejor != null) break; // prioriza +M: si ya encontró algo ahí, no sigue a -M
    }
    return mejor?.modelo;
  }

  @override
  Widget build(BuildContext context) {
    final modelo = _mejorModeloTratado(variableSeleccionada);

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('Ajuste de curvas', style: CoffeaTextStyles.serif(fontSize: 27, letterSpacing: -0.3)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 34,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            itemCount: variables.length,
            separatorBuilder: (_, __) => const SizedBox(width: 7),
            itemBuilder: (context, i) {
              final v = variables[i];
              final activa = v == variableSeleccionada;
              return _Chip(texto: nombreVariable[v] ?? v, activa: activa, onTap: () => onSeleccionar(v));
            },
          ),
        ),
        const SizedBox(height: 16),
        if (modelo == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text('Ningún modelo pudo ajustarse para esta variable con la configuración actual.',
                style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint)),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _TarjetaVariable(variable: variableSeleccionada, modelo: modelo, resultadoDe: _resultado),
          ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              for (final m in data.mejoresPorVariable)
                if (m.variable != variableSeleccionada)
                  _FilaVariableColapsada(
                    nombre: nombreVariable[m.variable] ?? m.variable,
                    r2: m.r2,
                    onTap: () => onSeleccionar(m.variable),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String texto;
  final bool activa;
  final VoidCallback onTap;
  const _Chip({required this.texto, required this.activa, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: activa ? CoffeaColors.espresso : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: activa ? null : Border.all(color: CoffeaColors.espresso.withValues(alpha: 0.13)),
        ),
        alignment: Alignment.center,
        child: Text(
          texto,
          style: CoffeaTextStyles.sans(
            fontSize: 11,
            fontWeight: activa ? FontWeight.w600 : FontWeight.w500,
            color: activa ? CoffeaColors.hueso : CoffeaColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _TarjetaVariable extends StatelessWidget {
  final String variable;
  final String modelo;
  final AjusteResultado? Function(String variable, String grupo, String modelo) resultadoDe;

  const _TarjetaVariable({required this.variable, required this.modelo, required this.resultadoDe});

  @override
  Widget build(BuildContext context) {
    final destacado = resultadoDe(variable, '+M', modelo) ?? resultadoDe(variable, '-M', modelo);
    final grupoDestacado = resultadoDe(variable, '+M', modelo) != null ? '+M' : '-M';

    return Consumer(builder: (context, ref, _) {
      final workspace = ref.watch(workspaceControllerProvider).value!;
      final curvaControl = resultadoDe(variable, '-M', modelo)?.curva ?? const <CurvaPunto>[];
      final curvaTratado = resultadoDe(variable, '+M', modelo)?.curva ?? const <CurvaPunto>[];
      final puntosControl = mediaSdPorDia(workspace.dataset.datos, variable, '-M');
      final puntosTratado = mediaSdPorDia(workspace.dataset.datos, variable, '+M');

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: CoffeaColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${(nombreVariable[variable] ?? variable).toUpperCase()} · MODELO ${modelo.toUpperCase()}',
                            style: CoffeaTextStyles.eyebrow()),
                        const SizedBox(height: 4),
                        Text(
                          destacado?.r2 != null ? destacado!.r2!.toStringAsFixed(3) : '—',
                          style: CoffeaTextStyles.serif(fontSize: 40, letterSpacing: -0.5),
                        ),
                        Text('R² · $grupoDestacado, el mejor de los tres modelos',
                            style: CoffeaTextStyles.sans(fontSize: 10.5, color: CoffeaColors.inkFaint)),
                      ],
                    ),
                  ),
                  if (destacado != null) _BadgeEstado(estado: destacado.estado),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CurvaChart(
                curvaControl: curvaControl,
                curvaTratado: curvaTratado,
                puntosControl: puntosControl,
                puntosTratado: puntosTratado,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(
                children: [
                  _leyenda(color: CoffeaColors.terracota, texto: '+M micorriza', relleno: true),
                  const SizedBox(width: 16),
                  _leyenda(color: CoffeaColors.piedra, texto: '-M control', relleno: false),
                  const Spacer(),
                  Text('IC 95%', style: CoffeaTextStyles.sans(fontSize: 10, color: CoffeaColors.inkSubtle)),
                ],
              ),
            ),
            const Divider(height: 1, color: CoffeaColors.border),
            _TablaModelos(variable: variable, grupo: grupoDestacado, resultadoDe: resultadoDe),
          ],
        ),
      );
    });
  }

  Widget _leyenda({required Color color, required String texto, required bool relleno}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: relleno ? color : Colors.white,
            border: Border.all(color: color, width: 1.6),
          ),
        ),
        const SizedBox(width: 6),
        Text(texto, style: CoffeaTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w500, color: CoffeaColors.inkMuted)),
      ],
    );
  }
}

class _BadgeEstado extends StatelessWidget {
  final String estado;
  const _BadgeEstado({required this.estado});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: EstadoAjusteColors.bg(estado), borderRadius: BorderRadius.circular(7)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 5, height: 5, decoration: BoxDecoration(color: EstadoAjusteColors.fg(estado), shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(EstadoAjusteColors.label(estado),
              style: CoffeaTextStyles.sans(fontSize: 9.5, fontWeight: FontWeight.w600, color: EstadoAjusteColors.fg(estado), letterSpacing: 0.3)),
        ],
      ),
    );
  }
}

class _TablaModelos extends StatelessWidget {
  final String variable;
  final String grupo;
  final AjusteResultado? Function(String variable, String grupo, String modelo) resultadoDe;
  const _TablaModelos({required this.variable, required this.grupo, required this.resultadoDe});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: Color(0xFFFCFAF7)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
            child: Row(
              children: [
                Expanded(child: Text('MODELO', style: CoffeaTextStyles.eyebrow())),
                SizedBox(width: 44, child: Text('R²', textAlign: TextAlign.right, style: CoffeaTextStyles.eyebrow())),
                SizedBox(width: 48, child: Text('RMSE', textAlign: TextAlign.right, style: CoffeaTextStyles.eyebrow())),
                SizedBox(width: 44, child: Text('MAE', textAlign: TextAlign.right, style: CoffeaTextStyles.eyebrow())),
              ],
            ),
          ),
          for (final modelo in kTodosLosModelos) _FilaModelo(resultado: resultadoDe(variable, grupo, modelo), modelo: modelo),
        ],
      ),
    );
  }
}

class _FilaModelo extends StatelessWidget {
  final AjusteResultado? resultado;
  final String modelo;
  const _FilaModelo({required this.resultado, required this.modelo});

  @override
  Widget build(BuildContext context) {
    final r = resultado;
    final sinDato = r == null;
    final estado = r?.estado;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: CoffeaColors.border))),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Text(modelo, style: CoffeaTextStyles.sans(fontSize: 11.5, fontWeight: FontWeight.w500, color: (sinDato || estado != 'ok') ? CoffeaColors.inkFaint : CoffeaColors.espresso)),
                if (estado != null && estado != 'ok') ...[
                  const SizedBox(width: 7),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: EstadoAjusteColors.bg(estado), borderRadius: BorderRadius.circular(5)),
                    child: Text(EstadoAjusteColors.label(estado),
                        style: CoffeaTextStyles.sans(fontSize: 7.5, fontWeight: FontWeight.w600, color: EstadoAjusteColors.fg(estado), letterSpacing: 0.3)),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 44, child: Text(r?.r2?.toStringAsFixed(3) ?? '—', textAlign: TextAlign.right, style: CoffeaTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, tabularNums: true))),
          SizedBox(width: 48, child: Text(r?.rmse?.toStringAsFixed(2) ?? '—', textAlign: TextAlign.right, style: CoffeaTextStyles.sans(fontSize: 11, color: CoffeaColors.inkMuted, tabularNums: true))),
          SizedBox(width: 44, child: Text(r?.mae?.toStringAsFixed(2) ?? '—', textAlign: TextAlign.right, style: CoffeaTextStyles.sans(fontSize: 11, color: CoffeaColors.inkMuted, tabularNums: true))),
        ],
      ),
    );
  }
}

class _FilaVariableColapsada extends StatelessWidget {
  final String nombre;
  final double r2;
  final VoidCallback onTap;
  const _FilaVariableColapsada({required this.nombre, required this.r2, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          decoration: BoxDecoration(color: CoffeaColors.espresso.withValues(alpha: 0.035), borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(child: Text(nombre, style: CoffeaTextStyles.serif(fontSize: 17))),
              Text(r2.toStringAsFixed(3), style: CoffeaTextStyles.sans(fontSize: 12, fontWeight: FontWeight.w600, tabularNums: true)),
              const SizedBox(width: 8),
              const Icon(Icons.expand_more_rounded, size: 18, color: CoffeaColors.inkSubtle),
            ],
          ),
        ),
      ),
    );
  }
}
