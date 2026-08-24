import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../state/workspace_state.dart';
import '../../theme/coffea_theme.dart';
import '../common/sin_ajustar_view.dart';

/// Pantalla 4 -- "Estadística · prueba t": para una variable y un día de
/// muestreo, corre la prueba t de Welch (-M vs +M) contra el backend y
/// muestra el resultado en una tarjeta oscura, con una barra visual que
/// ubica el valor p frente al umbral 0.05 (igual espíritu que
/// barra_valor_p en la app Streamlit).
class EstadisticaScreen extends ConsumerStatefulWidget {
  const EstadisticaScreen({super.key});

  @override
  ConsumerState<EstadisticaScreen> createState() => _EstadisticaScreenState();
}

class _EstadisticaScreenState extends ConsumerState<EstadisticaScreen> {
  String? _variable;
  int? _dia;
  String? _tokenSincronizado;

  Future<TTestResultado>? _futuro;
  String? _futuroKey;

  void _sincronizar(WorkspaceData data) {
    final variables = data.dataset.variables.where(kOrdenVariables.contains).toList()
      ..sort((a, b) => kOrdenVariables.indexOf(a).compareTo(kOrdenVariables.indexOf(b)));
    final dias = data.dataset.datos.map((r) => r.dat).toSet().toList()..sort();
    final token = '${data.dataset.fuente}|${data.dataset.datos.length}';
    if (token == _tokenSincronizado) return;
    _tokenSincronizado = token;
    _variable = variables.contains(_variable) ? _variable : (variables.isEmpty ? null : variables.first);
    _dia = dias.contains(_dia) ? _dia : (dias.isEmpty ? null : dias.last);
  }

  void _asegurarFuturo(WorkspaceData data) {
    if (_variable == null || _dia == null) return;
    final key = '$_variable|$_dia|${data.dataset.datos.length}';
    if (key == _futuroKey) return;
    _futuroKey = key;
    final api = ref.read(apiClientProvider);
    _futuro = api.ttest(datos: data.dataset.datos, variable: _variable!, dia: _dia!);
  }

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
              return SinAjustarView(
                icono: Icons.bar_chart_rounded,
                titulo: 'Aún no se ha ajustado ningún modelo',
                mensaje: 'Ve a Datos y configuración para elegir variables y modelos, y ejecutar el ajuste.',
                onIrADatos: () => ref.read(tabIndexProvider.notifier).state = 1,
              );
            }
            _sincronizar(data);
            if (_variable == null || _dia == null) {
              return Center(
                child: Text('No hay suficientes datos para la prueba t.', style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint)),
              );
            }
            _asegurarFuturo(data);
            final dias = data.dataset.datos.map((r) => r.dat).toSet().toList()..sort();
            final variables = data.dataset.variables.where(kOrdenVariables.contains).toList()
              ..sort((a, b) => kOrdenVariables.indexOf(a).compareTo(kOrdenVariables.indexOf(b)));

            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              children: [
                Text('Control vs. micorriza', style: CoffeaTextStyles.serif(fontSize: 27, letterSpacing: -0.3)),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('DÍA DE MUESTREO', style: CoffeaTextStyles.eyebrow()),
                    _SelectorVariable(
                      variables: variables,
                      seleccionada: _variable!,
                      onCambiar: (v) => setState(() {
                        _variable = v;
                        _futuroKey = null;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                _SelectorDia(
                  dias: dias,
                  seleccionado: _dia!,
                  onCambiar: (d) => setState(() {
                    _dia = d;
                    _futuroKey = null;
                  }),
                ),
                const SizedBox(height: 22),
                FutureBuilder<TTestResultado>(
                  future: _futuro,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 60),
                        child: Center(child: CircularProgressIndicator(color: CoffeaColors.terracota)),
                      );
                    }
                    if (snapshot.hasError) {
                      final err = snapshot.error;
                      return _TarjetaError(
                        mensaje: err is ApiException ? err.message : 'No se pudo calcular la prueba t para $_variable en el día $_dia.',
                      );
                    }
                    return _TarjetaResultado(resultado: snapshot.data!, variable: _variable!, dia: _dia!);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SelectorVariable extends StatelessWidget {
  final List<String> variables;
  final String seleccionada;
  final ValueChanged<String> onCambiar;
  const _SelectorVariable({required this.variables, required this.seleccionada, required this.onCambiar});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: seleccionada,
      onSelected: onCambiar,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (context) => [
        for (final v in variables)
          PopupMenuItem(value: v, child: Text(nombreVariable[v] ?? v, style: CoffeaTextStyles.sans(fontSize: 13))),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(nombreVariable[seleccionada] ?? seleccionada, style: CoffeaTextStyles.sans(fontSize: 10.5, fontWeight: FontWeight.w500, color: CoffeaColors.inkMuted)),
          const Icon(Icons.expand_more_rounded, size: 15, color: CoffeaColors.inkSubtle),
        ],
      ),
    );
  }
}

