import 'package:flutter/material.dart';

import '../../theme/coffea_theme.dart';

/// Datos de un destino de la barra de navegación (icono normal / seleccionado
/// + etiqueta). Se mantiene separado de [CoffeaNavBar] para que el shell
/// declare la lista de destinos sin acoplarse a la implementación visual.
class CoffeaNavDestination {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const CoffeaNavDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

/// Barra de navegación inferior con la misma paleta editorial del proyecto
/// (Espresso / Terracota / Hueso), pero con dos capas de feedback animado:
///  - Un "pill" de fondo que se desliza suavemente hacia el destino activo.
///  - Cada ítem reacciona al hover (mouse en web/desktop) y a la selección
///    con un cambio de color y una leve escala, sin blur ni sombras pesadas.
class CoffeaNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<CoffeaNavDestination> destinations;

  const CoffeaNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
  });

  double _pillAlignmentX(int index, int count) {
    if (count <= 1) return 0;
    return -1 + 2 * index / (count - 1);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        border: const Border(top: BorderSide(color: CoffeaColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment(_pillAlignmentX(selectedIndex, destinations.length), 0),
                child: FractionallySizedBox(
                  widthFactor: 1 / destinations.length,
                  child: Center(
                    child: Container(
                      width: 56,
                      height: 38,
                      decoration: BoxDecoration(
                        color: CoffeaColors.terracota.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(19),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _CoffeaNavItem(
                        destination: destinations[i],
                        selected: i == selectedIndex,
                        onTap: () => onDestinationSelected(i),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoffeaNavItem extends StatefulWidget {
  final CoffeaNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  const _CoffeaNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_CoffeaNavItem> createState() => _CoffeaNavItemState();
}

class _CoffeaNavItemState extends State<_CoffeaNavItem> {
  bool _hovering = false;

  Color get _color {
    if (widget.selected) return CoffeaColors.terracota;
    if (_hovering) return CoffeaColors.terracota.withValues(alpha: 0.65);
    return CoffeaColors.inkSubtle;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Semantics(
          selected: widget.selected,
          button: true,
          label: widget.destination.label,
          child: AnimatedScale(
            scale: widget.selected ? 1.0 : (_hovering ? 1.08 : 1.0),
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: _color),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  builder: (context, color, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                    child: Icon(
                      widget.selected ? widget.destination.selectedIcon : widget.destination.icon,
                      key: ValueKey(widget.selected),
                      color: color,
                      size: 23,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  style: CoffeaTextStyles.sans(
                    fontSize: 9,
                    fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
                    color: _color,
                  ),
                  child: Text(widget.destination.label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
