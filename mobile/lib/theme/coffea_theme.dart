import 'package:flutter/material.dart';

/// Tokens de diseño portados de "Coffea IA - App.dc.html" (paleta "cuaderno de
/// campo editorial"): Espresso / Terracota / Piedra / Hoja / Hueso.
class CoffeaColors {
  CoffeaColors._();

  static const espresso = Color(0xFF241B16);
  static const terracota = Color(0xFFA9492B); // grupo +M
  static const piedra = Color(0xFFA69C92); // grupo -M
  static const hoja = Color(0xFF4F6B4E); // estado OK
  static const hueso = Color(0xFFFBF8F4); // fondo / superficies

  static const inkMuted = Color(0xFF6B625A);
  static const inkFaint = Color(0xFF8A8078);
  static const inkSubtle = Color(0xFF9A9086);
  static const axisLabel = Color(0xFFB3A99E);
  static const disabled = Color(0xFFC0B6AB);

  static const amberBg = Color(0xFFA9782C); // estado "insuficiente"
  static const amberText = Color(0xFF8A6320);

  static const border = Color(0x1A221A16); // rgba(34,26,22,.10)
  static const borderStrong = Color(0x22221A16);

  static const bgGradient = [Color(0xFFFEFCF9), Color(0xFFF8F2EA), Color(0xFFF1E9DE)];
}

/// Colores de estado de un ajuste: ok / insuficiente / no_convergio.
class EstadoAjusteColors {
  static Color bg(String estado) => switch (estado) {
        'ok' => CoffeaColors.hoja.withValues(alpha: 0.12),
        'insuficiente' => CoffeaColors.amberBg.withValues(alpha: 0.14),
        _ => CoffeaColors.espresso.withValues(alpha: 0.06),
      };

  static Color fg(String estado) => switch (estado) {
        'ok' => CoffeaColors.hoja,
        'insuficiente' => CoffeaColors.amberText,
        _ => CoffeaColors.inkFaint,
      };

  static String label(String estado) => switch (estado) {
        'ok' => 'OK',
        'insuficiente' => 'INSUFICIENTE',
        _ => 'SIN AJUSTE',
      };
}

class CoffeaTextStyles {
  CoffeaTextStyles._();

  /// Serif editorial para títulos (Newsreader, empaquetada localmente en
  /// assets/fonts/ -- no depende del CDN de Google Fonts en tiempo de ejecución).
  static TextStyle serif({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w400,
    Color color = CoffeaColors.espresso,
    double letterSpacing = 0,
    double? height,
    bool italic = false,
  }) =>
      TextStyle(
        fontFamily: 'Newsreader',
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  /// Sans para datos y cuerpo (IBM Plex Sans, empaquetada localmente), con
  /// cifras tabulares opcionales.
  static TextStyle sans({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    Color color = CoffeaColors.espresso,
    double letterSpacing = 0,
    bool tabularNums = false,
  }) =>
      TextStyle(
        fontFamily: 'IBM Plex Sans',
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: tabularNums ? const [FontFeature.tabularFigures()] : null,
      );

  static TextStyle eyebrow({Color color = CoffeaColors.inkSubtle}) => sans(
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
        color: color,
      );
}

ThemeData buildCoffeaTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'IBM Plex Sans',
    colorScheme: ColorScheme.fromSeed(
      seedColor: CoffeaColors.terracota,
      primary: CoffeaColors.terracota,
      surface: CoffeaColors.hueso,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: CoffeaColors.hueso,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: CoffeaColors.espresso,
      displayColor: CoffeaColors.espresso,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: CoffeaColors.hueso,
      foregroundColor: CoffeaColors.espresso,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: CoffeaColors.border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.9),
      indicatorColor: CoffeaColors.terracota.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => CoffeaTextStyles.sans(
          fontSize: 9,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? CoffeaColors.terracota : CoffeaColors.inkSubtle,
        ),
      ),
    ),
  );
}
