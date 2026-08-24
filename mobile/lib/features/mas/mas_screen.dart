import 'package:flutter/material.dart';

import '../../theme/coffea_theme.dart';
import '../conclusiones/conclusiones_screen.dart';
import '../exportar/exportar_screen.dart';
import '../residuos/residuos_screen.dart';

/// Pantalla "Más": agrupa Residuos, Discusión y conclusiones, y Exportar
/// reporte -- las 3 secciones de análisis que no caben en la tab bar de 5
/// destinos. Navega en el mismo tab (sin tapar la barra inferior) en vez de
/// empujar rutas de pantalla completa, para mantener el mismo shell que el
/// resto de la app.
class MasScreen extends StatefulWidget {
  const MasScreen({super.key});

  @override
  State<MasScreen> createState() => _MasScreenState();
}

enum _Vista { menu, residuos, conclusiones, exportar }

class _MasScreenState extends State<MasScreen> {
  _Vista _vista = _Vista.menu;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: switch (_vista) {
          _Vista.menu => _Menu(onSeleccionar: (v) => setState(() => _vista = v)),
          _Vista.residuos => _ConVolver(titulo: 'Residuos', onVolver: _volver, child: const ResiduosScreen()),
          _Vista.conclusiones =>
            _ConVolver(titulo: 'Discusión y conclusiones', onVolver: _volver, child: const ConclusionesScreen()),
          _Vista.exportar => _ConVolver(titulo: 'Exportar reporte', onVolver: _volver, child: const ExportarScreen()),
        },
      ),
    );
  }

  void _volver() => setState(() => _vista = _Vista.menu);
}

class _Menu extends StatelessWidget {
  final ValueChanged<_Vista> onSeleccionar;
  const _Menu({required this.onSeleccionar});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        Text('Más', style: CoffeaTextStyles.serif(fontSize: 27, letterSpacing: -0.3)),
        const SizedBox(height: 4),
        Text('Análisis complementario y exportación.', style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.inkFaint)),
        const SizedBox(height: 20),
        _ItemMenu(
          icono: Icons.scatter_plot_rounded,
          titulo: 'Residuos',
          subtitulo: 'Observado − predicho, por variable y modelo',
          onTap: () => onSeleccionar(_Vista.residuos),
        ),
        _ItemMenu(
          icono: Icons.article_outlined,
          titulo: 'Discusión y conclusiones',
          subtitulo: 'Interpretación por variable + sugerencias',
          onTap: () => onSeleccionar(_Vista.conclusiones),
        ),
        _ItemMenu(
          icono: Icons.picture_as_pdf_outlined,
          titulo: 'Exportar reporte',
          subtitulo: 'Genera un PDF listo para anexar',
          onTap: () => onSeleccionar(_Vista.exportar),
        ),
      ],
    );
  }
}

class _ItemMenu extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;
  const _ItemMenu({required this.icono, required this.titulo, required this.subtitulo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: CoffeaColors.border)),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: CoffeaColors.terracota.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(icono, size: 18, color: CoffeaColors.terracota),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: CoffeaTextStyles.sans(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitulo, style: CoffeaTextStyles.sans(fontSize: 10.5, color: CoffeaColors.inkFaint)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: CoffeaColors.inkSubtle),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConVolver extends StatelessWidget {
  final String titulo;
  final VoidCallback onVolver;
  final Widget child;
  const _ConVolver({required this.titulo, required this.onVolver, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 24, 4),
          child: Row(
            children: [
              IconButton(onPressed: onVolver, icon: const Icon(Icons.arrow_back_rounded, color: CoffeaColors.espresso)),
              Text(titulo, style: CoffeaTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: CoffeaColors.inkMuted)),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}
