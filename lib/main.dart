import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'ui/viewer_page.dart';

// el loop no va
// las animaciones como que se concatenan, no se renician paran nose xk y salen las anteriores
void main() {
  runApp(const ProviderScope(child: Live2DMotionViewerApp()));
}

class Live2DMotionViewerApp extends StatelessWidget {
  const Live2DMotionViewerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Live2D Motion Viewer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9A7FBD), // Tu color morado
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F3F8),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      home: const MotionViewerPage(),
    );
  }
}
