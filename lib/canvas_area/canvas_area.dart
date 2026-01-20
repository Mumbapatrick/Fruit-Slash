import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/animation.dart';
import '../widgets/circular_game_button.dart';
import 'models/audio_manager.dart';
import 'models/fruit.dart';
import 'models/fruit_part.dart';
import 'models/touch_slice.dart';
import 'slice_painter.dart';

class FruitWave {
  final List<Fruit> fruits;
  bool sliced = false;
  FruitWave(this.fruits);
}

class CanvasArea extends StatefulWidget {
  final AudioManager audioManager;
  const CanvasArea({super.key, required this.audioManager});

  @override
  State<CanvasArea> createState() => _CanvasAreaState();
}

class _CanvasAreaState extends State<CanvasArea> with WidgetsBindingObserver {
  int _score = 0;
  int _bestScore = 0;
  int _lives = 3;

  bool _gameStarted = false;
  bool _showSplash = true;
  bool _disposed = false;
  bool _showEndScreen = false;
  bool _paused = false;

  String _endScreenTitle = "GAME OVER";
  Color _gradientStart = const Color(0xffED8F03);
  Color _gradientEnd = const Color(0xffFFB75E);

  TouchSlice? _touchSlice;
  final List<Fruit> _fruits = [];
  final List<FruitPart> _fruitParts = [];
  final List<FruitWave> _waves = [];

  Timer? _idleTimer;
  late ConfettiController _confettiController;

