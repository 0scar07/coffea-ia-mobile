  import 'package:flutter/material.dart';
  import 'package:flutter_riverpod/flutter_riverpod.dart';

  import '../../state/workspace_controller.dart';
  import '../datos/datos_screen.dart';
  import '../estadistica/estadistica_screen.dart';
  import '../home/home_screen.dart';
  import '../mas/mas_screen.dart';
  import '../resultados/resultados_screen.dart';
  import 'coffea_nav_bar.dart';

  /// Shell de navegación: tab bar de 5 destinos, igual estructura que el diseño
  /// aprobado (Inicio · Datos · Ajuste · Prueba t · Más). El índice activo vive
  /// en tabIndexProvider para que otras pantallas puedan cambiar de pestaña
  /// (p.ej. el CTA de Inicio cuando todavía no se ha ajustado nada).
  class NavShell extends ConsumerWidget {
    const NavShell({super.key});

    static const _screens = [
      HomeScreen(),
      DatosScreen(),
      ResultadosScreen(),
      EstadisticaScreen(),
      MasScreen(),
    ];

    @override
    Widget build(BuildContext context, WidgetRef ref) {
      final index = ref.watch(tabIndexProvider);
      return Scaffold(
        body: IndexedStack(index: index, children: _screens),
        bottomNavigationBar: CoffeaNavBar(
          selectedIndex: index,
          onDestinationSelected: (i) => ref.read(tabIndexProvider.notifier).state = i,
          destinations: const [
            CoffeaNavDestination(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: 'Inicio',
            ),
            CoffeaNavDestination(
              icon: Icons.dataset_outlined,
              selectedIcon: Icons.dataset_rounded,
              label: 'Datos',
            ),
            CoffeaNavDestination(
              icon: Icons.show_chart_outlined,
              selectedIcon: Icons.show_chart_rounded,
              label: 'Ajuste',
            ),
            CoffeaNavDestination(
              icon: Icons.science_outlined,
              selectedIcon: Icons.science_rounded,
              label: 'Prueba t',
            ),
            CoffeaNavDestination(
              icon: Icons.more_horiz_outlined,
              selectedIcon: Icons.more_horiz_rounded,
              label: 'Más',
            ),
          ],
        ),
      );
    }
  }
