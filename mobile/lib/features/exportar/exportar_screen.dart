import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../data/api_client.dart';
import '../../state/workspace_controller.dart';
import '../../theme/coffea_theme.dart';
import '../common/sin_ajustar_view.dart';

/// "Exportar reporte": genera el PDF contra /report/pdf con la configuración
/// actual del workspace y lo comparte/guarda con el selector nativo
/// (paquete `printing`, funciona en Android/iOS/web/desktop).
class ExportarScreen extends ConsumerStatefulWidget {
  const ExportarScreen({super.key});

  @override
  ConsumerState<ExportarScreen> createState() => _ExportarScreenState();
}

class _ExportarScreenState extends ConsumerState<ExportarScreen> {
  bool _generando = false;
  String? _error;
  bool _generado = false;

  Future<void> _generar() async {
    final data = ref.read(workspaceControllerProvider).valueOrNull;
    if (data == null || !data.ajustado) return;
    setState(() {
      _generando = true;
      _error = null;
      _generado = false;
    });
    try {
      final api = ref.read(apiClientProvider);
      final etiquetaLote = data.dataset.fuente == 'real' ? 'Datos reales' : 'Datos simulados';
      final bytes = await api.reportePdf(
        datos: data.dataset.datos,
        resultados: data.ultimoAjuste!,
        variables: data.variablesSeleccionadas.toList(),
        modelos: data.modelosSeleccionados,
        fuente: data.dataset.fuente,
        etiquetaLote: etiquetaLote,
        cita: data.dataset.cita,
      );
      await Printing.sharePdf(bytes: Uint8List.fromList(bytes), filename: 'reporte_coffea_modelos.pdf');
      if (mounted) setState(() => _generado = true);
    } catch (e) {
      if (mounted) setState(() => _error = e is ApiException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => _generando = false);
    }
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
            icono: Icons.picture_as_pdf_outlined,
            titulo: 'Aún no se ha ajustado ningún modelo',
            mensaje: 'Ve a Datos y configuración para elegir variables y modelos, y ejecutar el ajuste antes de exportar.',
            onIrADatos: () => ref.read(tabIndexProvider.notifier).state = 1,
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          children: [
            Text('Exportar reporte en PDF', style: CoffeaTextStyles.serif(fontSize: 24, letterSpacing: -0.3)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: CoffeaColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('REPORTE LISTO PARA ANEXAR', style: CoffeaTextStyles.eyebrow()),
                  const SizedBox(height: 10),
                  Text('Genera un PDF con el resumen del ajuste actual:', style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.espresso)),
                  const SizedBox(height: 10),
                  for (final linea in const [
                    'Metodología breve de los tres modelos comparados',
                    'Tabla de R², RMSE y MAE por grupo y modelo (con el estado de cada ajuste)',
                    'Gráficas de curvas ajustadas por variable',
                    'Conclusiones generales',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text('•  $linea', style: CoffeaTextStyles.sans(fontSize: 12, color: CoffeaColors.inkMuted)),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: CoffeaColors.terracota, padding: const EdgeInsets.symmetric(vertical: 15)),
                      onPressed: _generando ? null : _generar,
                      child: _generando
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text('Generar reporte PDF', style: CoffeaTextStyles.sans(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFFFFF6F2))),
                    ),
                  ),
                  if (_generado) ...[
                    const SizedBox(height: 10),
                    Text('Reporte generado.', style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.hoja, fontWeight: FontWeight.w500)),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(_error!, style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.terracota)),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
