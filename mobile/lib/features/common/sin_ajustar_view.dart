import 'package:flutter/material.dart';

import '../../theme/coffea_theme.dart';

/// Estado vacío compartido por las pantallas de análisis (Resultados,
/// Estadística, ...) cuando todavía no se ha ejecutado ningún ajuste --
/// equivalente a la "guardia" de app.py que bloquea esas secciones hasta que
/// st.session_state.ajustado sea True.
class SinAjustarView extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String mensaje;
  final VoidCallback onIrADatos;

  const SinAjustarView({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    required this.onIrADatos,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 34, color: CoffeaColors.piedra),
            const SizedBox(height: 14),
            Text(titulo, textAlign: TextAlign.center, style: CoffeaTextStyles.serif(fontSize: 19)),
            const SizedBox(height: 8),
            Text(
              mensaje,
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
