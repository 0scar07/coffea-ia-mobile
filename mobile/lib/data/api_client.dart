import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import 'models.dart';

class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

/// Resuelve la URL del backend segun donde corre la app:
/// - Web/desktop: localhost directo.
/// - Emulador Android: 10.0.2.2 apunta al localhost de la maquina host.
/// - Simulador iOS: localhost directo funciona.
/// Se puede sobreescribir con --dart-define=API_BASE_URL=http://IP:8000
/// (necesario para probar en un dispositivo fisico en la misma red).
String _resolveBaseUrl() {
  const override = String.fromEnvironment('API_BASE_URL');
  if (override.isNotEmpty) return override;
  if (kIsWeb) return 'http://127.0.0.1:8000';
  try {
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
  } catch (_) {
    // Platform no disponible (p.ej. tests) -- cae al default.
  }
  return 'http://127.0.0.1:8000';
}

class ApiClient {
  final String baseUrl;
  final http.Client _client;

  ApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? _resolveBaseUrl(),
        _client = client ?? http.Client();

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl$path').replace(queryParameters: query);

  /// Envuelve cualquier fallo a nivel de conexion (timeout, connection
  /// refused, host unreachable, etc.) en un ApiException con el mensaje real
  /// del error -- sin esto, un fallo de red que no sea "respuesta HTTP con
  /// error" se perdia silenciosamente y la UI mostraba un mensaje generico
  /// que no decia nada sobre la causa real.
  Future<T> _conRed<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('No se pudo conectar con $baseUrl: $e');
    }
  }

  Future<Map<String, dynamic>> _getJson(String path, [Map<String, String>? query]) async {
    final resp = await _conRed(() => _client.get(_uri(path, query)).timeout(const Duration(seconds: 20)));
    return _decode(resp);
  }

  Future<Map<String, dynamic>> _postJson(String path, Map<String, dynamic> body) async {
    final resp = await _conRed(() => _client
        .post(_uri(path), headers: const {'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 30)));
    return _decode(resp);
  }

  Map<String, dynamic> _decode(http.Response resp) {
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      String detalle = resp.body;
      try {
        final parsed = jsonDecode(resp.body);
        if (parsed is Map && parsed['detail'] != null) detalle = parsed['detail'].toString();
      } catch (_) {
        // el cuerpo no era JSON -- se usa tal cual
      }
      throw ApiException('Error ${resp.statusCode}: $detalle');
    }
    return jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
  }

  Future<DatasetResponse> datosRealesDefault() async {
    final json = await _getJson('/datasets/real/default');
    return DatasetResponse.fromJson(json);
  }

  Future<DatasetResponse> datosSimulados({int? semilla}) async {
    final json = await _postJson('/datasets/simulated', {if (semilla != null) 'semilla': semilla});
    return DatasetResponse.fromJson(json);
  }

  Future<DatasetResponse> subirDatosReales({required List<int> bytes, required String nombreArchivo}) async {
    final resp = await _conRed(() async {
      final request = http.MultipartRequest('POST', _uri('/datasets/real/upload'))
        ..files.add(http.MultipartFile.fromBytes('archivo', bytes, filename: nombreArchivo));
      final streamed = await _client.send(request).timeout(const Duration(seconds: 30));
      return http.Response.fromStream(streamed);
    });
    return DatasetResponse.fromJson(_decode(resp));
  }

  Future<FitResponse> ajustar({
    required List<RegistroLargo> datos,
    required List<String> variables,
    List<String> modelos = const ['Exponencial', 'Logístico', 'Gompertz'],
  }) async {
    final json = await _postJson('/fit', {
      'datos': datos.map((d) => d.toJson()).toList(),
      'variables': variables,
      'modelos': modelos,
    });
    return FitResponse.fromJson(json);
  }

  Future<TTestResultado> ttest({
    required List<RegistroLargo> datos,
    required String variable,
    required int dia,
  }) async {
    final json = await _postJson('/ttest', {
      'datos': datos.map((d) => d.toJson()).toList(),
      'variable': variable,
      'dia': dia,
    });
    return TTestResultado.fromJson(json);
  }

  Future<List<String>> sugerencias({required String fuente}) async {
    final json = await _getJson('/suggestions', {'fuente': fuente});
    return (json['sugerencias'] as List).cast<String>();
  }

  Future<List<int>> reportePdf({
    required List<RegistroLargo> datos,
    required List<AjusteResultado> resultados,
    required List<String> variables,
    required List<String> modelos,
    required String fuente,
    required String etiquetaLote,
    String cita = '',
  }) async {
    final resp = await _conRed(() => _client
        .post(
          _uri('/report/pdf'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'datos': datos.map((d) => d.toJson()).toList(),
            'resultados': resultados.map((r) => r.toJson()).toList(),
            'variables': variables,
            'modelos': modelos,
            'fuente': fuente,
            'etiqueta_lote': etiquetaLote,
            'cita': cita,
          }),
        )
        .timeout(const Duration(seconds: 60)));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      String detalle = resp.body;
      try {
        final parsed = jsonDecode(resp.body);
        if (parsed is Map && parsed['detail'] != null) detalle = parsed['detail'].toString();
      } catch (_) {}
      throw ApiException('Error ${resp.statusCode}: $detalle');
    }
    return resp.bodyBytes;
  }
}
