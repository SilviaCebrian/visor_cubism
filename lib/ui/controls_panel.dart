// ui/controls_panel.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:visor_cubism/models/viewer_models.dart';
import 'viewer_page.dart';

class ControlsPanel extends ConsumerStatefulWidget {
  final AvatarConfig config;

  const ControlsPanel({super.key, required this.config});

  @override
  ConsumerState<ControlsPanel> createState() => _ControlsPanelState();
}

class _ControlsPanelState extends ConsumerState<ControlsPanel> {
  bool _followMouse = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _playMotion(String motionKey) async {
    final engine = ref.read(motionEngineProvider);
    final isLooping = ref.read(isLoopingProvider);
    ref.read(selectedMotionProvider.notifier).state = motionKey;

    final motionInfo = widget.config.motions[motionKey];

    if (motionInfo != null) {
      await engine.playMotion(
        group: motionInfo.group,
        index: motionInfo.index ?? 0,
        loop: isLooping,
        priority: motionInfo.priority,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedMotion = ref.watch(selectedMotionProvider);
    final isLooping = ref.watch(isLoopingProvider);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 10),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.control_camera,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.config.displayName,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        widget.config.id,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Loop Control
                Card(
                  child: SwitchListTile(
                    title: const Text('Reproducción en bucle'),
                    subtitle: const Text('Repetir animación automáticamente'),
                    value: isLooping,
                    onChanged: (value) {
                      ref.read(isLoopingProvider.notifier).state = value;
                    },
                    secondary: const Icon(Icons.repeat),
                  ),
                ),

                const SizedBox(height: 16),
                Card(
                  child: SwitchListTile(
                    secondary: Icon(
                      _followMouse ? Icons.mouse : Icons.mouse_outlined,
                      color: _followMouse
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    title: const Text("Seguir Ratón"),
                    subtitle: const Text("El modelo mira hacia el cursor"),
                    value: _followMouse,
                    onChanged: (bool value) async {
                      setState(() {
                        _followMouse = value;
                      });

                      // USA ESTO PARA ESTAR SEGURO:
                      final engine = ref.read(motionEngineProvider);
                      await engine.toggleMouseTracking(value);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                // Motions predefinidos
                if (widget.config.motions.isNotEmpty) ...[
                  Text(
                    'Animaciones predefinidas',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.config.motions.entries.map((entry) {
                    final isSelected = selectedMotion == entry.key;
                    return Card(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      child: ListTile(
                        leading: Icon(
                          Icons.play_circle_outline,
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        title: Text(entry.key),
                        subtitle: Text(
                          'Grupo: ${entry.value.group}${entry.value.index != null ? ' #${entry.value.index}' : ''}',
                        ),
                        trailing: entry.value.loop
                            ? const Icon(Icons.repeat, size: 16)
                            : null,
                        onTap: () => _playMotion(entry.key),
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
