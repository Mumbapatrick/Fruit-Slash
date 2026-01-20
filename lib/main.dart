import 'dart:async';
import 'package:flutter/material.dart';
import 'canvas_area/models/audio_manager.dart';
import 'initial_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize AudioManager globally
  final audioManager = AudioManager();
  await audioManager.init();

  runApp(MyApp(audioManager: audioManager));
}

class MyApp extends StatefulWidget {
  final AudioManager audioManager;
  const MyApp({super.key, required this.audioManager});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.audioManager.didChangeAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fruit Slash',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'SuperMario',
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: 'SuperMario',
        ),
      ),
      home: SplashScreen(audioManager: widget.audioManager),
    );
  }
}

/// -----------------------------------------------------------
/// 🍉 CLEAN NATIVE-FRIENDLY SPLASH SCREEN
/// -----------------------------------------------------------
class SplashScreen extends StatefulWidget {
  final AudioManager audioManager;
  const SplashScreen({super.key, required this.audioManager});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // Move to InitialScreen after a short delay
    Timer(const Duration(seconds: 2), _navigateToInitial);
  }

  void _navigateToInitial() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) =>
            InitialScreen(audioManager: widget.audioManager),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final juiceColor = Colors.greenAccent;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // ✨ Game Title
            Text(
              'FRUIT SLASH',
              style: TextStyle(
                fontFamily: 'SuperMario',
                fontSize: 50,
                fontWeight: FontWeight.bold,
                color: juiceColor,
                letterSpacing: 4,
                shadows: [
                  Shadow(
                    color: juiceColor.withOpacity(0.5),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // ⏳ Simple Loading Indicator
            CircularProgressIndicator(
              color: juiceColor,
              strokeWidth: 3,
            ),
            const SizedBox(height: 20),

            Text(
              'Loading...',
              style: TextStyle(
                fontFamily: 'SuperMario',
                fontSize: 18,
                color: juiceColor,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
