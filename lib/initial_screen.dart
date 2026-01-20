import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'canvas_area/canvas_area.dart';
import 'widgets/circular_game_button.dart';
import 'canvas_area/models/audio_manager.dart';

/// 🎮 Initial Screen (Main Menu)
class InitialScreen extends StatefulWidget {
  final AudioManager audioManager;

  const InitialScreen({super.key, required this.audioManager});

  @override
  State<InitialScreen> createState() => _InitialScreenState();
}

class _InitialScreenState extends State<InitialScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Timer _fruitTimer;
  final List<_FallingFruit> _fruits = [];
  final Random _random = Random();
  bool _showNotification = true; // ✅ "NEW BEST!" shows briefly on start
  late AudioManager audioManager;

  final List<String> _melonImages = [
    'assets/melon_uncut.png',
    'assets/melon_cut.png',
    'assets/melon_cut_right.png',
  ];

  @override
  void initState() {
    super.initState();
    audioManager = widget.audioManager;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _startFallingFruits();

    // 🎵 Start music immediately if on
    Future.delayed(const Duration(milliseconds: 300), () {
      if (audioManager.musicOn) audioManager.playBackground();
    });

    // Hide "NEW BEST!" after a few seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showNotification = false);
    });
  }

  void _startFallingFruits() {
    _fruitTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (!mounted) return;
      setState(() {
        _fruits.add(
          _FallingFruit(
            image: _melonImages[_random.nextInt(_melonImages.length)],
            x: _random.nextDouble(),
            y: -0.1,
            speed: 2 + _random.nextDouble() * 2,
            rotation: _random.nextDouble() * 2 * pi,
          ),
        );
        if (_fruits.length > 8) _fruits.removeAt(0);
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _fruitTimer.cancel();
    super.dispose();
  }

  // ⚙️ Settings with fast toggle updates
  void _openSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black87,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Settings',
                style: TextStyle(
                  fontFamily: 'SuperMario',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),

              // 🎵 Music toggle
              SwitchListTile(
                value: audioManager.musicOn,
                onChanged: (val) {
                  setState(() => audioManager.musicOn = val);
                  Future.microtask(() => audioManager.toggleMusic());
                },
                title: const Text(
                  'Music',
                  style: TextStyle(
                    fontFamily: 'SuperMario',
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                secondary: const Icon(Icons.music_note, color: Colors.white),
              ),

              // 🔊 Sound effects toggle
              SwitchListTile(
                value: audioManager.sfxOn,
                onChanged: (val) {
                  setState(() => audioManager.sfxOn = val);
                  Future.microtask(() => audioManager.toggleSfx());
                },
                title: const Text(
                  'Sound Effects',
                  style: TextStyle(
                    fontFamily: 'SuperMario',
                    color: Colors.white,
                    fontSize: 18,
                  ),
                ),
                secondary: const Icon(Icons.volume_up, color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          /// 🌅 Background
          Image.asset('assets/background.png', fit: BoxFit.cover),
          Container(color: Colors.black.withOpacity(0.4)),

          /// 🍉 Falling fruits animation
          ..._fruits.map((fruit) {
            final progress = _controller.value;
            final yPos = (fruit.speed * 400 * progress) % size.height;
            final xPos = (fruit.x * size.width) + sin(progress * pi * 2) * 30;

            return Positioned(
              left: xPos,
              top: yPos,
              child: Opacity(
                opacity: 1 - progress * 0.6,
                child: Transform.rotate(
                  angle: fruit.rotation + progress * pi * 2,
                  child: Image.asset(fruit.image, width: 80, height: 80),
                ),
              ),
            );
          }),

          /// 🏷 Title + Buttons
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 80),
              AnimatedBuilder(
                animation: _controller,
                builder: (_, __) => Transform.scale(
                  scale: 1 + 0.05 * sin(_controller.value * 2 * pi),
                  child: Text(
                    'FRUIT SLASH',
                    style: TextStyle(
                      fontFamily: 'SuperMario',
                      fontSize: 52,
                      fontWeight: FontWeight.bold,
                      color: Colors.orangeAccent.shade200,
                      letterSpacing: 3,
                      shadows: [
                        Shadow(
                          color: Colors.yellowAccent.withOpacity(
                            0.6 + 0.3 * sin(_controller.value * pi),
                          ),
                          blurRadius: 25,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 100),

              // 🎮 Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularGameButton(
                    label: "START",
                    assetPath: "assets/melon_uncut.png",
                    ringColor: Colors.greenAccent.shade400,
                    onPressed: () {
                      audioManager.pauseAll();
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          transitionDuration: const Duration(milliseconds: 800),
                          pageBuilder: (_, __, ___) =>
                              CanvasArea(audioManager: audioManager),
                          transitionsBuilder: (_, animation, __, child) =>
                              FadeTransition(opacity: animation, child: child),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 60),
                  CircularGameButton(
                    label: "SETTINGS",
                    assetPath: "assets/melon_cut.png",
                    ringColor: Colors.blueAccent.shade400,
                    onPressed: _openSettings,
                  ),
                ],
              ),
            ],
          ),

          /// 🟠 "NEW BEST!" notification
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600),
            top: _showNotification ? size.height * 0.2 : -100,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 600),
              opacity: _showNotification ? 1 : 0,
              child: Center(
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.shade100.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.yellow.withOpacity(0.6),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: const Text(
                    "NEW BEST!",
                    style: TextStyle(
                      fontFamily: 'SuperMario',
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown,
                      letterSpacing: 2,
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
}

/// 🍉 Fruit model
class _FallingFruit {
  final String image;
  final double x;
  final double y;
  final double speed;
  final double rotation;

  _FallingFruit({
    required this.image,
    required this.x,
    required this.y,
    required this.speed,
    required this.rotation,
  });
}
