import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Brass stick dice with a gather, hand toss, and damped settling animation.
class DiceAnimationWidget extends StatefulWidget {
  static const tossDuration = Duration(milliseconds: 1300);

  final int rollValue;
  final int die1;
  final int die2;
  final bool isRolling;
  final VoidCallback? onAnimationComplete;
  final VoidCallback? onTap;
  final bool canRoll;
  final bool showPrompt;
  final double? width;
  final double? height;
  final Color? accentColor;

  const DiceAnimationWidget({
    super.key,
    required this.rollValue,
    this.die1 = 0,
    this.die2 = 0,
    required this.isRolling,
    this.onAnimationComplete,
    this.onTap,
    this.canRoll = false,
    this.showPrompt = true,
    this.width,
    this.height,
    this.accentColor,
  });

  @override
  State<DiceAnimationWidget> createState() => _DiceAnimationWidgetState();
}

class _DiceAnimationWidgetState extends State<DiceAnimationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _gleamAnim;

  int _die1 = 0;
  int _die2 = 0;
  bool _isRolling = false;
  bool _hasSettled = false;
  bool _showGleam = false;
  Timer? _gleamTimer;
  Offset _dragTravel = Offset.zero;
  List<int> _heldFaces = [0, 0];
  final math.Random _visualRandom = math.Random();
  double _tossLean = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: DiceAnimationWidget.tossDuration,
    );

    _gleamAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.85, 1.0, curve: Curves.easeOut),
    ));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isRolling = false;
          _hasSettled = true;
          _showGleam = true;
        });
        widget.onAnimationComplete?.call();
        // Reset gleam after a moment
        _gleamTimer?.cancel();
        _gleamTimer = Timer(const Duration(milliseconds: 800), () {
          if (mounted) {
            setState(() => _showGleam = false);
          }
        });
      }
    });

    _initializeDice();

    if (widget.isRolling) {
      _startRolling();
    }
  }

  void _initializeDice() {
    if (widget.die1 != 0 || widget.die2 != 0) {
      _die1 = widget.die1;
      _die2 = widget.die2;
      _hasSettled = true;
    } else if (widget.rollValue > 0) {
      _deriveDiceFromRollValue(widget.rollValue);
      _hasSettled = true;
    } else {
      _die1 = 0;
      _die2 = 0;
      _hasSettled = false;
    }
  }

  void _deriveDiceFromRollValue(int value) {
    switch (value) {
      case 1:
        _die1 = 0;
        _die2 = 1;
        break;
      case 2:
        _die1 = 1;
        _die2 = 1;
        break;
      case 3:
        _die1 = 1;
        _die2 = 2;
        break;
      case 4:
        _die1 = 2;
        _die2 = 2;
        break;
      case 5:
        _die1 = 2;
        _die2 = 3;
        break;
      case 6:
        _die1 = 3;
        _die2 = 3;
        break;
      case 12:
        _die1 = 0;
        _die2 = 0;
        break;
      default:
        _die1 = 0;
        _die2 = 0;
    }
  }

  @override
  void didUpdateWidget(DiceAnimationWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRolling && !oldWidget.isRolling) {
      _heldFaces = [_die1, _die2];
      _initializeDice();
      _startRolling();
      return;
    }
    if (!widget.isRolling && oldWidget.isRolling && _isRolling) {
      _controller.stop();
      _isRolling = false;
    }
    if (widget.die1 != oldWidget.die1 ||
        widget.die2 != oldWidget.die2 ||
        widget.rollValue != oldWidget.rollValue) {
      _initializeDice();
    }
  }

  void _startRolling() {
    _gleamTimer?.cancel();
    setState(() {
      _isRolling = true;
      _tossLean = _visualRandom.nextDouble() * .16 - .08;
      _hasSettled = false;
      _showGleam = false;
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _gleamTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.canRoll && !_isRolling
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: widget.canRoll && !_isRolling ? widget.onTap : null,
        onPanStart: widget.canRoll && !_isRolling
            ? (_) => _dragTravel = Offset.zero
            : null,
        onPanUpdate: widget.canRoll && !_isRolling
            ? (details) => _dragTravel += details.delta
            : null,
        onPanEnd: widget.canRoll && !_isRolling
            ? (details) {
                if (details.velocity.pixelsPerSecond.distance > 180 ||
                    _dragTravel.distance > 18) widget.onTap?.call();
              }
            : null,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double containerW = widget.width ?? 320.0;
            final double containerH = widget.height ?? 115.0;
            final activeHighlight = widget.canRoll && !_isRolling;
            final rimColor = activeHighlight
                ? (widget.accentColor ?? const Color(0xFFF5CD54))
                : const Color(0xFFD4AF37).withValues(alpha: 0.35);
            final stage = Container(
              key: const ValueKey('dice-stage'),
              width: containerW,
              height: containerH,
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment(0, -0.25),
                  radius: 1.1,
                  colors: [
                    Color(0xFF214B3E),
                    Color(0xFF132E25),
                    Color(0xFF0D201A),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: activeHighlight
                      ? const Color(0xFFF5CD54)
                      : const Color(0xFFD4AF37).withValues(alpha: 0.35),
                  width: activeHighlight ? 1.8 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: activeHighlight
                        ? rimColor.withValues(alpha: 0.35)
                        : Colors.black.withValues(alpha: 0.45),
                    blurRadius: activeHighlight ? 12 : 8,
                    spreadRadius: activeHighlight ? 1.5 : 0.5,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _buildDiceRods(),
                ],
              ),
            );
            return Column(mainAxisSize: MainAxisSize.min, children: [
              stage,
              if (widget.showPrompt) _buildFeedback(),
            ]);
          },
        ),
      ),
    );
  }

  // A pair is gathered, shaken, released, then lands with diminishing rebounds.
  // Contact timing matches assets/audio/brass_toss.wav (see generator script).
  Widget _buildDiceRods() {
    final t = _isRolling ? _controller.value : 1.0;
    return FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 320,
          height: 110,
          child: Stack(alignment: Alignment.center, children: [
            for (int stick = 0; stick < 2; stick++) _buildTossedStick(stick, t),
          ]),
        ));
  }

  Widget _buildTossedStick(int stick, double t) {
    final direction = stick == 0 ? -1.0 : 1.0;
    final release = ((t - .18) / .73).clamp(0.0, 1.0);
    final travel = Curves.easeOutCubic.transform(release);
    final gathered = t < .10
        ? 1 - t / .10
        : t < .18
            ? 0.0
            : travel;
    final shake =
        t < .18 ? math.sin(t * 110) * math.sin(math.pi * t / .18) * 4 : 0.0;
    final x = direction * (24 + 42 * gathered) + shake;
    final contact = stick == 0 ? .34 : .38;
    final lift = t >= .18 && t < contact
        ? 30 * math.sin(math.pi * (t - .18) / (contact - .18))
        : 0.0;
    double bounce = 0;
    final contacts =
        stick == 0 ? [.34, .54, .71, .86, .95] : [.38, .61, .78, .91, .98];
    const heights = [13.0, 7.0, 3.0, 1.0];
    for (int i = 0; i < heights.length; i++) {
      if (t >= contacts[i] && t < contacts[i + 1]) {
        bounce = heights[i] *
            math.sin(
                math.pi * (t - contacts[i]) / (contacts[i + 1] - contacts[i]));
      }
    }
    final spin = 6 * math.pi * Curves.easeOutCubic.transform(release);
    final targetFace = stick == 0 ? _die1 : _die2;
    final face = !_isRolling || t >= .91
        ? targetFace
        : t < .18
            ? _heldFaces[stick]
            : ((spin / (math.pi / 2)).floor() + stick + 1) % 4;
    final wobble =
        _isRolling ? math.sin(release * math.pi * 5) * (1 - travel) * .7 : 0.0;
    final angle = direction * (.10 + wobble) + _tossLean;
    return Stack(alignment: Alignment.center, children: [
      _ContactShadow(
          x: x,
          y: 25,
          opacity: (.55 - (lift + bounce) / 100).clamp(.1, .55),
          blurRadius: 4 + (lift + bounce) * .3),
      Transform.translate(
        offset: Offset(x, 5 - lift - bounce),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, .0015)
            ..rotateZ(angle)
            ..rotateX(direction * spin),
          child: _DaayakattaiRod(
              face: face,
              isRolling: _isRolling,
              gleamProgress: _showGleam ? _gleamAnim.value * .18 : 0),
        ),
      ),
    ]);
  }

  Widget _buildFeedback() {
    final rolling = _isRolling || widget.isRolling;
    final label = rolling
        ? 'உருளுகிறது... / Rolling...'
        : _hasSettled || widget.rollValue > 0
            ? _getResultLabel(widget.rollValue > 0
                ? widget.rollValue
                : (_die1 == 0 && _die2 == 0 ? 12 : _die1 + _die2))
            : widget.canRoll
                ? '🎲 தட்டவும் / Tap to Roll'
                : '';
    return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(label,
            key: const ValueKey('dice-feedback'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18, height: 1.5, color: Color(0xFFF5EEDD))));
  }

  String _getResultLabel(int value) {
    switch (value) {
      case 1:
        return '1 - தாயம் (Dhayam)';
      case 2:
        return '2 - இரண்டு (Two)';
      case 3:
        return '3 - மூன்று (Three)';
      case 4:
        return '4 - நான்கு (Four)';
      case 5:
        return '5 - வைகல் (Vaikal)';
      case 6:
        return '6 - ஆறு (Aaru)';
      case 12:
        return '12 - பன்னிரண்டு (Pannirendu)';
      default:
        return '$value';
    }
  }
}

