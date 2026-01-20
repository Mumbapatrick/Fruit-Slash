import 'package:flutter/material.dart';
import 'dart:math';
import 'curved_text_painter.dart';
import '../canvas_area/models/audio_manager.dart'; // ✅ Import your global AudioManager

class CircularGameButton extends StatefulWidget {
  final String label;
  final String assetPath;
  final Color ringColor;
  final VoidCallback onPressed;
  final double size;
  final double fontSize;

  const CircularGameButton({
    super.key,
    required this.label,
    required this.assetPath,
    required this.ringColor,
    required this.onPressed,
    this.size = 120,
    this.fontSize = 14,
  });

  @override
  State<CircularGameButton> createState() => _CircularGameButtonState();
}

class _CircularGameButtonState extends State<CircularGameButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  final _audio = AudioManager(); // ✅ Use shared AudioManager instance
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  // --- Handle button press animation and sound ---
  void _onTapDown(TapDownDetails d) {
    setState(() => _pressed = true);
  }

  Future<void> _onTapUp(TapUpDetails d) async {
    setState(() => _pressed = false);

    // ✅ Play appropriate button sound through AudioManager
    if (widget.label.toLowerCase() == "exit") {
      await _audio.playExit();
    } else {
      await _audio.playButton();
    }

    // Call actual button logic
    widget.onPressed();
  }

  void _onTapCancel() => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final ring = widget.ringColor;
    final double size = widget.size;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0, // bounce effect
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutBack,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                // Outer glowing ring
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-0.3, -0.3),
                      radius: 1.0,
                      colors: [
                        ring.withOpacity(0.95),
                        ring.withOpacity(0.7),
                        Colors.black.withOpacity(0.35),
                      ],
                      stops: const [0.0, 0.7, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.45),
                        blurRadius: 8,
                        offset: const Offset(3, 4),
                      ),
                    ],
                  ),
                ),

                // Inner rotating icon
                Container(
                  width: size * 0.68,
                  height: size * 0.68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withOpacity(0.18),
                        Colors.black.withOpacity(0.25),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: RotationTransition(
                    turns: Tween<double>(begin: 0, end: 1).animate(_anim),
                    child: Image.asset(
                      widget.assetPath,
                      width: size * 0.45,
                      height: size * 0.45,
                    ),
                  ),
                ),

                // Border ring
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ring.withOpacity(0.9), width: 6),
                  ),
                ),

                // Animated curved text around button
                AnimatedBuilder(
                  animation: _anim,
                  builder: (context, child) {
                    return SizedBox(
                      width: size,
                      height: size,
                      child: CustomPaint(
                        painter: CurvedTextPainter(
                          text: widget.label.toUpperCase(),
                          color: Colors.white,
                          shadowColor: Colors.black.withOpacity(0.7),
                          fontSize: size * 0.10,
                          rotation: _anim.value * 2 * pi,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Bottom text label (SuperMario font)
            SizedBox(
              width: size * 0.9,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'SuperMario',
                    fontSize: widget.fontSize,
                    color: widget.ringColor,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
