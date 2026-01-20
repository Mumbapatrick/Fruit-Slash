import 'dart:ui';

abstract class GravitationalObject {
  GravitationalObject({
    required this.position,
    this.rotation = 0.0,
    this.gravitySpeed = 0.0,
    Offset? additionalForce,
  }) : additionalForce = additionalForce ?? const Offset(0, 0);

  Offset position;
  double gravitySpeed;
  final double _gravity = 1.0;
  Offset additionalForce;

  double rotation;

  // NEW: flag for danger
  bool isInDanger = false;

  void applyGravity() {
    gravitySpeed += _gravity;
    position = Offset(
      position.dx + additionalForce.dx,
      position.dy + gravitySpeed + additionalForce.dy,
    );

    // Update danger state based on vertical speed
    isInDanger = gravitySpeed + additionalForce.dy > 10;
  }
}

