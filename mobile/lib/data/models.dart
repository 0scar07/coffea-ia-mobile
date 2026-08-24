/// Modelos Dart que reflejan backend/app/schemas.py. `datos` viaja siempre en
/// formato largo (una fila por variable/grupo/dia/replica).
library;

const nombreVariable = <String, String>{
  'altura': 'Altura',
  'biomasa': 'Biomasa total (TDM)',
  'diametro': 'Diámetro del tallo',
  'hojas': 'Número de hojas',
  'area_foliar': 'Área foliar',
};

const unidades = <String, String>{
  'altura': 'cm',
  'biomasa': 'g',
  'diametro': 'mm',
  'hojas': 'unidades',
  'area_foliar': 'cm²',
};

/// Orden editorial de las variables tal como aparecen en el diseño aprobado.
const ordenVariables = ['altura', 'biomasa', 'area_foliar', 'hojas', 'diametro'];

class RegistroLargo {
  final String variable;
  final String grupo;
  final int dat;
  final int replica;
  final double valor;

  const RegistroLargo({
    required this.variable,
    required this.grupo,
    required this.dat,
    required this.replica,
    required this.valor,
  });

  factory RegistroLargo.fromJson(Map<String, dynamic> json) => RegistroLargo(
        variable: json['variable'] as String,
        grupo: json['grupo'] as String,
        dat: json['dat'] as int,
        replica: json['replica'] as int,
        valor: (json['valor'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'variable': variable,
        'grupo': grupo,
        'dat': dat,
        'replica': replica,
        'valor': valor,
      };
}

class DatasetResponse {
  final List<RegistroLargo> datos;
  final String fuente;
  final String cita;
  final List<dynamic> avisosDiasInsuficientes;

  const DatasetResponse({
    required this.datos,
    required this.fuente,
    required this.cita,
    required this.avisosDiasInsuficientes,
  });

  factory DatasetResponse.fromJson(Map<String, dynamic> json) => DatasetResponse(
        datos: (json['datos'] as List).map((e) => RegistroLargo.fromJson(e as Map<String, dynamic>)).toList(),
        fuente: json['fuente'] as String,
        cita: json['cita'] as String? ?? '',
        avisosDiasInsuficientes: json['avisos_dias_insuficientes'] as List? ?? const [],
      );

  Set<String> get variables => datos.map((r) => r.variable).toSet();
}

class ParametroResultado {
  final String nombre;
  final double valor;
  final double ciBajo;
  final double ciAlto;

  const ParametroResultado({required this.nombre, required this.valor, required this.ciBajo, required this.ciAlto});

  factory ParametroResultado.fromJson(Map<String, dynamic> json) => ParametroResultado(
        nombre: json['nombre'] as String,
        valor: (json['valor'] as num).toDouble(),
        ciBajo: (json['ci_bajo'] as num).toDouble(),
        ciAlto: (json['ci_alto'] as num).toDouble(),
      );
}

class CurvaPunto {
  final double t;
  final double y;
  final double? ciBajo;
  final double? ciAlto;

  const CurvaPunto({required this.t, required this.y, this.ciBajo, this.ciAlto});

  factory CurvaPunto.fromJson(Map<String, dynamic> json) => CurvaPunto(
        t: (json['t'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        ciBajo: (json['ci_bajo'] as num?)?.toDouble(),
        ciAlto: (json['ci_alto'] as num?)?.toDouble(),
      );
}

class ResiduoPunto {
  final double dat;
  final double residuo;

  const ResiduoPunto({required this.dat, required this.residuo});

  factory ResiduoPunto.fromJson(Map<String, dynamic> json) => ResiduoPunto(
        dat: (json['dat'] as num).toDouble(),
        residuo: (json['residuo'] as num).toDouble(),
      );
}

/// estado: "ok" | "insuficiente" | "no_convergio" -- nunca se infiere un cuarto
/// estado en el cliente: si el backend no lo manda, es un error, no un default.
class AjusteResultado {
  final String variable;
  final String grupo;
  final String modelo;
  final String estado;
  final int diasDisponibles;
  final int diasRequeridos;
  final double? r2;
  final double? rmse;
  final double? mae;
  final List<ParametroResultado> parametros;
  final List<ResiduoPunto> residuos;
  final List<CurvaPunto> curva;

  const AjusteResultado({
    required this.variable,
    required this.grupo,
    required this.modelo,
    required this.estado,
    required this.diasDisponibles,
    required this.diasRequeridos,
    required this.r2,
    required this.rmse,
    required this.mae,
    required this.parametros,
    required this.residuos,
    required this.curva,
  });

  bool get esOk => estado == 'ok';

  factory AjusteResultado.fromJson(Map<String, dynamic> json) => AjusteResultado(
        variable: json['variable'] as String,
        grupo: json['grupo'] as String,
        modelo: json['modelo'] as String,
        estado: json['estado'] as String,
        diasDisponibles: json['dias_disponibles'] as int,
        diasRequeridos: json['dias_requeridos'] as int,
        r2: (json['r2'] as num?)?.toDouble(),
        rmse: (json['rmse'] as num?)?.toDouble(),
        mae: (json['mae'] as num?)?.toDouble(),
        parametros: (json['parametros'] as List? ?? const [])
            .map((e) => ParametroResultado.fromJson(e as Map<String, dynamic>))
            .toList(),
        residuos:
            (json['residuos'] as List? ?? const []).map((e) => ResiduoPunto.fromJson(e as Map<String, dynamic>)).toList(),
        curva: (json['curva'] as List? ?? const []).map((e) => CurvaPunto.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Map<String, dynamic> toJson() => {
        'variable': variable,
        'grupo': grupo,
        'modelo': modelo,
        'estado': estado,
        'dias_disponibles': diasDisponibles,
        'dias_requeridos': diasRequeridos,
        'r2': r2,
        'rmse': rmse,
        'mae': mae,
        'parametros': parametros
            .map((p) => {'nombre': p.nombre, 'valor': p.valor, 'ci_bajo': p.ciBajo, 'ci_alto': p.ciAlto})
            .toList(),
        'residuos': residuos.map((r) => {'dat': r.dat, 'residuo': r.residuo}).toList(),
        'curva': curva.map((c) => {'t': c.t, 'y': c.y, 'ci_bajo': c.ciBajo, 'ci_alto': c.ciAlto}).toList(),
      };
}

class FitResponse {
  final List<AjusteResultado> resultados;
  const FitResponse({required this.resultados});

  factory FitResponse.fromJson(Map<String, dynamic> json) => FitResponse(
        resultados:
            (json['resultados'] as List).map((e) => AjusteResultado.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

class TTestResultado {
  final double t;
  final double p;
  final bool significativo;
  final double mediaControl;
  final double sdControl;
  final double mediaTratado;
  final double sdTratado;
  final int nControl;
  final int nTratado;

  const TTestResultado({
    required this.t,
    required this.p,
    required this.significativo,
    required this.mediaControl,
    required this.sdControl,
    required this.mediaTratado,
    required this.sdTratado,
    required this.nControl,
    required this.nTratado,
  });

  factory TTestResultado.fromJson(Map<String, dynamic> json) => TTestResultado(
        t: (json['t'] as num).toDouble(),
        p: (json['p'] as num).toDouble(),
        significativo: json['significativo'] as bool,
        mediaControl: (json['media_control'] as num).toDouble(),
        sdControl: (json['sd_control'] as num).toDouble(),
        mediaTratado: (json['media_tratado'] as num).toDouble(),
        sdTratado: (json['sd_tratado'] as num).toDouble(),
        nControl: json['n_control'] as int,
        nTratado: json['n_tratado'] as int,
      );
}
