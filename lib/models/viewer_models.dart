// models/avatar_config.dart
// ignore_for_file: avoid_print

import 'package:path/path.dart' as path;

/// Representa la configuración completa de un avatar Live2D, incluyendo
/// sus rutas de archivos, animaciones disponibles y expresiones faciales.
class AvatarConfig {
  static bool debug = true;

  final String id;
  final String displayName;
  final String modelPath; // ruta al .model3.json
  final FramingConfig framing;
  final Map<String, MotionInfo> motions;
  final Map<String, String> expressions;

  const AvatarConfig({
    required this.id,
    required this.displayName,
    required this.modelPath,
    required this.framing,
    required this.motions,
    required this.expressions,
  });

  /// Crea una instancia básica de AvatarConfig a partir de la ruta de un archivo.
  /// Extrae el nombre del archivo para usarlo como identificador y nombre visual.
  factory AvatarConfig.fromJson(Map<String, dynamic> json, String filePath) {
    final fileName = path.basenameWithoutExtension(filePath).split('.').first;

    if (debug) print('AvatarConfig: Generando instancia para $fileName');

    return AvatarConfig(
      id: fileName,
      displayName: fileName.toUpperCase(),
      modelPath: filePath,
      framing: FramingConfig.fromJson({}), // Usamos un encuadre por defecto
      motions: {},
      expressions: {},
    );
  }

  @override
  String toString() =>
      'AvatarConfig(id: $id, name: $displayName, path: $modelPath)';
}

/// Define la información necesaria para ejecutar una animación (Motion) de Cubism,
/// como su grupo, prioridad y si debe reproducirse en bucle.
class MotionInfo {
  final String group;
  final int? index;
  final bool loop;
  final int priority;
  final String? file;

  const MotionInfo({
    required this.group,
    this.index,
    required this.loop,
    required this.priority,
    this.file,
  });

  /// Crea un objeto MotionInfo desde un mapa JSON proveniente de la estructura de Cubism.
  factory MotionInfo.fromJson(Map<String, dynamic> json) {
    return MotionInfo(
      group: json['group'] ?? '',
      index: json['index'],
      loop: json['loop'] ?? false,
      priority: json['priority'] ?? 1,
      file: json['file'],
    );
  }

  /// Permite crear una copia del objeto modificando solo el estado del bucle.
  MotionInfo copyWith({bool? loop}) {
    return MotionInfo(
      group: group,
      index: index,
      loop: loop ?? this.loop,
      priority: priority,
      file: file,
    );
  }
}

/// Define cómo debe encuadrarse el modelo en el lienzo (canvas), incluyendo
/// el zoom, márgenes y alineación en los ejes X e Y.
class FramingConfig {
  final Map<String, double> target;
  final double alignX;
  final double alignY;
  final double margin;
  final double zoom;
  final double offsetXRel;
  final double offsetYRel;
  final int offsetXPx;
  final int offsetYPy;
  final String mode;

  const FramingConfig({
    required this.target,
    required this.alignX,
    required this.alignY,
    required this.margin,
    required this.zoom,
    required this.offsetXRel,
    required this.offsetYRel,
    required this.offsetXPx,
    required this.offsetYPy,
    required this.mode,
  });

  /// Parsea la configuración de encuadre. Si el JSON está vacío o incompleto,
  /// asigna valores por defecto que garantizan que el modelo sea visible.
  factory FramingConfig.fromJson(Map<String, dynamic> json) {
    final targetMap = json['target'] as Map<String, dynamic>? ?? {};
    return FramingConfig(
      target: {
        'x0': (targetMap['x0'] ?? 0.2).toDouble(),
        'y0': (targetMap['y0'] ?? 0.28).toDouble(),
        'x1': (targetMap['x1'] ?? 0.8).toDouble(),
        'y1': (targetMap['y1'] ?? 0.75).toDouble(),
      },
      alignX: (json['alignX'] ?? 0.5).toDouble(),
      alignY: (json['alignY'] ?? 0.5).toDouble(),
      margin: (json['margin'] ?? 0.04).toDouble(),
      zoom: (json['zoom'] ?? 1.0).toDouble(),
      offsetXRel: (json['offsetXRel'] ?? 0.0).toDouble(),
      offsetYRel: (json['offsetYRel'] ?? 0.0).toDouble(),
      offsetXPx: (json['offsetXPx'] ?? 0) as int,
      offsetYPy: (json['offsetYPx'] ?? 0) as int,
      mode: json['mode'] ?? 'cover',
    );
  }

  /// Convierte la configuración a un mapa JSON para ser enviado al WebView (JavaScript).
  Map<String, dynamic> toJson() {
    return {
      'target': target,
      'alignX': alignX,
      'alignY': alignY,
      'margin': margin,
      'zoom': zoom,
      'offsetXRel': offsetXRel,
      'offsetYRel': offsetYRel,
      'offsetXPx': offsetXPx,
      'offsetYPy': offsetYPy,
      'mode': mode,
    };
  }
}
