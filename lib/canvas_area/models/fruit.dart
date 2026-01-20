import 'dart:ui';
import 'gravitational_object.dart';

class Fruit extends GravitationalObject {
  Fruit({
    required this.width,
    required this.height,
    required super.position,
    super.gravitySpeed = 0.0,
    super.additionalForce = const Offset(0, 0),
    super.rotation = 0.25,
  });

  final double width;
  final double height;

  /// Flag to check if the fruit has already been sliced
  bool sliced = false;

  bool isPointInside(Offset point) {
    return point.dx >= position.dx &&
        point.dx <= position.dx + width &&
        point.dy >= position.dy &&
        point.dy <= position.dy + height;
  }
}