class _ContactShadow extends StatelessWidget {
  final double x;
  final double y;
  final double opacity;
  final double blurRadius;

  const _ContactShadow({
    required this.x,
    required this.y,
    required this.opacity,
    required this.blurRadius,
  });

  @override
  Widget build(BuildContext context) {
    final safeOpacity = opacity.clamp(0.0, 1.0);
    final safeBlur = blurRadius.clamp(1.0, 40.0);

    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      bottom: 0,
      child: IgnorePointer(
        child: Center(
          child: Transform.translate(
            offset: Offset(x, y),
            child: Container(
              width: 100,
              height: 20,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.elliptical(50, 10)),
                gradient: RadialGradient(
                  colors: [
                    Colors.black.withOpacity(safeOpacity * 0.6),
                    Colors.transparent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(safeOpacity * 0.4),
                    blurRadius: safeBlur,
                    spreadRadius: safeBlur * 0.5,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DaayakattaiRod extends StatelessWidget {
  final int face;
  final bool isRolling;
  final double gleamProgress;

  const _DaayakattaiRod({
    required this.face,
    required this.isRolling,
    required this.gleamProgress,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
        child: CustomPaint(
      size: const Size(118, 28),
      painter: _DaayakattaiRodPainter(
        face: face,
        isRolling: isRolling,
        gleamProgress: gleamProgress,
      ),
    ));
  }
}

class _DaayakattaiRodPainter extends CustomPainter {
  final int face;
  final bool isRolling;
  final double gleamProgress;

  _DaayakattaiRodPainter({
    required this.face,
    required this.isRolling,
    required this.gleamProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outline = RRect.fromRectAndRadius(rect, const Radius.circular(3));
    canvas.drawRRect(
        outline,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF0B5),
              Color(0xFFD9B95D),
              Color(0xFFB1872E),
              Color(0xFFF4D98B),
              Color(0xFF765019)
            ],
            stops: [0, .18, .5, .66, 1],
          ).createShader(rect));
    final top = Rect.fromLTWH(3, 2, size.width - 6, size.height * .60);
    canvas.drawRRect(
        RRect.fromRectAndRadius(top, const Radius.circular(2)),
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFF6E2A0),
                Color(0xFFBA923D),
                Color(0xFFE8CC7D)
              ]).createShader(top));
    canvas.drawLine(
        Offset(4, size.height * .67),
        Offset(size.width - 4, size.height * .67),
        Paint()
          ..color = const Color(0xFF86601F)
          ..strokeWidth = .8);
    canvas.drawRRect(
        outline.deflate(.6),
        Paint()
          ..color = const Color(0xFFEDCF7D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    // Recessed dark pips remain visible on the reflective brass face.
    for (int pip = 0; pip < face; pip++) {
      final center =
          Offset(size.width * (pip + 1) / (face + 1), size.height * .37);
      canvas.drawCircle(center, 3.8, Paint()..color = const Color(0xFF5A3B13));
      canvas.drawCircle(center + const Offset(.4, .6), 2.6,
          Paint()..color = const Color(0xFF251F15));
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: 4.2),
          0,
          math.pi,
          false,
          Paint()
            ..color = const Color(0xFFFFEEAF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7);
    }
    if (gleamProgress > 0) {
      canvas.drawRRect(outline,
          Paint()..color = Colors.white.withValues(alpha: gleamProgress));
    }
  }

  @override
  bool shouldRepaint(covariant _DaayakattaiRodPainter oldDelegate) {
    return oldDelegate.face != face ||
        oldDelegate.isRolling != isRolling ||
        oldDelegate.gleamProgress != gleamProgress;
  }
}
