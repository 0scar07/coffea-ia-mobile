import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../theme/coffea_theme.dart';
import '../../util/ajustes.dart';
import '../common/sin_ajustar_view.dart';
import 'residuo_chart.dart';

/// "Residuos": observado - predicho por réplica, para el modelo destacado de
/// la variable seleccionada, más una lectura heurística rápida (1a vs 2a
/// mitad de la serie) -- espejo de la sección homónima en app.py.
class ResiduosScreen extends ConsumerStatefulWidget {
  const ResiduosScreen({super.key});

  @override
  ConsumerState<ResiduosScreen> createState() => _ResiduosScreenState();
}

class _ResiduosScreenState extends ConsumerState<ResiduosScreen> {
  String? _variable;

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
            icono: Icons.scatter_plot_rounded,
            titulo: 'Aún no se ha ajustado ningún modelo',
            mensaje: 'Ve a Datos y configuración para elegir variables y modelos, y ejecutar el ajuste.',
            onIrADatos: () => ref.read(tabIndexProvider.notifier).state = 1,
          );
        }
        final variables = data.mejoresPorVariable.map((m) => m.variable).toList();
        if (variables.isEmpty) {
          return Center(child: Text('Ningún modelo pudo ajustarse.', style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint)));
        }
        _variable ??= variables.first;
        if (!variables.contains(_variable)) _variable = variables.first;

        // Mismo modelo "destacado" que en Resultados: el mejor para +M, o el
        // mejor para -M si +M no tiene ningún ajuste válido -- así ambas
        // series de residuos corresponden al mismo modelo.
        final modelo = mejorResultado(data.ultimoAjuste!, _variable!, '+M')?.modelo ??
            mejorResultado(data.ultimoAjuste!, _variable!, '-M')?.modelo;

        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text('Análisis de residuos', style: CoffeaTextStyles.serif(fontSize: 24, letterSpacing: -0.3)),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'residuo = observado − predicho, por réplica individual.',
                style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.inkFaint),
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
                  final activa = v == _variable;
                  return _Chip(texto: nombreVariable[v] ?? v, activa: activa, onTap: () => setState(() => _variable = v));
                },
              ),
            ),
            const SizedBox(height: 16),
            if (modelo == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text('Ningún modelo pudo ajustarse para esta variable.', style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint)),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _TarjetaResiduos(variable: _variable!, modelo: modelo, resultados: data.ultimoAjuste!),
              ),
          ],
        );
      },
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
        child: Text(texto,
            style: CoffeaTextStyles.sans(fontSize: 11, fontWeight: activa ? FontWeight.w600 : FontWeight.w500, color: activa ? CoffeaColors.hueso : CoffeaColors.inkMuted)),
      ),
    );
  }
}

class _TarjetaResiduos extends StatelessWidget {
  final String variable;
  final String modelo;
  final List<AjusteResultado> resultados;
  const _TarjetaResiduos({required this.variable, required this.modelo, required this.resultados});

  @override
  Widget build(BuildContext context) {
    final control = buscarResultado(resultados, variable, '-M', modelo);
    final tratado = buscarResultado(resultados, variable, '+M', modelo);
    final residuosControl = control?.residuos ?? const <ResiduoPunto>[];
    final residuosTratado = tratado?.residuos ?? const <ResiduoPunto>[];

    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: CoffeaColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('${nombreVariable[variable] ?? variable} · MODELO ${modelo.toUpperCase()}', style: CoffeaTextStyles.eyebrow()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ResiduoChart(residuosControl: residuosControl, residuosTratado: residuosTratado),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: CoffeaColors.border),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LECTURA RÁPIDA · heurística, no una prueba formal', style: CoffeaTextStyles.eyebrow()),
                const SizedBox(height: 10),
                if (residuosControl.isNotEmpty) _FilaLectura(grupo: '-M', residuos: residuosControl, color: CoffeaColors.piedra),
                if (residuosControl.isNotEmpty && residuosTratado.isNotEmpty) const SizedBox(height: 10),
                if (residuosTratado.isNotEmpty) _FilaLectura(grupo: '+M', residuos: residuosTratado, color: CoffeaColors.terracota),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaLectura extends StatelessWidget {
  final String grupo;
  final List<ResiduoPunto> residuos;
  final Color color;
  const _FilaLectura({required this.grupo, required this.residuos, required this.color});

  @override
  Widget build(BuildContext context) {
    final valores = residuos.map((r) => r.residuo).toList();
    final mitad = valores.length ~/ 2;
    final m1 = _media(valores.sublist(0, math.max(mitad, 1)));
    final m2 = _media(valores.sublist(mitad.clamp(0, valores.length)));
    final sd = _sd(valores);
    final patron = (m1 - m2).abs() > sd ? 'posible patrón sistemático' : 'sin patrón evidente';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 4), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$grupo: media 1ª mitad = ${m1.toStringAsFixed(2)}, media 2ª mitad = ${m2.toStringAsFixed(2)} → $patron.',
            style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.espresso),
          ),
        ),
      ],
    );
  }

  double _media(List<double> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;

  double _sd(List<double> v) {
    if (v.length < 2) return 0;
    final m = _media(v);
    return math.sqrt(v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / (v.length - 1));
  }
}
