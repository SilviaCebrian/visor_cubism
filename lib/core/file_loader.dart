// core/file_loader.dart
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:visor_cubism/models/viewer_models.dart';

class FileLoader {
  // Variable para controlar la salida de logs por consola
  static bool debug = true;

  /// Abre un selector de directorios para que el usuario elija la carpeta raíz del modelo Live2D.
  /// Si se selecciona una carpeta, inicia el proceso de carga del avatar.
  static Future<AvatarLoadResult?> pickAvatarFolder() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Selecciona la carpeta del avatar Live2D',
    );

    if (result == null) {
      if (debug) {
        print('FileLoader: Selección de carpeta cancelada por el usuario.');
      }
      return null;
    }

    if (debug) print('FileLoader: Carpeta seleccionada: $result');
    return await loadAvatarFromFolder(result);
  }

  /// Escanea la carpeta seleccionada para encontrar el archivo .model3.json y configurar
  /// automáticamente el avatar, extrayendo sus movimientos, expresiones y configuración de encuadre.
  static Future<AvatarLoadResult> loadAvatarFromFolder(
      String folderPath) async {
    final dir = Directory(folderPath);
    final allFiles = dir.listSync(recursive: true).whereType<File>();

    // 1. Buscamos el archivo .model3.json
    final modelFile = allFiles.firstWhere(
      (f) => f.path.toLowerCase().endsWith('.model3.json'),
      orElse: () {
        if (debug) {
          print(
              'FileLoader: ERROR - No se encontró ningún archivo .model3.json en $folderPath');
        }
        throw Exception('No se encontro el archivo .model3.json');
      },
    );

    if (debug) {
      print('FileLoader: Archivo de modelo encontrado: ${modelFile.path}');
    }

    // 2. Leemos el contenido del model3 para sacar las motions
    final String content = await modelFile.readAsString();
    final Map<String, dynamic> cubismData = jsonDecode(content);

    // 3. Extraemos las Motions del formato de Cubism
    final Map<String, MotionInfo> extractedMotions = {};
    if (cubismData['FileReferences']?['Motions'] != null) {
      final motionsJson =
          cubismData['FileReferences']['Motions'] as Map<String, dynamic>;

      motionsJson.forEach((groupName, itemList) {
        if (itemList is List && itemList.isNotEmpty) {
          // Cogemos el primer archivo de cada grupo (ej: Idle, Sad, Happy)
          final firstMotion = itemList.first;
          extractedMotions[groupName.toLowerCase()] = MotionInfo(
            group: groupName,
            index: 0,
            file: firstMotion['File'] ?? '',
            loop: false,
            priority: 1,
          );
        }
      });
      if (debug) {
        print(
            'FileLoader: Se han extraído ${extractedMotions.length} grupos de animaciones.');
      }
    }

    // 4. Extraemos las Expressions (si las hay)
    final Map<String, String> extractedExpressions = {};
    final List? expressionsList = cubismData['FileReferences']?['Expressions'];
    if (expressionsList != null) {
      for (var exp in expressionsList) {
        final name =
            path.basenameWithoutExtension(exp['File']).split('.').first;
        extractedExpressions[name] = exp['File'];
      }
      if (debug) {
        print(
            'FileLoader: Se han encontrado ${extractedExpressions.length} expresiones.');
      }
    }

    final String relativeModelPath =
        path.relative(modelFile.path, from: folderPath);

    // 5. Creamos la config con valores de framing y las motions de CUBISM
    final config = AvatarConfig(
      id: path.basenameWithoutExtension(modelFile.path),
      displayName: "Modelo Live2D",
      modelPath: relativeModelPath,
      framing: const FramingConfig(
        target: {"x0": 0.2, "y0": 0.4, "x1": 0.8, "y1": 0.73},
        alignX: 0.5,
        alignY: 0.5,
        margin: 0.189,
        zoom: 0.84,
        offsetXRel: 0.0,
        offsetYRel: 0.3600000000000001,
        offsetXPx: 0,
        offsetYPy: 0,
        mode: 'cover',
      ),
      motions: extractedMotions,
      expressions: extractedExpressions,
    );

    return AvatarLoadResult(
      config: config,
      basePath: folderPath,
    );
  }

  /// Abre un selector de archivos para elegir un único archivo de animación (.motion3.json).
  static Future<String?> pickMotionFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      dialogTitle: 'Selecciona un archivo de motion (.motion3.json)',
    );

    if (result == null) {
      if (debug) {
        print('FileLoader: Selección de archivo de animación cancelada.');
      }
    }

    return result?.files.single.path;
  }

  /// Escanea específicamente la subcarpeta "motion" dentro de la base del avatar
  /// para listar todos los archivos de animación disponibles.
  static Future<List<MotionFileInfo>> scanMotionFiles(String basePath) async {
    final motionDir = Directory(path.join(basePath, 'motion'));

    if (!motionDir.existsSync()) {
      if (debug) {
        print('FileLoader: La carpeta "motion" no existe en $basePath');
      }
      return [];
    }

    final motionFiles = motionDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.motion3.json'))
        .map((file) {
      final name = path.basenameWithoutExtension(file.path);
      return MotionFileInfo(
        name: name,
        path: file.path,
        relativePath: path.relative(file.path, from: basePath),
      );
    }).toList();

    if (debug) {
      print(
          'FileLoader: Escaneados ${motionFiles.length} archivos de animación en /motion');
    }
    return motionFiles;
  }
}

class AvatarLoadResult {
  final AvatarConfig config;
  final String basePath;

  const AvatarLoadResult({
    required this.config,
    required this.basePath,
  });
}

class MotionFileInfo {
  final String name;
  final String path;
  final String relativePath;

  const MotionFileInfo({
    required this.name,
    required this.path,
    required this.relativePath,
  });
}