class _SelectorDia extends StatelessWidget {
  final List<int> dias;
  final int seleccionado;
  final ValueChanged<int> onCambiar;
  const _SelectorDia({required this.dias, required this.seleccionado, required this.onCambiar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: CoffeaColors.espresso.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          for (final d in dias)
            Expanded(
              child: InkWell(
                onTap: () => onCambiar(d),
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: d == seleccionado ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: d == seleccionado ? [const BoxShadow(color: Color(0x1A221A16), blurRadius: 3, offset: Offset(0, 1))] : null,
                  ),
                  child: Text(
                    '$d',
                    style: CoffeaTextStyles.sans(
                      fontSize: 11.5,
                      fontWeight: d == seleccionado ? FontWeight.w600 : FontWeight.w500,
                      color: d == seleccionado ? CoffeaColors.espresso : CoffeaColors.inkFaint,
                      tabularNums: true,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TarjetaError extends StatelessWidget {
  final String mensaje;
  const _TarjetaError({required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: CoffeaColors.border)),
      child: Text(mensaje, style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.inkMuted)),
    );
  }
}

class _TarjetaResultado extends StatelessWidget {
  final TTestResultado resultado;
  final String variable;
  final int dia;
  const _TarjetaResultado({required this.resultado, required this.variable, required this.dia});

  @override
  Widget build(BuildContext context) {
    final unidad = unidades[variable] ?? '';
    final colorEstado = resultado.significativo ? const Color(0xFF7FA97F) : CoffeaColors.amberBg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: CoffeaColors.espresso,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0x59221A16), blurRadius: 34, offset: Offset(0, 16))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: colorEstado, shape: BoxShape.circle)),
                  const SizedBox(width: 8),
                  Text(
                    resultado.significativo ? 'DIFERENCIA SIGNIFICATIVA' : 'DIFERENCIA NO SIGNIFICATIVA',
                    style: CoffeaTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w600, color: colorEstado, letterSpacing: 0.6),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    resultado.p.toStringAsFixed(4),
                    style: CoffeaTextStyles.serif(fontSize: 52, color: CoffeaColors.hueso, letterSpacing: -0.6, height: 0.85),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('valor p', style: CoffeaTextStyles.serif(fontSize: 15, color: Colors.white.withValues(alpha: 0.55))),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _BarraValorP(p: resultado.p, significativo: resultado.significativo),
              const SizedBox(height: 18),
              Container(height: 1, color: Colors.white.withValues(alpha: 0.14)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _statOscuro('Estadístico t', resultado.t.toStringAsFixed(3))),
                  Expanded(child: _statOscuro('n por grupo', '${resultado.nControl} vs ${resultado.nTratado}')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: CoffeaColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                resultado.significativo
                    ? 'Diferencia estadísticamente significativa entre −M y +M (p = ${resultado.p.toStringAsFixed(4)} < 0.05).'
                    : 'Diferencia no significativa entre −M y +M en este día (p = ${resultado.p.toStringAsFixed(4)} ≥ 0.05).',
                style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.espresso),
              ),
              const SizedBox(height: 8),
              Text(
                '−M: ${resultado.mediaControl.toStringAsFixed(2)} ± ${resultado.sdControl.toStringAsFixed(2)} $unidad (n=${resultado.nControl}) · '
                '+M: ${resultado.mediaTratado.toStringAsFixed(2)} ± ${resultado.sdTratado.toStringAsFixed(2)} $unidad (n=${resultado.nTratado}). '
                'Prueba t de Welch (dos muestras independientes).',
                style: CoffeaTextStyles.sans(fontSize: 11, color: CoffeaColors.inkFaint),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statOscuro(String etiqueta, String valor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(etiqueta.toUpperCase(), style: CoffeaTextStyles.sans(fontSize: 8.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.45), letterSpacing: 0.6)),
        const SizedBox(height: 4),
        Text(valor, style: CoffeaTextStyles.sans(fontSize: 15, fontWeight: FontWeight.w600, color: CoffeaColors.hueso, tabularNums: true)),
      ],
    );
  }
}

/// Mini barra que ubica el valor p frente al umbral 0.05 -- solo visual, no
/// reemplaza el número. Espejo de barra_valor_p en app.py.
class _BarraValorP extends StatelessWidget {
  final double p;
  final bool significativo;
  const _BarraValorP({required this.p, required this.significativo});

  static const _escalaMax = 0.15;

  @override
  Widget build(BuildContext context) {
    final posFrac = (p / _escalaMax).clamp(0.0, 1.0);
    final umbralFrac = 0.05 / _escalaMax;
    final color = significativo ? const Color(0xFF7FA97F) : const Color(0xFFC9922E);

    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      return SizedBox(
        height: 22,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 9,
              left: 0,
              right: 0,
              child: Container(height: 3, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(2))),
            ),
            Positioned(top: 4, left: w * umbralFrac - 0.5, child: Container(width: 1, height: 13, color: Colors.white.withValues(alpha: 0.45))),
            Positioned(
              top: 4,
              left: (w * posFrac - 6).clamp(0, w - 12),
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color, border: Border.all(color: CoffeaColors.espresso, width: 2)),
              ),
            ),
          ],
        ),
      );
    });
  }
}
