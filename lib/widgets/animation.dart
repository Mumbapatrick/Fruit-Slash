import 'package:flutter/material.dart';

class PopupText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final Duration slideDuration;   // Slide up & fade in
  final Duration visibleDuration; // Stay visible
  final Duration delay;           // Start delay

  const PopupText({
    super.key,
    required this.text,
    required this.style,
    this.slideDuration = const Duration(milliseconds: 600),
    this.visibleDuration = const Duration(milliseconds: 1000),
    this.delay = Duration.zero,
  });

  @override
  State<PopupText> createState() => _PopupTextState();
}

class _PopupTextState extends State<PopupText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.slideDuration + widget.visibleDuration,
    );

    // Slide from further bottom
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 2), // start further below
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    // Fade in and fade out
    _fadeAnimation = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.0), weight: widget.slideDuration.inMilliseconds.toDouble()),
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 0.0), weight: widget.visibleDuration.inMilliseconds.toDouble()),
    ]).animate(_controller);

    // Start animation after delay
    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Text(widget.text, style: widget.style),
      ),
    );
  }
}
