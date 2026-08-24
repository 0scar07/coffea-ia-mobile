import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api_client.dart';
import '../../data/models.dart';
import '../../state/workspace_controller.dart';
import '../../state/workspace_state.dart';
import '../../theme/coffea_theme.dart';

/// Pantalla 2 -- "Datos y configuración": fuente de datos (reales/simulados o
/// Excel propio), qué variables y modelos incluir, y el botón que dispara el
/// ajuste. Es el panel de control del workspace compartido: los cambios que
/// hace aquí se reflejan de inmediato en Inicio.
class DatosScreen extends ConsumerStatefulWidget {
  const DatosScreen({super.key});

  @override
  ConsumerState<DatosScreen> createState() => _DatosScreenState();
}

class _DatosScreenState extends ConsumerState<DatosScreen> {
  Set<String> _variablesLocal = {};
  List<String> _modelosLocal = List.of(kTodosLosModelos);
  String? _tokenSincronizado;
  bool _accionEnCurso = false;

  void _sincronizarConWorkspace(WorkspaceData data) {
    final token = '${data.dataset.fuente}|${data.dataset.datos.length}|${data.variablesDisponibles.join(",")}';
    if (token == _tokenSincronizado) return;
    setState(() {
      _tokenSincronizado = token;
      _variablesLocal = data.variablesSeleccionadas.isNotEmpty
          ? data.variablesSeleccionadas.intersection(data.variablesDisponibles.toSet())
          : data.variablesDisponibles.toSet();
      _modelosLocal = List.of(data.modelosSeleccionados);
    });
  }

