import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/shell/nav_shell.dart';
import 'theme/coffea_theme.dart';

void main() {
  runApp(const ProviderScope(child: CoffeaApp()));
}

class CoffeaApp extends StatelessWidget {
  const CoffeaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coffea IA',
      debugShowCheckedModeBanner: false,
      theme: buildCoffeaTheme(),
      home: const NavShell(),
    );
  }
}
