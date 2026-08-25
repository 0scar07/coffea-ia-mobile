import 'package:flutter/material.dart';

import '../features/shell/nav_shell.dart';
import '../theme/coffea_mark.dart';
import '../theme/coffea_theme.dart';

/// Splash animado en Dart, mostrado justo despues del splash nativo (que
/// usa el mismo color de fondo Hueso e icono, para que no haya un salto
/// visual entre ambos -- ver flutter_native_splash en pubspec.yaml).
///
/// Secuencia: el icono aparece con fade + escala sutil, el nombre "Coffea IA"
/// se desvanece debajo con un pequeno desplazamiento hacia arriba, se
/// mantiene un instante, y toda la pantalla se desvanece hacia Inicio.
/// Duracion total ~2.0s -- una bienvenida breve, no una espera.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _iconScale;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textOffset;

  static const _duracionAnimacion = Duration(milliseconds: 1200);
  static const _espera = Duration(milliseconds: 700);
  static const _duracionSalida = Duration(milliseconds: 420);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _duracionAnimacion);

    _iconOpacity = CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic));
    _iconScale = Tween(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic)),
    );
    _textOpacity = CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic));
    _textOffset = Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic)),
    );

    _controller.forward();
    _programarSalida();
  }

  Future<void> _programarSalida() async {
    await Future.delayed(_duracionAnimacion + _espera);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: _duracionSalida,
      pageBuilder: (context, animation, secondary) => const NavShell(),
      transitionsBuilder: (context, animation, secondary, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        child: child,
      ),
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CoffeaColors.hueso,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FadeTransition(
              opacity: _iconOpacity,
              child: ScaleTransition(
                scale: _iconScale,
                child: const CoffeaLogoBadge(size: 64),
              ),
            ),
            const SizedBox(height: 18),
            FadeTransition(
              opacity: _textOpacity,
              child: SlideTransition(
                position: _textOffset,
                child: RichText(
                  text: TextSpan(
                    style: CoffeaTextStyles.serif(fontSize: 24),
                    children: [
                      const TextSpan(text: 'Coffea '),
                      TextSpan(text: 'IA', style: CoffeaTextStyles.serif(fontSize: 24, color: CoffeaColors.terracota)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