  Future<void> _ejecutar(BuildContext context) async {
    setState(() => _accionEnCurso = true);
    try {
      await ref.read(workspaceControllerProvider.notifier).ejecutarAjuste(
            variables: _variablesLocal.toList(),
            modelos: _modelosLocal,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Modelos ajustados. Revisa Inicio para ver el resumen.')),
        );
      }
    } catch (e) {
      if (context.mounted) _mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _accionEnCurso = false);
    }
  }

  Future<void> _subirArchivo(BuildContext context) async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx'],
      withData: true,
    );
    if (resultado == null || resultado.files.isEmpty) return;
    final archivo = resultado.files.single;
    final bytes = archivo.bytes;
    if (bytes == null) {
      if (context.mounted) _mostrarError(context, 'No se pudo leer el archivo seleccionado.');
      return;
    }
    setState(() => _accionEnCurso = true);
    try {
      await ref.read(workspaceControllerProvider.notifier).subirArchivo(bytes: bytes, nombreArchivo: archivo.name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${archivo.name} cargado. Elige variables/modelos y ejecuta el ajuste.')),
        );
      }
    } catch (e) {
      if (context.mounted) _mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _accionEnCurso = false);
    }
  }

  Future<void> _cambiarFuente(BuildContext context, bool real) async {
    setState(() => _accionEnCurso = true);
    try {
      final notifier = ref.read(workspaceControllerProvider.notifier);
      if (real) {
        await notifier.usarDatosReales();
      } else {
        await notifier.usarDatosSimulados();
      }
    } catch (e) {
      if (context.mounted) _mostrarError(context, e);
    } finally {
      if (mounted) setState(() => _accionEnCurso = false);
    }
  }

  void _mostrarError(BuildContext context, Object error) {
    final mensaje = error is ApiException ? error.message : error.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: CoffeaColors.terracota),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(workspaceControllerProvider);
    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator(color: CoffeaColors.terracota)),
          error: (err, _) => Center(
            child: Text(
              err is ApiException ? err.message : 'No se pudo cargar el workspace.',
              style: CoffeaTextStyles.sans(color: CoffeaColors.inkMuted),
              textAlign: TextAlign.center,
            ),
          ),
          data: (data) {
            _sincronizarConWorkspace(data);
            return Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 110),
                  children: [
                    Text('Fuente de datos', style: CoffeaTextStyles.serif(fontSize: 27, letterSpacing: -0.3)),
                    const SizedBox(height: 4),
                    Text(
                      'Excel con columnas variable, grupo, día, réplica y valor.',
                      style: CoffeaTextStyles.sans(fontSize: 11.5, color: CoffeaColors.inkFaint),
                    ),
                    const SizedBox(height: 20),
                    _Dropzone(onTap: _accionEnCurso ? null : () => _subirArchivo(context)),
                    const SizedBox(height: 18),
                    _SegmentedFuente(
                      esReal: data.dataset.fuente == 'real',
                      onSeleccionar: _accionEnCurso ? null : (real) => _cambiarFuente(context, real),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'VARIABLES · ${_variablesLocal.length} DE ${kTodasLasVariables.length} ACTIVAS',
                      style: CoffeaTextStyles.eyebrow(),
                    ),
                    const SizedBox(height: 10),
                    _ListaVariables(
                      disponibles: data.variablesDisponibles.toSet(),
                      seleccionadas: _variablesLocal,
                      onToggle: _accionEnCurso
                          ? null
                          : (v) => setState(() {
                                if (_variablesLocal.contains(v)) {
                                  _variablesLocal = {..._variablesLocal}..remove(v);
                                } else {
                                  _variablesLocal = {..._variablesLocal, v};
                                }
                              }),
                    ),
                    const SizedBox(height: 22),
                    Text('MODELOS A AJUSTAR', style: CoffeaTextStyles.eyebrow()),
                    const SizedBox(height: 10),
                    _PillsModelos(
                      seleccionados: _modelosLocal,
                      onToggle: _accionEnCurso
                          ? null
                          : (m) => setState(() {
                                _modelosLocal = _modelosLocal.contains(m)
                                    ? _modelosLocal.where((x) => x != m).toList()
                                    : [..._modelosLocal, m];
                              }),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BotonEjecutar(
                    nVariables: _variablesLocal.length,
                    habilitado: !_accionEnCurso && _variablesLocal.isNotEmpty && _modelosLocal.isNotEmpty,
                    cargando: _accionEnCurso,
                    onTap: () => _ejecutar(context),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Dropzone extends StatelessWidget {
  final VoidCallback? onTap;
  const _Dropzone({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: CoffeaColors.terracota.withValues(alpha: 0.42), width: 1.5),
          color: Colors.white,
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: CoffeaColors.border),
              ),
              child: const Icon(Icons.arrow_upward_rounded, size: 17, color: CoffeaColors.terracota),
            ),
            const SizedBox(height: 9),
            Text('Subir archivo .xlsx o .csv', style: CoffeaTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text('formato largo: variable, grupo, dat, replica, valor',
                style: CoffeaTextStyles.sans(fontSize: 10.5, color: CoffeaColors.inkSubtle)),
          ],
        ),
      ),
    );
  }
}

class _SegmentedFuente extends StatelessWidget {
  final bool esReal;
  final ValueChanged<bool>? onSeleccionar;
  const _SegmentedFuente({required this.esReal, required this.onSeleccionar});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: CoffeaColors.espresso.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(child: _SegmentoBoton(texto: 'Datos reales', activo: esReal, onTap: onSeleccionar == null ? null : () => onSeleccionar!(true))),
          Expanded(child: _SegmentoBoton(texto: 'Simulados', activo: !esReal, onTap: onSeleccionar == null ? null : () => onSeleccionar!(false))),
        ],
      ),
    );
  }
}

class _SegmentoBoton extends StatelessWidget {
  final String texto;
  final bool activo;
  final VoidCallback? onTap;
  const _SegmentoBoton({required this.texto, required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: activo ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: activo ? [const BoxShadow(color: Color(0x1A221A16), blurRadius: 3, offset: Offset(0, 1))] : null,
        ),
        alignment: Alignment.center,
        child: Text(
          texto,
          style: CoffeaTextStyles.sans(
            fontSize: 11.5,
            fontWeight: activo ? FontWeight.w600 : FontWeight.w500,
            color: activo ? CoffeaColors.espresso : CoffeaColors.inkFaint,
          ),
        ),
      ),
    );
  }
}

