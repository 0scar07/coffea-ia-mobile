import 'package:flutter/material.dart';

import '../../theme/coffea_theme.dart';
import '../home/home_screen.dart';
import '../placeholder_screen.dart';

/// Shell de navegación: tab bar de 5 destinos, igual estructura que el diseño
/// aprobado (Inicio · Datos · Ajuste · Prueba t · Más). Solo "Inicio" está
/// conectado al backend por ahora; el resto son placeholders a implementar en
/// las siguientes pantallas.
class NavShell extends StatefulWidget {
  const NavShell({super.key});

  @override
  State<NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<NavShell> {
  int _index = 0;

  static const _screens = [
    HomeScreen(),
    PlaceholderScreen(titulo: 'Datos y configuración', icono: Icons.description_outlined),
    PlaceholderScreen(titulo: 'Resultados de ajuste', icono: Icons.tune_rounded),
    PlaceholderScreen(titulo: 'Estadística · prueba t', icono: Icons.bar_chart_rounded),
    PlaceholderScreen(titulo: 'Más', icono: Icons.more_horiz_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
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
