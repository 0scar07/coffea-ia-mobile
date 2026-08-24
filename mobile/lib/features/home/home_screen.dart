import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../state/workspace_state.dart';
import '../../theme/coffea_theme.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(workspaceControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const _CargandoView(),
          error: (err, _) => _ErrorView(
            mensaje: err is ApiException ? err.message : 'No se pudo cargar el resumen.',
            onReintentar: () => ref.read(workspaceControllerProvider.notifier).recargar(),
          ),
          data: (data) => RefreshIndicator(
            color: CoffeaColors.terracota,
            onRefresh: () => ref.read(workspaceControllerProvider.notifier).recargar(),
            child: _ResumenView(data: data),
          ),
        ),
      ),
    );
  }
}

class _CargandoView extends StatelessWidget {
  const _CargandoView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: CoffeaColors.terracota),
          SizedBox(height: 16),
          Text('Cargando datos y ajustando modelos…'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;
  const _ErrorView({required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 40, color: CoffeaColors.inkFaint),
            const SizedBox(height: 12),
            Text(
              'No se pudo conectar con el backend',
              textAlign: TextAlign.center,
              style: CoffeaTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.inkMuted),
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: CoffeaColors.espresso),
              onPressed: onReintentar,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResumenView extends ConsumerWidget {
  final WorkspaceData data;
  const _ResumenView({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diasCount = data.dataset.datos.map((r) => r.dat).toSet().length;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
      children: [
        _TopBar(fuente: data.dataset.fuente),
        const SizedBox(height: 22),
        if (!data.ajustado)
          _SinAjustarCard(onIrAAjustar: () => ref.read(tabIndexProvider.notifier).state = 1)
        else ...[
          if (data.hallazgo != null)
            _HallazgoPrincipal(
              hallazgo: data.hallazgo!,
              totalVariables: data.mejoresPorVariable.length,
              diasCount: diasCount,
            ),
          const SizedBox(height: 22),
          Container(height: 1, color: CoffeaColors.border),
          const SizedBox(height: 18),
          Text('Mejor ajuste por variable', style: CoffeaTextStyles.serif(fontSize: 17)),
          const SizedBox(height: 6),
          _TablaMejorAjuste(items: data.mejoresPorVariable),
        ],
        const SizedBox(height: 18),
        if (!data.variablesDisponibles.contains('diametro')) const _PendienteCard(variables: ['diametro']),
      ],
    );
  }
}

class _SinAjustarCard extends StatelessWidget {
  final VoidCallback onIrAAjustar;
  const _SinAjustarCard({required this.onIrAAjustar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CoffeaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('SIGUIENTE PASO', style: CoffeaTextStyles.eyebrow(color: CoffeaColors.terracota)),
          const SizedBox(height: 8),
          Text(
            'Todavía no se ha ejecutado el ajuste de los modelos con esta configuración. '
            'Ve a Datos y configuración, elige qué variables y modelos incluir, y presiona '
            'Ejecutar ajuste.',
            style: CoffeaTextStyles.sans(fontSize: 13, color: CoffeaColors.inkMuted, letterSpacing: 0),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: CoffeaColors.terracota),
            onPressed: onIrAAjustar,
            child: const Text('Ir a Datos y configuración'),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String fuente;
  const _TopBar({required this.fuente});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(color: CoffeaColors.espresso, borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.eco_outlined, size: 15, color: Color(0xFFD9724F)),
            ),
            const SizedBox(width: 9),
            RichText(
              text: TextSpan(
                style: CoffeaTextStyles.serif(fontSize: 18),
                children: [
                  const TextSpan(text: 'Coffea '),
                  TextSpan(text: 'IA', style: CoffeaTextStyles.serif(fontSize: 18, color: CoffeaColors.terracota)),
                ],
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CoffeaColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 6, height: 6, decoration: const BoxDecoration(color: CoffeaColors.hoja, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(fuente == 'real' ? 'Datos reales' : 'Datos simulados', style: CoffeaTextStyles.sans(fontSize: 10, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }
}

class _HallazgoPrincipal extends StatelessWidget {
  final Hallazgo hallazgo;
  final int totalVariables;
  final int diasCount;
  const _HallazgoPrincipal({required this.hallazgo, required this.totalVariables, required this.diasCount});

  @override
  Widget build(BuildContext context) {
    final signo = hallazgo.pctDiferencia >= 0 ? '+' : '';
    final pctTexto = '$signo${hallazgo.pctDiferencia.toStringAsFixed(1)}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('HALLAZGO PRINCIPAL · DÍA ${hallazgo.diaFinal}', style: CoffeaTextStyles.eyebrow(color: CoffeaColors.terracota)),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              pctTexto,
              style: CoffeaTextStyles.serif(fontSize: 60, fontWeight: FontWeight.w400, color: CoffeaColors.terracota, letterSpacing: -1, height: 0.85),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${nombreVariable[hallazgo.variable] ?? hallazgo.variable}\nen +M vs. control',
                style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.inkMuted, fontWeight: FontWeight.w400),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            _Pill(
              texto: 'p = ${hallazgo.p.toStringAsFixed(4)}',
              bg: (hallazgo.significativo ? CoffeaColors.hoja : CoffeaColors.espresso).withValues(alpha: 0.11),
              fg: hallazgo.significativo ? CoffeaColors.hoja : CoffeaColors.espresso,
            ),
            _Pill(
              texto: '$totalVariables variables · $diasCount días · n = ${hallazgo.nReplicas}',
              bg: CoffeaColors.espresso.withValues(alpha: 0.055),
              fg: CoffeaColors.inkMuted,
            ),
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String texto;
  final Color bg;
  final Color fg;
  const _Pill({required this.texto, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Text(texto, style: CoffeaTextStyles.sans(fontSize: 10.5, fontWeight: FontWeight.w500, color: fg, tabularNums: true)),
    );
  }
}

class _TablaMejorAjuste extends StatelessWidget {
  final List<MejorAjusteVariable> items;
  const _TablaMejorAjuste({required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text('Ningún modelo pudo ajustarse todavía.', style: CoffeaTextStyles.sans(color: CoffeaColors.inkFaint)),
      );
    }
    return Column(
      children: [
        for (int i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: i < items.length - 1 ? const Border(bottom: BorderSide(color: CoffeaColors.border)) : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(nombreVariable[items[i].variable] ?? items[i].variable,
                      style: CoffeaTextStyles.sans(fontSize: 12.5, fontWeight: FontWeight.w500)),
                ),
                Text(items[i].modelo, style: CoffeaTextStyles.sans(fontSize: 10.5, color: CoffeaColors.inkFaint)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 46,
                  child: Text(
                    items[i].r2.toStringAsFixed(3),
                    textAlign: TextAlign.right,
                    style: CoffeaTextStyles.sans(fontSize: 14, fontWeight: FontWeight.w600, tabularNums: true),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PendienteCard extends StatelessWidget {
  final List<String> variables;
  const _PendienteCard({required this.variables});

  @override
  Widget build(BuildContext context) {
    final texto = variables.map((v) => nombreVariable[v] ?? v).join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(color: CoffeaColors.espresso, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PENDIENTE', style: CoffeaTextStyles.eyebrow(color: Colors.white.withValues(alpha: 0.5))),
                const SizedBox(height: 5),
                Text(
                  '$texto sigue${variables.length == 1 ? '' : 'n'} con datos simulados',
                  style: CoffeaTextStyles.serif(fontSize: 15, color: CoffeaColors.hueso, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.3))),
            child: const Icon(Icons.arrow_forward, size: 15, color: Color(0xFFD9724F)),
          ),
        ],
      ),
    );
  }
}