class _ListaVariables extends StatelessWidget {
  final Set<String> disponibles;
  final Set<String> seleccionadas;
  final ValueChanged<String>? onToggle;
  const _ListaVariables({required this.disponibles, required this.seleccionadas, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CoffeaColors.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < kOrdenVariables.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                border: i < kOrdenVariables.length - 1 ? const Border(bottom: BorderSide(color: CoffeaColors.border)) : null,
              ),
              child: _FilaVariable(
                variable: kOrdenVariables[i],
                disponible: disponibles.contains(kOrdenVariables[i]),
                seleccionada: seleccionadas.contains(kOrdenVariables[i]),
                onToggle: onToggle,
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaVariable extends StatelessWidget {
  final String variable;
  final bool disponible;
  final bool seleccionada;
  final ValueChanged<String>? onToggle;
  const _FilaVariable({required this.variable, required this.disponible, required this.seleccionada, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final activo = disponible && seleccionada;
    return InkWell(
      onTap: (disponible && onToggle != null) ? () => onToggle!(variable) : null,
      child: Row(
        children: [
          Container(
            width: 19,
            height: 19,
            decoration: BoxDecoration(
              color: activo ? CoffeaColors.terracota : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: activo ? null : Border.all(color: CoffeaColors.espresso.withValues(alpha: 0.2), width: 1.5),
            ),
            child: activo ? const Icon(Icons.check, size: 13, color: Colors.white) : null,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              nombreVariable[variable] ?? variable,
              style: CoffeaTextStyles.sans(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: disponible ? CoffeaColors.espresso : CoffeaColors.inkSubtle,
              ),
            ),
          ),
          if (disponible)
            Text(unidades[variable] ?? '', style: CoffeaTextStyles.sans(fontSize: 10.5, color: CoffeaColors.inkSubtle))
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFA9782C).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
              child: Text(
                'SIMULADO',
                style: CoffeaTextStyles.sans(fontSize: 8.5, fontWeight: FontWeight.w600, color: CoffeaColors.amberText, letterSpacing: 0.4),
              ),
            ),
        ],
      ),
    );
  }
}

class _PillsModelos extends StatelessWidget {
  final List<String> seleccionados;
  final ValueChanged<String>? onToggle;
  const _PillsModelos({required this.seleccionados, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final modelo in kTodosLosModelos) ...[
          Expanded(child: _PillModelo(modelo: modelo, activo: seleccionados.contains(modelo), onTap: onToggle == null ? null : () => onToggle!(modelo))),
          if (modelo != kTodosLosModelos.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _PillModelo extends StatelessWidget {
  final String modelo;
  final bool activo;
  final VoidCallback? onTap;
  const _PillModelo({required this.modelo, required this.activo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: activo ? CoffeaColors.espresso : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          border: activo ? null : Border.all(color: CoffeaColors.espresso.withValues(alpha: 0.14)),
        ),
        child: Text(
          modelo,
          style: CoffeaTextStyles.sans(
            fontSize: 11,
            fontWeight: activo ? FontWeight.w600 : FontWeight.w500,
            color: activo ? CoffeaColors.hueso : CoffeaColors.inkFaint,
          ),
        ),
      ),
    );
  }
}

class _BotonEjecutar extends StatelessWidget {
  final int nVariables;
  final bool habilitado;
  final bool cargando;
  final VoidCallback onTap;
  const _BotonEjecutar({required this.nVariables, required this.habilitado, required this.cargando, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [CoffeaColors.hueso.withValues(alpha: 0), CoffeaColors.hueso.withValues(alpha: 0.94), CoffeaColors.hueso],
          stops: const [0, 0.34, 1],
        ),
      ),
      child: InkWell(
        onTap: habilitado ? onTap : null,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: habilitado ? CoffeaColors.terracota : CoffeaColors.terracota.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(15),
          ),
          child: cargando
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(
                  'Ejecutar ajuste · $nVariables variable${nVariables == 1 ? '' : 's'}',
                  style: CoffeaTextStyles.sans(fontSize: 13.5, fontWeight: FontWeight.w600, color: const Color(0xFFFFF6F2)),
                ),
        ),
      ),
    );
  }
}
