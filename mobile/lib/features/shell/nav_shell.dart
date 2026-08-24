import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/workspace_controller.dart';
import '../../theme/coffea_theme.dart';
import '../datos/datos_screen.dart';
import '../home/home_screen.dart';
import '../placeholder_screen.dart';

/// Shell de navegación: tab bar de 5 destinos, igual estructura que el diseño
/// aprobado (Inicio · Datos · Ajuste · Prueba t · Más). El índice activo vive
/// en tabIndexProvider para que otras pantallas puedan cambiar de pestaña
/// (p.ej. el CTA de Inicio cuando todavía no se ha ajustado nada).
class NavShell extends ConsumerWidget {
  const NavShell({super.key});

  static const _screens = [
    HomeScreen(),
    DatosScreen(),
    PlaceholderScreen(titulo: 'Resultados de ajuste', icono: Icons.tune_rounded),
    PlaceholderScreen(titulo: 'Estadística · prueba t', icono: Icons.bar_chart_rounded),
    PlaceholderScreen(titulo: 'Más', icono: Icons.more_horiz_rounded),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(tabIndexProvider);
    return Scaffold(
      body: IndexedStack(index: index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => ref.read(tabIndexProvider.notifier).state = i,
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        surfaceTintColor: Colors.transparent,
        indicatorColor: CoffeaColors.terracota.withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.crop_square_rounded), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.description_outlined), label: 'Datos'),
          NavigationDestination(icon: Icon(Icons.show_chart_rounded), label: 'Ajuste'),
          NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Prueba t'),
          NavigationDestination(icon: Icon(Icons.more_horiz_rounded), label: 'Más'),
        ],
      ),
    );
  }
}
