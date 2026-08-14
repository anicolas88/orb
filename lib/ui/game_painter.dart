import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/bricks.dart';
import '../core/field.dart';
import '../core/game.dart';
import '../core/palette.dart';
import '../core/pixel_font.dart';

/// Dibuja la partida entera, en clave 16 bits: degrade de fondo, ladrillos
/// con bisel, pelota con brillo, luces y sombras. El campo ocupa toda la
/// pantalla; todos los numeros estan en unidades logicas del juego.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.game,
    required this.palette,
    required this.time,
    this.crt = true,
  });

  final BreakoutGame game;
  final Palette palette;

  /// Segundos desde que arranco la pantalla, para animaciones continuas.
  final double time;

  final bool crt;

  Field get field => game.field;

  // --- Caches estaticos -----------------------------------------------
  //
  // El painter se reconstruye en cada frame, pero el degrade del fondo, la
  // vineta y las scanlines solo dependen del tamano y la paleta. Crearlos
  // por frame generaba basura constante y, en los momentos de mucha accion,
  // pausas visibles del recolector (feedback del user en el iPhone).

  static Shader? _bgShader;
  static String _bgKey = '';

  static ui.Picture? _crtPicture;
  static String _crtKey = '';

  Shader _backgroundShader(Rect screen) {
    final key = '${palette.id}:${screen.height.toStringAsFixed(1)}';
    if (_bgKey != key) {
      _bgShader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.bgTop, palette.bgBottom],
      ).createShader(screen);
      _bgKey = key;
    }
    return _bgShader!;
  }

  ui.Picture _crtOverlay(Rect screen) {
    final key = screen.height.toStringAsFixed(1);
    if (_crtKey != key) {
      final recorder = ui.PictureRecorder();
      final c = Canvas(recorder);
      final line = Paint()..color = const Color(0x0A000000);
      for (var y = 0.0; y < screen.height; y += 3) {
        c.drawRect(Rect.fromLTWH(0, y, Field.width, 1.2), line);
      }
      c.drawRect(
        screen,
        Paint()
          ..shader = const RadialGradient(
            radius: 1.0,
            colors: [Color(0x00000000), Color(0x26000000)],
            stops: [0.7, 1.0],
          ).createShader(screen),
      );
      _crtPicture = recorder.endRecording();
      _crtKey = key;
    }
    return _crtPicture!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / Field.width;
    canvas.save();
    canvas.scale(scale);

    final screen = Rect.fromLTWH(0, 0, Field.width, field.height);
    canvas.clipRect(screen);

    _drawBackground(canvas, screen);

    canvas.save();
    if (game.shake > 0) {
      final s = game.shake * game.shake * 4.5;
      canvas.translate(sin(time * 71) * s, cos(time * 103) * s * 0.7);
    }

    _drawDeathLine(canvas);
    _drawBricks(canvas);
    _drawParticles(canvas);
    _drawCapsules(canvas);
    _drawServeHint(canvas);
    _drawRing(canvas);
    for (final ball in game.balls) {
      _drawBall(canvas, ball);
    }
    _drawPops(canvas);

    // Destello al romper: un golpe de luz cortito sobre toda la escena.
    if (game.flash > 0) {
      canvas.drawRect(
        screen,
        Paint()..color = Colors.white.withValues(alpha: 0.06 * game.flash),
      );
    }

    canvas.restore();

    _drawHud(canvas);
    _drawOverlay(canvas);
    if (crt) _drawCrt(canvas, screen);

    canvas.restore();
  }

  // --- Fondo --------------------------------------------------------------

  void _drawBackground(Canvas canvas, Rect screen) {
    canvas.drawRect(screen, Paint()..shader = _backgroundShader(screen));

    // Dos capas de estrellas que derivan a velocidades distintas: el
    // parallax barato que hacia profundo a un fondo de 16 bits.
    _drawStars(canvas, seed: 5, count: 26, speed: 2.2, size: 1.0, alpha: 0.14);
    _drawStars(canvas, seed: 11, count: 14, speed: 4.6, size: 1.6, alpha: 0.22);
  }

  void _drawStars(
    Canvas canvas, {
    required int seed,
    required int count,
    required double speed,
    required double size,
    required double alpha,
  }) {
    final rng = Random(seed);
    final paint = Paint()..color = palette.text.withValues(alpha: alpha);
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * Field.width;
      final base = rng.nextDouble() * field.height;
      final y = field.top +
          ((base + time * speed) % (field.playHeight + 8)) -
          4;
      canvas.drawRect(Rect.fromLTWH(x, y, size, size), paint);
    }
  }

  // --- Escena -----------------------------------------------------------

  /// Linea punteada al fondo: por aca se pierde la pelota.
  void _drawDeathLine(Canvas canvas) {
    final paint = Paint()..color = palette.accent.withValues(alpha: 0.55);
    final y = field.height - 2.4;
    for (var x = 1.5; x < Field.width; x += 9) {
      canvas.drawRect(Rect.fromLTWH(x, y, 4.5, 1.4), paint);
    }
  }

  void _drawBricks(Canvas canvas) {
    for (final brick in game.bricks) {
      if (!brick.alive) continue;
      final base = palette.rows[brick.colorIndex % palette.rows.length];
      final r = brick.rect;

      if (brick.hits > 1) {
        // Blindado: placa oscura con el nucleo del color de la fila. Cuando
        // le queda un golpe pasa a ladrillo comun: el aviso de que ya cae.
        canvas.drawRect(r, Paint()..color = Palette.darken(base, 0.45));
        canvas.drawRect(r.deflate(1.8), Paint()..color = base);
        canvas.drawRect(
          Rect.fromLTWH(r.left + 1.8, r.top + 1.8, r.width - 3.6, 1.2),
          Paint()..color = Palette.lighten(base, 0.3),
        );
      } else {
        canvas.drawRect(r, Paint()..color = base);
        // Bisel 16 bits: luz arriba, sombra abajo.
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top, r.width, 1.4),
          Paint()..color = Palette.lighten(base, 0.4),
        );
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.bottom - 1.6, r.width, 1.6),
          Paint()..color = Palette.darken(base, 0.35),
        );
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top, 1.2, r.height),
          Paint()..color = Palette.lighten(base, 0.2),
        );
      }

      // Los que traen capsula titilan: un destello que invita a apuntarles.
      if (brick.power != null) {
        final twinkle = (sin(time * 5 + r.left * 0.7) + 1) / 2;
        canvas.drawCircle(
          Offset(r.right - 2.6, r.top + 2.6),
          1.1,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35 + twinkle * 0.6),
        );
      }
    }
  }

  void _drawCapsules(Canvas canvas) {
    for (final c in game.capsules) {
      final (letter, color) = switch (c.type) {
        PowerType.multibola => ('M', palette.accent),
        PowerType.aroGigante => ('G', palette.ring),
        PowerType.lenta => ('L', palette.rows[4 % palette.rows.length]),
      };
      final rect = Rect.fromCenter(
        center: c.pos,
        width: PowerUp.radius * 2.6,
        height: PowerUp.radius * 2,
      );
      final rrect =
          RRect.fromRectAndRadius(rect, Radius.circular(PowerUp.radius));
      canvas.drawRRect(
        rrect.shift(const Offset(0, 1.2)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawRRect(rrect, Paint()..color = Palette.darken(color, 0.35));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(1.3),
          Radius.circular(PowerUp.radius - 1),
        ),
        Paint()..color = color,
      );
      // Brillo superior, como en los ladrillos.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(rect.left + 2, rect.top + 1.4, rect.width - 4, 1.6),
          const Radius.circular(1),
        ),
        Paint()..color = Palette.lighten(color, 0.5),
      );
      PixelFont.drawCentered(
        canvas,
        letter,
        c.pos.dx,
        c.pos.dy - PixelFont.height(1.4) / 2,
        1.4,
        Palette.darken(color, 0.65),
      );
    }
  }

  void _drawParticles(Canvas canvas) {
    for (final p in game.particles) {
      final alpha = (p.life / Particle.lifetime).clamp(0.0, 1.0);
      final color = palette.rows[p.colorIndex % palette.rows.length];
      canvas.drawRect(
        Rect.fromCenter(center: p.pos, width: 2.2, height: 2.2),
        Paint()..color = color.withValues(alpha: alpha * 0.9),
      );
    }
  }

  /// Invitacion al saque: halo pulsante alrededor de la pelota quieta.
  void _drawServeHint(Canvas canvas) {
    if (game.phase != GamePhase.ready) return;
    final pulse = 1 + sin(time * 5) * 0.18;
    canvas.drawCircle(
      game.ballPos,
      BreakoutGame.ballRadius + 5.5 * pulse,
      Paint()
        ..color = palette.accent.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      game.ballPos,
      BreakoutGame.ballRadius + 10 * pulse,
      Paint()
        ..color = palette.accent.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    _shadowText(
      canvas,
      'TOCÁ LA PELOTA',
      Field.width / 2,
      game.ballPos.dy - 42,
      1.6,
      palette.text,
    );
  }

  void _drawRing(Canvas canvas) {
    final v = game.ringVisibility;
    if (v <= 0.01) return;

    final r = game.paddleRadius * (1 + (1 - v) * 0.25);
    final center = game.paddlePos;
    final alpha = v;

    // Sombra proyectada: despega el aro del fondo.
    canvas.drawCircle(
      center + const Offset(0, 1.6),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = field.mm(1.2) + game.paddleFlash * 2.4,
    );
    // Cuerpo del aro con borde oscuro e interior claro: volumen 16 bits.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = Palette.darken(palette.ring, 0.45).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = field.mm(1.5) + game.paddleFlash * 2.4,
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = palette.ring.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = field.mm(0.9) + game.paddleFlash * 1.6,
    );
    // Reflejo en el arco superior.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -2.3,
      1.2,
      false,
      Paint()
        ..color = Palette.lighten(palette.ring, 0.55).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = field.mm(0.35),
    );
    // Cruz al centro, para saber donde esta el centro exacto bajo el dedo.
    final crossPaint =
        Paint()..color = palette.ring.withValues(alpha: 0.5 * alpha);
    canvas.drawRect(
      Rect.fromCenter(center: center, width: 7, height: 1.4),
      crossPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(center: center, width: 1.4, height: 7),
      crossPaint,
    );
  }

  void _drawBall(Canvas canvas, Ball ball) {
    const r = BreakoutGame.ballRadius;

    // Estela: a la velocidad de los niveles altos, sin estela no se sigue.
    canvas.drawCircle(
      ball.pos - ball.vel * 0.030,
      r * 0.45,
      Paint()..color = palette.ball.withValues(alpha: 0.15),
    );
    canvas.drawCircle(
      ball.pos - ball.vel * 0.015,
      r * 0.7,
      Paint()..color = palette.ball.withValues(alpha: 0.32),
    );

    // Esfera sombreada: contorno oscuro, cuerpo, y el puntito de brillo que
    // toda pelota de 16 bits llevaba arriba a la izquierda.
    canvas.drawCircle(
      ball.pos,
      r + 0.8,
      Paint()..color = Palette.darken(palette.ball, 0.55),
    );
    canvas.drawCircle(ball.pos, r, Paint()..color = palette.ball);
    canvas.drawCircle(
      ball.pos + Offset(-r * 0.35, -r * 0.35),
      r * 0.34,
      Paint()..color = Colors.white,
    );
  }

  // --- Marcador ---------------------------------------------------------

  void _drawHud(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, Field.width, Field.hudHeight),
      Paint()..color = palette.panel,
    );
    // Filo de luz en el borde inferior del panel.
    canvas.drawRect(
      const Rect.fromLTWH(0, Field.hudHeight - 1.2, Field.width, 1.2),
      Paint()..color = Palette.lighten(palette.panel, 0.25),
    );

    _shadowLeftText(canvas, '${game.score}', 6, 6, 2.2, palette.text);
    _shadowText(
      canvas,
      'NIVEL ${game.level}',
      Field.width / 2,
      8,
      1.5,
      palette.text.withValues(alpha: 0.8),
    );

    for (var i = 0; i < BreakoutGame.startLives; i++) {
      final alive = i < game.lives;
      final x = Field.width - 7 - (BreakoutGame.startLives - 1 - i) * 10;
      final center = Offset(x, 11);
      if (alive) {
        canvas.drawCircle(
          center,
          3.2,
          Paint()..color = Palette.darken(palette.accent, 0.4),
        );
        canvas.drawCircle(center, 2.5, Paint()..color = palette.accent);
        canvas.drawCircle(
          center + const Offset(-0.8, -0.8),
          0.8,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      } else {
        canvas.drawCircle(
          center,
          2.8,
          Paint()
            ..color = palette.text.withValues(alpha: 0.25)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    }

    // Cuanto falta para limpiar la pantalla.
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        Field.hudHeight - 2.4,
        Field.width * game.clearedFraction,
        2.4,
      ),
      Paint()..color = palette.accent,
    );
  }

  // --- Carteles ---------------------------------------------------------

  void _drawOverlay(Canvas canvas) {
    switch (game.phase) {
      case GamePhase.lifeLost:
        _banner(canvas, game.lives == 1 ? 'ÚLTIMA' : 'QUEDAN ${game.lives}');
      case GamePhase.levelClear:
        _banner(canvas, '¡NIVEL ${game.level + 1}!');
      case GamePhase.gameOver:
        canvas.drawRect(
          Rect.fromLTWH(0, 0, Field.width, field.height),
          Paint()..color = palette.bgTop.withValues(alpha: 0.9),
        );
      case GamePhase.ready:
      case GamePhase.playing:
        break;
    }
  }

  void _banner(Canvas canvas, String label) {
    const scale = 3.2;
    final w = PixelFont.width(label, scale) + 30;
    final h = PixelFont.height(scale) + 18;
    final rect = Rect.fromCenter(
      center: Offset(Field.width / 2, field.height * 0.44),
      width: w,
      height: h,
    );

    // Panel con sombra y borde de luz, no una franja cruda.
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(2.5));
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.drawRRect(rrect, Paint()..color = palette.panel);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Palette.lighten(palette.panel, 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    _shadowText(
      canvas,
      label,
      Field.width / 2,
      rect.top + 9,
      scale,
      palette.accent,
    );
  }

  void _drawPops(Canvas canvas) {
    for (final p in game.pops) {
      final alpha = (p.life / ScorePop.lifetime).clamp(0.0, 1.0);
      final color = p.text.contains('X') ? palette.accent : palette.text;
      _shadowText(
        canvas,
        p.text,
        p.pos.dx.clamp(16.0, Field.width - 16.0),
        p.pos.dy,
        1.5,
        color.withValues(alpha: alpha),
      );
    }
  }

  // --- Texto con sombra --------------------------------------------------

  void _shadowText(
    Canvas canvas,
    String text,
    double centerX,
    double top,
    double scale,
    Color color,
  ) {
    PixelFont.drawCentered(
      canvas,
      text,
      centerX + scale * 0.5,
      top + scale * 0.5,
      scale,
      Colors.black.withValues(alpha: 0.5 * (color.a)),
    );
    PixelFont.drawCentered(canvas, text, centerX, top, scale, color);
  }

  void _shadowLeftText(
    Canvas canvas,
    String text,
    double left,
    double top,
    double scale,
    Color color,
  ) {
    PixelFont.draw(
      canvas,
      text,
      Offset(left + scale * 0.5, top + scale * 0.5),
      scale,
      Colors.black.withValues(alpha: 0.5),
    );
    PixelFont.draw(canvas, text, Offset(left, top), scale, color);
  }

  // --- Filtro CRT -------------------------------------------------------

  void _drawCrt(Canvas canvas, Rect screen) {
    // Mucho mas sutil que en la era de 4 colores: un velo, no una persiana.
    // Grabado una sola vez y re-dibujado como Picture: son ~115 rectangulos
    // que no cambian nunca.
    canvas.drawPicture(_crtOverlay(screen));
  }

  @override
  bool shouldRepaint(GamePainter old) => true;
}
