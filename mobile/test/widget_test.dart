// Smoke test: la app arranca mostrando el splash, y tras su animacion llega
// a la tab bar de 5 destinos sin tronar aunque el backend no este disponible
// (la pantalla de error/carga debe renderizar, no colgarse).
//
// Nota: se avanza el reloj falso de test con pump(duration) en vez de
// pumpAndSettle(), porque una vez se llega a Inicio el estado de carga usa
// un CircularProgressIndicator indeterminado (animacion continua) mientras
// espera al backend real -- pumpAndSettle nunca terminaria de "asentarse"
// con esa animacion corriendo para siempre.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffea_ia/main.dart';

void main() {
  testWidgets('La app muestra el splash y luego la tab bar de 5 destinos', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: CoffeaApp()));
    await tester.pump();

    // Durante el splash todavia no deberia existir la tab bar.
    expect(find.text('Inicio'), findsNothing);
    // find.textContaining no matchea RichText por defecto (el título del
    // splash usa RichText para pintar "IA" en color distinto) -- hay que
    // pedirlo explícitamente.
    expect(find.textContaining('Coffea', findRichText: true), findsWidgets);

    // Avanza mas alla de la animacion del splash (1200ms) + la espera
    // (700ms) + la transicion de salida (420ms) hacia NavShell.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Datos'), findsOneWidget);
    expect(find.text('Ajuste'), findsOneWidget);
    expect(find.text('Prueba t'), findsOneWidget);
    expect(find.text('Más'), findsOneWidget);
  });
}
