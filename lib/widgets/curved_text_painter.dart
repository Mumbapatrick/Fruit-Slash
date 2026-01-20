import 'dart:math';
import 'package:flutter/material.dart';

class CurvedTextPainter extends CustomPainter {
  final String text;
  final Color color;
  final Color shadowColor;
  final double fontSize;
  final double rotation; // new animated rotation angle (in radians)

  CurvedTextPainter({
    required this.text,
    required this.color,
    required this.shadowColor,
    required this.fontSize,
    this.rotation = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2.2;

    final textStyle = TextStyle(
      fontFamily: 'SuperMario',
      color: color,
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      shadows: [
        Shadow(
          color: shadowColor,
          blurRadius: 3,
          offset: const Offset(2, 2),
        ),
      ],
    );

    final textPainter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
    )..layout();

    // Draw top semicircle text
    _drawArcText(canvas, center, radius, textPainter, startAngle: rotation);

    // Draw bottom semicircle text (flipped)
    _drawArcText(canvas, center, radius, textPainter,
        startAngle: pi + rotation, flip: true);
  }

  void _drawArcText(Canvas canvas, Offset center, double radius,
      TextPainter textPainter,
      {double startAngle = 0.0, bool flip = false}) {
    final textLength = textPainter.width;
    final anglePerChar = textLength / radius;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(startAngle);

    final chars = text.characters.toList();
    final step = anglePerChar / chars.length;

    for (int i = 0; i < chars.length; i++) {
      final char = chars[i];
      final tp = TextPainter(
        text: TextSpan(text: char, style: textPainter.text!.style),
        textDirection: TextDirection.ltr,
      )..layout();

      final charAngle = -anglePerChar / 2 + i * step;
      canvas.save();
      canvas.rotate(charAngle);
      canvas.translate(0, -radius);
      if (flip) canvas.rotate(pi); // flip text upside down for bottom arc
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CurvedTextPainter oldDelegate) =>
      oldDelegate.text != text ||
          oldDelegate.color != color ||
          oldDelegate.rotation != rotation;
}
