import 'dart:math';

import 'package:flutter/material.dart';

import '../core/palette.dart';

/// Fondo comun de los menus: el mismo degrade y las mismas estrellas que la
/// partida, para que el menu y el juego se sientan una sola cosa.
class Backdrop extends StatelessWidget {
  const Backdrop({super.key, required this.palette, required this.time});

  final Palette palette;
  final double time;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(painter: _BackdropPainter(palette, time)),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.palette, this.time);

  final Palette palette;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    canvas.drawRect(
      screen,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.bgTop, palette.bgBottom],
        ).createShader(screen),
    );

    // Estrellas en dos capas, como en la partida.
    _stars(canvas, size, seed: 5, count: 30, speed: 5, side: 2.2, alpha: 0.14);
    _stars(canvas, size, seed: 11, count: 16, speed: 11, side: 3.4, alpha: 0.24);

    // Ladrillitos de colores a la deriva, muy tenues: el motivo del juego.
    final rng = Random(23);
    for (var i = 0; i < 8; i++) {
      final color = palette.rows[i % palette.rows.length];
      final x = rng.nextDouble() * size.width;
      final drift = 14 + rng.nextDouble() * 10;
      final y = (rng.nextDouble() * size.height + time * drift) % (size.height + 30) - 15;
      canvas.drawRect(
        Rect.fromLTWH(x, y, 26, 12),
        Paint()..color = color.withValues(alpha: 0.10),
      );
    }

    canvas.drawRect(
      screen,
      Paint()
        ..shader = const RadialGradient(
          radius: 1.0,
          colors: [Color(0x00000000), Color(0x33000000)],
          stops: [0.6, 1.0],
        ).createShader(screen),
    );
  }

  void _stars(
    Canvas canvas,
    Size size, {
    required int seed,
    required int count,
    required double speed,
    required double side,
    required double alpha,
  }) {
    final rng = Random(seed);
    final paint = Paint()..color = palette.text.withValues(alpha: alpha);
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = (rng.nextDouble() * size.height + time * speed) % size.height;
      canvas.drawRect(Rect.fromLTWH(x, y, side, side), paint);
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.time != time || old.palette != palette;
}
