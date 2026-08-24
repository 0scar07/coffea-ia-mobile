import 'package:flutter/material.dart';

import '../theme/coffea_theme.dart';

/// Pantalla temporal para los destinos del tab bar que todavía no están
/// implementados (Datos, Ajuste, Prueba t, Más). Se reemplaza pantalla por
/// pantalla en las siguientes iteraciones.
class PlaceholderScreen extends StatelessWidget {
  final String titulo;
  final IconData icono;
  const PlaceholderScreen({super.key, required this.titulo, required this.icono});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 34, color: CoffeaColors.piedra),
              const SizedBox(height: 14),
              Text(titulo, textAlign: TextAlign.center, style: CoffeaTextStyles.serif(fontSize: 20)),
              const SizedBox(height: 8),
              Text(
                'Próximamente',
                style: CoffeaTextStyles.sans(fontSize: 12.5, color: CoffeaColors.inkFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
