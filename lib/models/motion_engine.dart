// core/motion_engine.dart
// ignore_for_file: avoid_print

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_windows/webview_windows.dart';
import 'package:visor_cubism/core/local_server.dart';
import 'package:visor_cubism/models/viewer_models.dart';

class MotionEngine {
  final _controller = WebviewController();
  late final LocalAssetServer _server;
  bool _initialized = false;
  bool _jsReady = false;

  // Variable para controlar los logs de comunicación entre Dart y el WebView de JS
  static bool debug = true;

  final _readyController = StreamController<bool>.broadcast();
  Stream<bool> get readiness => _readyController.stream;

  /// Inicializa el servidor local y el controlador del WebView.
  /// Configura la escucha de mensajes provenientes de JavaScript para confirmar que el visor está listo.
  Future<void> init() async {
    if (_initialized) return;

    _server = LocalAssetServer();
    await _server.start();

    await _controller.initialize();
    await _controller.setBackgroundColor(Colors.transparent);

    _controller.webMessage.listen((message) {
      final msg = message.toString().replaceAll('"', '').trim();
      if (debug) print('--- [JS Message]: $msg ---');
      if (msg == 'ready' || msg == 'html-alive') {
        _jsReady = true;
        _readyController.add(true);
      }
    });

    await _controller.loadUrl('${_server.baseUri}/index.html');
    _initialized = true;
  }

  // --- CARGA DE AVATAR ---

  /// Configura la ruta de la carpeta del avatar en el servidor y envía la orden al WebView
  /// para cargar el archivo .model3.json correspondiente.
  Future<void> loadAvatarConfig(AvatarConfig config, String basePath) async {
    _server.selectedFolderPath = basePath;

    // Quitamos cualquier barra al final para que las rutas relativas funcionen
    final String baseUrl = _server.baseUri.replaceAll(RegExp(r'/$'), '');

    String modelRelativePath = config.modelPath;
    final modelUrl = "$baseUrl/${modelRelativePath.replaceAll('\\', '/')}";

    if (debug) {
      print('--- CARGANDO MODELO ---');
      print('URL base: $baseUrl');
      print('URL completa: $modelUrl');
    }

    while (!_jsReady) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    await _runJs('window.Assistant.load("$modelUrl")');
    // Esperamos un poco más para que el layout de Windows se asiente
    await Future.delayed(const Duration(milliseconds: 500));
    await refreshSize();
  }

  // --- MÉTODOS DE LA API ---

  /// Ejecuta un script de emergencia en el WebView para re-centrar y escalar el modelo
  /// en caso de que no sea visible tras la carga inicial.
  Future<void> forceRedraw() async {
    if (debug) print('Aplicando rescate visual al modelo...');
    await _runJs('''
    if (window.Assistant && window.Assistant.model) {
      const model = window.Assistant.model;
      const app = window.Assistant.app;
      
      const scale = (window.innerHeight / model.height) * 0.5;
      model.scale.set(scale);
      
      model.x = window.innerWidth / 2;
      model.y = window.innerHeight / 2;
      model.anchor.set(0.5, 0.5);
      
      model.alpha = 1;
      
      console.log("Rescate visual aplicado: Escala " + scale);
    }
  ''');
  }

  /// Envía una petición al WebView para reproducir una animación (motion) específica
  /// basada en su grupo (ej: 'Idle', 'TapBody') e índice.
  Future<void> playMotion({
    required String group,
    int index = 0,
    bool loop = false,
    int? priority = 1,
  }) async {
    final Map<String, dynamic> data = {
      'group': group,
      'index': index,
      'loop': loop,
      'priority': priority,
    };

    final String cfg = jsonEncode(data);
    if (debug) print('Enviando Motion a JS: $cfg');

    await _runJs('window.Assistant.playMotion($cfg)');
  }

  /// Activa o desactiva el seguimiento del puntero del ratón por parte de los ojos y cabeza del modelo.
  Future<void> toggleMouseTracking(bool enabled) async {
    final jsCode = 'window.Assistant.setMouseTracking($enabled)';
    if (debug) print('Ejecutando JS Tracking: $jsCode');
    await _runJs(jsCode);
  }

  /// Cambia la expresión facial del modelo (ej: 'F01', 'F02') mediante una llamada a la API del visor.
  Future<void> setExpression(String name) async {
    if (debug) print('Cambiando expresión a: $name');
    await _runJs('window.Assistant.setExpression("$name")');
  }

  /// Aplica los parámetros de encuadre (framing) definidos en Dart al entorno de renderizado en JS.
  Future<void> applyFraming(FramingConfig framing) async {
    final json = jsonEncode(framing.toJson());
    if (debug) print('Aplicando Framing: $json');
    await _runJs('window.Assistant.setFramingConfig($json)');
  }

  /// Fuerza al modelo a mirar hacia unas coordenadas de pantalla específicas (X, Y).
  Future<void> lookAt(double x, double y) async {
    await _runJs('window.Assistant.lookAt($x, $y)');
  }

  // --- UTILIDADES ---

  /// Indica al motor de renderizado (PixiJS) que el tamaño del contenedor ha cambiado
  /// y re-centra el modelo en el nuevo canvas.
  Future<void> refreshSize() async {
    await _runJs('''
    if(window.Assistant && window.Assistant.app) {
        window.Assistant.app.resize();
        const model = window.Assistant.model;
        if(model) {
            model.x = window.innerWidth / 2;
            model.y = window.innerHeight / 2;
        }
    }
  ''');
  }

  /// Método privado para ejecutar código JavaScript de forma segura dentro del WebView.
  Future<void> _runJs(String code) async {
    if (!_initialized) return;
    try {
      await _controller.executeScript(code);
    } catch (e) {
      if (debug) print('Error ejecutando JS: $e');
    }
  }

  /// Devuelve el Widget del WebView listo para ser insertado en el árbol de Flutter.
  Widget get view => Webview(_controller);

  /// Cierra los flujos de datos, el servidor y libera los recursos del controlador de WebView.
  void dispose() {
    if (debug) print('Cerrando MotionEngine...');
    _readyController.close();
    _server.stop();
    _controller.dispose();
  }
}
