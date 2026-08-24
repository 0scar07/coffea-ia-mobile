// Smoke test: la app arranca, muestra la tab bar de 5 destinos y no truena
// aunque el backend no esté disponible (la pantalla de error debe renderizar).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffea_ia/main.dart';

void main() {
  testWidgets('La app arranca y muestra la tab bar de 5 destinos', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: CoffeaApp()));
    await tester.pump();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Datos'), findsOneWidget);
    expect(find.text('Ajuste'), findsOneWidget);
    expect(find.text('Prueba t'), findsOneWidget);
    expect(find.text('Más'), findsOneWidget);
  });
}