  final List<String> _splashTexts = ["READY", "GO!"];
  final Duration _slideDuration = const Duration(milliseconds: 600);
  final Duration _visibleDuration = const Duration(milliseconds: 1000);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    _loadBestScore();
    _startGame();
    _tick();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _bestScore = prefs.getInt('best_score') ?? 0);
  }

  Future<void> _saveBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('best_score', _bestScore);
  }

  @override
  void dispose() {
    _disposed = true;
    _confettiController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      widget.audioManager.pauseAll();
    } else if (state == AppLifecycleState.resumed &&
        _gameStarted &&
        !_paused) {
      if (widget.audioManager.musicOn) widget.audioManager.playGameMusic();
    }
  }

  void _startIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(minutes: 2), () {
      if (!_gameStarted && widget.audioManager.musicOn) {
        widget.audioManager.playGameMusic();
      }
    });
  }

  Future<void> _startGame() async {
    if (_disposed) return;

    setState(() {
      _showSplash = true;
      _showEndScreen = false;
      _paused = false;
      _gameStarted = false;
      _lives = 3;
      _score = 0;
      _fruits.clear();
      _fruitParts.clear();
      _waves.clear();
    });

    final totalSplashDuration =
        (_slideDuration + _visibleDuration) * _splashTexts.length;
    await Future.delayed(totalSplashDuration);

    if (_disposed) return;

    setState(() {
      _showSplash = false;
      _gameStarted = true;
    });

    widget.audioManager.pauseAll();
    if (widget.audioManager.musicOn) widget.audioManager.playGameMusic();
  }

  void _tick() async {
    if (_disposed) return;
    if (_paused || !_gameStarted) {
      await Future.delayed(const Duration(milliseconds: 30));
      if (!_disposed) _tick();
      return;
    }

    setState(() {
      for (Fruit fruit in List.from(_fruits)) fruit.applyGravity();
      for (FruitPart part in _fruitParts) part.applyGravity();

      for (FruitWave wave in List.from(_waves)) {
        if (wave.fruits.every((f) => f.position.dy > MediaQuery.of(context).size.height)) {
          _waves.remove(wave);
          if (!wave.sliced) {
            _lives--;
            widget.audioManager.playLostLife();
            if (_lives <= 0) _showEndScreenLogic();
          }
          wave.fruits.forEach(_fruits.remove);
        }
      }

      if (Random().nextDouble() > 0.97) _spawnFruitWave();
    });

    await Future.delayed(const Duration(milliseconds: 30));
    if (!_disposed) _tick();
  }

  void _spawnFruitWave() {
    int count = 1 + Random().nextInt(3);
    List<Fruit> waveFruits = [];
    double screenWidth = MediaQuery.of(context).size.width;

    for (int i = 0; i < count; i++) {
      double xPos = Random().nextDouble() * (screenWidth - 100);
      waveFruits.add(Fruit(
        position: Offset(xPos, -80),
        width: 80,
        height: 80,
        additionalForce: Offset(
          (Random().nextDouble() - 0.5) * 3,
          Random().nextDouble() * 10 + 2,
        ),
        rotation: Random().nextDouble() / 3 - 0.16,
      ));
    }

    _waves.add(FruitWave(waveFruits));
    _fruits.addAll(waveFruits);
  }

  void _checkCollision() {
    if (_touchSlice == null) return;
    _startIdleTimer();

    for (FruitWave wave in _waves) {
      for (Fruit fruit in List.from(wave.fruits)) {
        if (fruit.sliced) continue;
        for (Offset point in _touchSlice!.pointsList) {
          if (fruit.isPointInside(point)) {
            fruit.sliced = true;
            wave.sliced = true;
            _turnFruitIntoParts(fruit);
            _fruits.remove(fruit);
            _score += 10;
            widget.audioManager.playSword();
            if (_score > _bestScore) _bestScore = _score;
            break;
          }
        }
      }
    }
  }

  void _turnFruitIntoParts(Fruit hit) {
    final left = FruitPart(
      position: Offset(hit.position.dx - hit.width / 8, hit.position.dy),
      width: hit.width / 2,
      height: hit.height,
      isLeft: true,
      gravitySpeed: hit.gravitySpeed,
      additionalForce: Offset(hit.additionalForce.dx - 1, hit.additionalForce.dy + 3),
      rotation: hit.rotation,
    );
    final right = FruitPart(
      position: Offset(hit.position.dx + hit.width / 4 + hit.width / 8, hit.position.dy),
      width: hit.width / 2,
      height: hit.height,
      isLeft: false,
      gravitySpeed: hit.gravitySpeed,
      additionalForce: Offset(hit.additionalForce.dx + 1, hit.additionalForce.dy + 3),
      rotation: hit.rotation,
    );

    _fruitParts.addAll([left, right]);
  }

  void _showEndScreenLogic() {
    if (_disposed) return;

    bool isNewBest = _score >= _bestScore;
    if (isNewBest) _bestScore = _score;

    setState(() {
      _showEndScreen = true;
      _endScreenTitle = isNewBest ? "CONGRATULATIONS!" : "GAME OVER";
      _gradientStart = isNewBest ? Colors.greenAccent : const Color(0xffED8F03);
      _gradientEnd = isNewBest ? Colors.teal : const Color(0xffFFB75E);
      _gameStarted = false;
      _paused = false;
    });

    if (isNewBest) {
      _saveBestScore();
      _confettiController.play(); // 🎉 Play confetti when new record achieved
    }

    widget.audioManager.pauseAll();

    if (_endScreenTitle == "CONGRATULATIONS!") {
      if (widget.audioManager.musicOn) {
        widget.audioManager
          .playCrowdCheer(); // 🎉 Crowd cheer for win
      }
    } else {
      if (widget.audioManager.musicOn) {
        widget.audioManager
          .playGameOver(); // 💀 Game over
      }
    }

    _startIdleTimer();
  }
    // ---------------- END SCREEN ----------------
  Widget _buildEndScreen() {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_gradientStart, _gradientEnd],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirection: pi / 2,
            emissionFrequency: 0.05,
            numberOfParticles: 30,
            gravity: 0.3,
            colors: const [Colors.yellow, Colors.red, Colors.green, Colors.blue],
          ),
        ),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: -1, end: 0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.elasticOut,
            builder: (context, value, child) =>
                Transform.translate(offset: Offset(0, value * 300), child: child),
            child: Card(
              color: Colors.black.withOpacity(0.85),
              elevation: 20,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
              margin: const EdgeInsets.symmetric(horizontal: 24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _endScreenTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'SuperMario',
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: _endScreenTitle == "CONGRATULATIONS!"
                            ? Colors.yellowAccent
                            : Colors.redAccent,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      "Score: $_score\nBest: $_bestScore",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'SuperMario',
                        fontSize: 22,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularGameButton(
                          label: _endScreenTitle == "CONGRATULATIONS!"
                              ? "PLAY AGAIN"
                              : "RESTART",
                          assetPath: 'assets/melon_uncut.png',
                          ringColor: Colors.greenAccent.shade400,
                          size: 100,
                          fontSize: 10,
                          onPressed: () {
                            setState(() {
                              _showEndScreen = false;
                              _paused = false;
                            });
                            _confettiController.stop();
                            _startGame();
                          },
                        ),
                        const SizedBox(width: 35),
                        CircularGameButton(
                          label: "EXIT",
                          assetPath: 'assets/melon_cut.png',
                          ringColor: Colors.redAccent.shade400,
                          size: 100,
                          fontSize: 10,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Other builders unchanged ----------
  Widget _buildUIOverlay() => Positioned.fill(
    child: SafeArea(
      child: Stack(
        children: [
          Positioned(
            right: 16,
            top: 16,
            child: Text('Score: $_score',
                style: const TextStyle(
                    fontFamily: 'SuperMario',
                    fontSize: 24,
                    color: Colors.white,
                    fontWeight: FontWeight.bold)),
          ),
          Positioned(
            right: 16,
            top: 48,
            child: Text('Best: $_bestScore',
                style: const TextStyle(
                    fontFamily: 'SuperMario',
                    fontSize: 20,
                    color: Colors.yellowAccent,
                    fontWeight: FontWeight.bold)),
          ),
          Positioned(
            left: 16,
            top: 16,
            child: Row(
              children: List.generate(3, (i) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    i < _lives ? Icons.star : Icons.star_border,
                    color:
                    i < _lives ? Colors.blue : Colors.redAccent,
                    size: 28,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildSplash() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_splashTexts.length, (i) {
        return PopupText(
          key: ValueKey(DateTime.now().millisecondsSinceEpoch + i),
          text: _splashTexts[i],
          style: const TextStyle(
            fontFamily: 'SuperMario',
            fontSize: 70,
            color: Colors.greenAccent,
            fontWeight: FontWeight.bold,
          ),
          slideDuration: _slideDuration,
          visibleDuration: _visibleDuration,
          delay: Duration(
            milliseconds: i *
                (_slideDuration.inMilliseconds +
                    _visibleDuration.inMilliseconds),
          ),
        );
      }),
    ),
  );

  Container _getBackground() => Container(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        stops: [0.2, 1.0],
        colors: [Color(0xffFFB75E), Color(0xffED8F03)],
      ),
    ),
  );

  Widget _getSlice() => _touchSlice == null
      ? const SizedBox()
      : CustomPaint(
    size: Size.infinite,
    painter:
    SlicePainter(pointsList: _touchSlice!.pointsList, fruits: _fruits),
  );

  List<Widget> _getFruits() => _fruits
      .map(
        (f) => Positioned(
      top: f.position.dy,
      left: f.position.dx,
      child: Transform.rotate(
        angle: f.rotation * pi * 2,
        child: Image.asset('assets/melon_uncut.png',
            height: 80, fit: BoxFit.fitHeight),
      ),
    ),
  )
      .toList();

  List<Widget> _getFruitParts() => _fruitParts
      .map(
        (p) => Positioned(
      top: p.position.dy,
      left: p.position.dx,
      child: Transform.rotate(
        angle: p.rotation * pi * 2,
        child: Image.asset(
          p.isLeft
              ? 'assets/melon_cut.png'
              : 'assets/melon_cut_right.png',
          height: 80,
          fit: BoxFit.fitHeight,
        ),
      ),
    ),
  )
      .toList();

  Widget _getGestureDetector() => GestureDetector(
    onScaleStart: (d) {
      if (!_paused && _gameStarted) {
        _touchSlice = TouchSlice(pointsList: [d.localFocalPoint]);
      }
    },
    onScaleUpdate: (d) {
      if (_paused || _touchSlice == null) return;
      if (_touchSlice!.pointsList.length > 16)
        _touchSlice!.pointsList.removeAt(0);
      _touchSlice!.pointsList.add(d.localFocalPoint);
      _checkCollision();
    },
    onScaleEnd: (_) => _touchSlice = null,
  );

  Future<bool> _onWillPop() async {
    if (_showEndScreen) return true;

    if (_gameStarted && !_paused) {
      setState(() => _paused = true);
      widget.audioManager.pauseAll();

      final result = await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: Colors.black.withOpacity(0.85),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text("Pause Menu",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: const Text("Do you want to continue, restart, or exit?",
              style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, "continue"),
              child: const Text("CONTINUE",
                  style: TextStyle(color: Colors.greenAccent)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, "restart"),
              child: const Text("RESTART",
                  style: TextStyle(color: Colors.orangeAccent)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, "exit"),
              child:
              const Text("EXIT", style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      );

      if (result == "continue") {
        setState(() => _paused = false);
        if (widget.audioManager.musicOn) widget.audioManager.playGameMusic();
        return false;
      } else if (result == "restart") {
        await _startGame();
        return false;
      } else if (result == "exit") {
        Navigator.of(context).pop();
        return false;
      } else {
        setState(() => _paused = false);
        if (widget.audioManager.musicOn) widget.audioManager.playGameMusic();
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Stack(
        children: [
          _getBackground(),
          if (_gameStarted && !_paused) ...[
            _getSlice(),
            ..._getFruitParts(),
            ..._getFruits(),
          ],
          _getGestureDetector(),
          _buildUIOverlay(),
          if (_showSplash) _buildSplash(),
          if (_showEndScreen) _buildEndScreen(),
        ],
      ),
    );
  }
}
