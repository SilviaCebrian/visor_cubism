// ignore_for_file: avoid_print

import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

class LocalAssetServer {
  HttpServer? _server;
  String? selectedFolderPath;

  // Variable para activar/desactivar los logs de red y estado del servidor
  static bool debug = true;

  int get port => _server?.port ?? 0;
  String get baseUri => 'http://127.0.0.1:$port';

  /// Inicia el servidor HTTP local en una dirección de bucle invertido (localhost)
  /// y asigna un puerto disponible automáticamente.
  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    if (debug) print('[LocalServer] Iniciado en $baseUri');
    _serve();
  }

  /// Escucha continuamente las peticiones entrantes mientras el servidor esté activo.
  void _serve() async {
    await for (HttpRequest request in _server!) {
      _handleRequest(request);
    }
  }

  /// Procesa cada solicitud HTTP. Primero intenta buscar el recurso en la carpeta
  /// externa seleccionada y, si no lo encuentra, lo busca en los assets internos de la app.
  void _handleRequest(HttpRequest request) async {
    String requestPath = Uri.decodeComponent(request.uri.path);
    if (requestPath.startsWith('/')) requestPath = requestPath.substring(1);

    Uint8List? bodyBytes;

    // 1. Intentar Carpeta Externa (Solo si hay una seleccionada)
    if (selectedFolderPath != null && requestPath.isNotEmpty) {
      final String osPath = requestPath.replaceAll('/', p.separator);
      final String fullPath = p.join(selectedFolderPath!, osPath);

      final file = File(fullPath);
      if (await file.exists()) {
        bodyBytes = await file.readAsBytes();
        if (debug) {
          print(
              '[LocalServer] Enviando archivo externo: $requestPath (${bodyBytes.length} bytes)');
        }
      }
    }

    // 2. SIEMPRE intentar Assets si lo de arriba falló (Esto carga el Visor)
    if (bodyBytes == null) {
      final List<String> assetLocations = [
        'assets/live2d_viewer/$requestPath',
        'assets/$requestPath',
      ];

      for (String path in assetLocations) {
        try {
          final data = await rootBundle.load(path);
          bodyBytes = data.buffer.asUint8List();
          if (debug) print('[LocalServer] Enviando archivo de asset: $path');
          break;
        } catch (_) {
          // Si no se encuentra en esta ruta de assets, probamos la siguiente
        }
      }
    }

    // 3. Respuesta con Headers correctos
    if (bodyBytes != null) {
      _setHeaders(request, requestPath);
      request.response.add(bodyBytes);
    } else {
      if (debug) print('[LocalServer] 404 - No encontrado: $requestPath');
      request.response.statusCode = HttpStatus.notFound;
    }
    await request.response.close();
  }

  /// Configura los encabezados HTTP necesarios según la extensión del archivo,
  /// incluyendo el Content-Type correcto y permisos de CORS para evitar bloqueos.
  void _setHeaders(HttpRequest request, String path) {
    request.response.headers.set('Access-Control-Allow-Origin', '*');
    final pLower = path.toLowerCase();

    if (pLower.endsWith('.html')) {
      request.response.headers.contentType = ContentType.html;
    } else if (pLower.endsWith('.js')) {
      request.response.headers
          .set('Content-Type', 'text/javascript; charset=utf-8');
    } else if (pLower.contains('.json')) {
      request.response.headers
          .set('Content-Type', 'application/json; charset=utf-8');
      request.response.headers
          .set('Access-Control-Allow-Origin', '*'); // CRÍTICO para fetch
    } else if (pLower.endsWith('.png')) {
      request.response.headers.contentType = ContentType.parse('image/png');
    } else if (pLower.endsWith('.wasm')) {
      request.response.headers.set('Content-Type', 'application/wasm');
    }
  }

  /// Detiene el servidor y libera el puerto ocupado.
  Future<void> stop() async {
    if (debug) print('[LocalServer] Deteniendo servidor...');
    await _server?.close();
  }
}
