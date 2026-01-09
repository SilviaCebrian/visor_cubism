// ui/viewer_page.dart
// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:visor_cubism/models/viewer_models.dart';
import '../core/file_loader.dart';
import '../models/motion_engine.dart';
import 'controls_panel.dart';

// Providers para la gestión de estado con Riverpod
final motionEngineProvider = Provider<MotionEngine>((ref) {
  final engine = MotionEngine();
  ref.onDispose(engine.dispose);
  return engine;
});

final avatarConfigProvider = StateProvider<AvatarConfig?>((ref) => null);
final basePathProvider = StateProvider<String?>((ref) => null);
final selectedMotionProvider = StateProvider<String?>((ref) => null);
final isLoopingProvider = StateProvider<bool>((ref) => false);

/// Página principal del visor. Gestiona la interfaz de usuario, la carga de modelos
/// y la disposición de los paneles de control y el visor Live2D.
class MotionViewerPage extends ConsumerStatefulWidget {
  const MotionViewerPage({super.key});

  @override
  ConsumerState<MotionViewerPage> createState() => _MotionViewerPageState();
}

class _MotionViewerPageState extends ConsumerState<MotionViewerPage> {
  bool _loading = false;

  // Variable para activar logs de la interfaz de usuario
  static bool debug = true;

  @override
  void initState() {
    super.initState();
    // Inicializamos el motor después del primer frame para asegurar que el contexto existe
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initEngine();
    });
  }

  /// Inicializa el motor de comunicación con el WebView.
  Future<void> _initEngine() async {
    final engine = ref.read(motionEngineProvider);
    await engine.init();
  }

  /// Dispara el selector de carpetas nativo y, si es válido, carga el avatar
  /// actualizando el estado global de la aplicación.
  Future<void> _loadAvatar() async {
    final result = await FileLoader.pickAvatarFolder();

    if (result != null) {
      final engine = ref.read(motionEngineProvider);

      if (debug) {
        print("UI: Cargando avatar -> ${result.config.displayName}");
        print("UI: Ruta relativa del modelo -> ${result.config.modelPath}");
      }

      setState(() => _loading = true);

      try {
        // 1. Vinculamos el servidor a la carpeta física y cargamos el modelo en JS
        await engine.loadAvatarConfig(result.config, result.basePath);

        // 2. Actualizamos los providers de estado
        ref.read(avatarConfigProvider.notifier).state = result.config;
        ref.read(basePathProvider.notifier).state = result.basePath;
      } catch (e) {
        if (debug) print("UI: Error cargando avatar -> $e");
      } finally {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(avatarConfigProvider);
    final engine = ref.watch(motionEngineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live2D Motion Viewer'),
        actions: [
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.folder_open),
            tooltip: 'Cargar Avatar',
            onPressed: _loading ? null : _loadAvatar,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: config == null
          ? _buildEmptyState() // Estado inicial cuando no hay avatar cargado
          : Row(
              children: [
                // Panel lateral de controles (animaciones y expresiones)
                SizedBox(width: 350, child: ControlsPanel(config: config)),

                // Visor del modelo renderizado en el WebView
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.grey[100],
                    child: Center(
                      child: AspectRatio(
                        aspectRatio:
                            9 / 16, // Formato vertical estándar de modelos
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(20),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: engine
                                .view, // Widget del WebView de MotionEngine
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  /// Construye la vista de bienvenida que explica cómo cargar un modelo
  /// e incluye una imagen de ejemplo con efecto Hero.
  Widget _buildEmptyState() {
    return Center(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.folder_open,
                size: 80,
                color: Theme.of(context).colorScheme.primary.withAlpha(100),
              ),
              const SizedBox(height: 24),
              Text(
                'Selecciona una carpeta de avatar',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: MediaQuery.sizeOf(context).width / 4,
                child: Text(
                  'La carpeta a cargar es la runtime, en la imagen de al lado tienes cómo se estructura el interior.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _loading ? null : _loadAvatar,
                icon: const Icon(Icons.folder_open),
                label: const Text('Seleccionar carpeta'),
              ),
            ],
          ),
          // Imagen con Hero que permite ver la estructura de carpetas en pantalla completa
          GestureDetector(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) {
                return const DetalleImagen(
                    tag: 'logo_hero', asset: 'assets/ejemplo_carpeta.png');
              }));
            },
            child: Hero(
              tag: 'logo_hero',
              child: Image.asset(
                'assets/ejemplo_carpeta.png',
                width: MediaQuery.sizeOf(context).width / 2,
                height: MediaQuery.sizeOf(context).height / 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pantalla secundaria para visualizar imágenes en tamaño completo con fondo oscuro.
class DetalleImagen extends StatelessWidget {
  final String tag;
  final String asset;

  const DetalleImagen({super.key, required this.tag, required this.asset});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Hero(
            tag: tag,
            child: Image.asset(
              asset,
              fit: BoxFit.contain,
              width: MediaQuery.of(context).size.width,
            ),
          ),
        ),
      ),
    );
  }
}
