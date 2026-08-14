import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'bricks.dart';
import 'field.dart';

enum GamePhase { ready, playing, lifeLost, levelClear, gameOver }

/// Una pelota en juego. Puede haber varias a la vez (multibola).
class Ball {
  Ball(this.pos, this.vel);

  Offset pos;
  Offset vel;
}

/// Capsula de poder cayendo. Se agarra con el aro; si llega abajo, se pierde.
class PowerUp {
  PowerUp({required this.pos, required this.type});

  Offset pos;
  final PowerType type;

  static const double radius = 5.0;
  static const double fallSpeed = 55;
}

/// Esquirla de un ladrillo roto.
class Particle {
  Particle({required this.pos, required this.vel, required this.colorIndex});

  Offset pos;
  Offset vel;

  /// Fila del ladrillo que la origino: hereda su color.
  final int colorIndex;

  double life = lifetime;

  static const double lifetime = 0.45;
}

/// Puntos flotando donde se rompio el ladrillo.
class ScorePop {
  ScorePop({required this.pos, required this.text});

  Offset pos;
  final String text;
  double life = lifetime;

  static const double lifetime = 0.7;
}

/// Breakout con una paleta circular que existe solo mientras el dedo toca.
///
/// Tres cosas lo separan del Breakout de siempre, y las tres son el juego:
///
/// **La paleta es un circulo.** Rebotar contra una superficie curva reparte
/// angulos muchisimo mas variados que una barra plana. Se apunta con el
/// punto de contacto.
///
/// **El aro existe solo mientras tocas.** Aparece donde apoyas el dedo (con
/// una materializacion breve durante la cual no choca: si aparecer fuera
/// instantaneo, "teletransportarse" a defender seria gratis) y se desvanece
/// al soltar.
///
/// **El saque es manual.** La pelota espera quieta abajo y se saca
/// golpeandola con el aro: la direccion sale del punto de contacto, como
/// cualquier otro golpe. Nada es aleatorio.
///
/// Ademas, algunos ladrillos sueltan capsulas de poder al romperse
/// (multibola, aro gigante, pelota lenta), al estilo de los Breakout
/// clasicos con capsulas. La vida se pierde recien cuando cae la ULTIMA
/// pelota en juego.
class BreakoutGame {
  BreakoutGame({
    required this.field,
    int? seed,
    void Function(String cue)? onSound,
  })  : _rng = Random(seed),
        _sound = onSound ?? _silent {
    _startLevel(1);
  }

  static void _silent(String cue) {}

  final Field field;

  final Random _rng;
  final void Function(String cue) _sound;

  // --- Estado -----------------------------------------------------------

  GamePhase phase = GamePhase.ready;
  double phaseTime = 0;

  int score = 0;
  int lives = startLives;
  int level = 1;

  /// Las pelotas en juego. En `ready` hay exactamente una, quieta.
  final List<Ball> balls = [];

  late Offset paddlePos;

  /// Velocidad de la paleta, para transferirle el golpe a la pelota.
  Offset paddleVel = Offset.zero;

  Offset? _target;

  /// 0 = aro ausente, 1 = materializado. Sube mientras hay dedo, baja al
  /// soltar. Solo choca cuando llego a 1.
  double _spawnProgress = 0;

  List<Brick> bricks = [];

  /// Capsulas de poder cayendo.
  final List<PowerUp> capsules = [];

  /// Tiempo restante de cada poder con duracion.
  double bigRingLeft = 0;
  double slowLeft = 0;

  int _paddleHits = 0;
  bool _brokeTopRows = false;

  /// Ladrillos rotos desde el ultimo toque de paleta. Multiplica los puntos.
  int combo = 0;

  /// Evita contar (y sonar) un golpe de paleta por cada sub-paso fisico
  /// mientras el aro sigue en contacto con la pelota.
  double _paddleCooldown = 0;
  double _wallCooldown = 0;

  final List<Particle> particles = [];
  final List<ScorePop> pops = [];

  /// Feedback visual, decae solo.
  double shake = 0;
  double flash = 0;

  /// Pulso del aro al golpear, decae solo.
  double paddleFlash = 0;

  static const int startLives = 3;
  static const double lifeLostTime = 1.0;
  static const double levelClearTime = 1.6;

  static const double ballRadius = 3.4;

  /// Diametro del aro en milimetros reales de pantalla: unico para todos,
  /// apenas mayor que un dedo indice adulto. Que crezca es un PODER temporal,
  /// no una opcion, para que nadie juegue con ventaja permanente.
  static const double paddleDiameterMm = 20;

  /// Cuanto del movimiento de la paleta se le pasa a la pelota.
  static const double paddleTransfer = 0.45;

  /// La paleta persigue al dedo en vez de teletransportarse mientras se
  /// arrastra: da una velocidad medible para el golpe.
  static const double followRate = 28;

  /// Segundos que tarda el aro en materializarse al apoyar el dedo.
  static const double spawnTime = 0.15;

  /// Segundos que tarda en desvanecerse al soltar.
  static const double despawnTime = 0.10;

  /// Duraciones y factores de los poderes.
  static const double bigRingDuration = 10;
  static const double bigRingFactor = 1.35;
  static const double slowDuration = 8;
  static const double slowFactor = 0.72;

  /// Cuantas pelotas puede haber a la vez.
  static const int maxBalls = 6;

  /// Probabilidad de que un ladrillo comun traiga capsula.
  static const double powerChance = 0.10;

  double get paddleRadius =>
      field.mm(paddleDiameterMm) / 2 * (bigRingLeft > 0 ? bigRingFactor : 1);

  /// La velocidad base sube con cada nivel, como en el Atari original.
  double get baseSpeed => min(160 + (level - 1) * 11.0, 244);

  /// Y ademas acelera dentro del nivel: con los golpes de paleta y al
  /// romper las filas altas. El poder LENTA la frena un rato.
  double get targetSpeed {
    var factor = 1.0;
    if (_paddleHits >= 4) factor += 0.08;
    if (_paddleHits >= 12) factor += 0.09;
    if (_brokeTopRows) factor += 0.12;
    if (slowLeft > 0) factor *= slowFactor;
    return baseSpeed * factor;
  }

  bool get isOver => phase == GamePhase.gameOver;

  int get bricksLeft => bricks.where((b) => b.alive).length;

  /// Fraccion de la pared que ya se rompio, para la barra del marcador.
  double get clearedFraction {
    if (bricks.isEmpty) return 1;
    return (bricks.length - bricksLeft) / bricks.length;
  }

  /// Donde espera la pelota el saque: quieta, al centro, con aire abajo.
  ///
  /// A 22 unidades del fondo (la primera version) el saque quedaba pegado a
  /// la linea de muerte: cualquier toque torpe inmediatamente despues de
  /// sacar la mandaba abajo sin margen de reaccion. Feedback del user
  /// jugando en el iPhone.
  Offset get servePoint => Offset(Field.width / 2, field.height - 64);

  /// Visibilidad del aro para dibujarlo: 0 ausente, 1 pleno.
  double get ringVisibility => _spawnProgress.clamp(0, 1);

  /// El aro esta materializado y choca.
  bool get ringActive => _target != null && _spawnProgress >= 1;

  // --- Compatibilidad de una sola pelota (tests y escenas simples) ------

  Offset get ballPos => balls.isEmpty ? servePoint : balls.first.pos;

  set ballPos(Offset v) {
    if (balls.isEmpty) balls.add(Ball(v, Offset.zero));
    balls.first.pos = v;
  }

  Offset get ballVel => balls.isEmpty ? Offset.zero : balls.first.vel;

  set ballVel(Offset v) {
    if (balls.isEmpty) balls.add(Ball(servePoint, v));
    balls.first.vel = v;
  }

  // --- Entrada ----------------------------------------------------------

  /// Se apoyo el dedo: el aro se materializa AHI.
  void pointerDown(Offset at) {
    if (_target == null) {
      paddlePos = _clampToField(at);
      paddleVel = Offset.zero;
      _spawnProgress = 0;
    }
    _target = at;
  }

  /// El dedo se movio.
  void pointerAt(Offset at) => _target = at;

  /// Se levanto el dedo: el aro se desvanece.
  void pointerUp() => _target = null;

  Offset _clampToField(Offset at) => Offset(
        at.dx.clamp(0.0, Field.width),
        at.dy.clamp(field.top, field.height),
      );

  // --- Ciclo ------------------------------------------------------------

  void update(double dt) {
    shake = max(0, shake - dt * 4);
    flash = max(0, flash - dt * 5);
    paddleFlash = max(0, paddleFlash - dt * 5);
    _paddleCooldown = max(0, _paddleCooldown - dt);
    _wallCooldown = max(0, _wallCooldown - dt);
    if (phase == GamePhase.playing) {
      bigRingLeft = max(0, bigRingLeft - dt);
      slowLeft = max(0, slowLeft - dt);
    }
    _stepEffects(dt);
    phaseTime += dt;

    _movePaddle(dt);

    switch (phase) {
      case GamePhase.ready:
        // Una unica pelota, quieta, esperando el golpe del saque.
        if (balls.length != 1) {
          balls
            ..clear()
            ..add(Ball(servePoint, Offset.zero));
        }
        balls.first
          ..pos = servePoint
          ..vel = Offset.zero;
        _tryServe();
      case GamePhase.playing:
        _stepBalls(dt);
        _stepCapsules(dt);
      case GamePhase.lifeLost:
        if (phaseTime >= lifeLostTime) {
          if (lives <= 0) {
            _enter(GamePhase.gameOver);
          } else {
            _enter(GamePhase.ready);
          }
        }
      case GamePhase.levelClear:
        if (phaseTime >= levelClearTime) _startLevel(level + 1);
      case GamePhase.gameOver:
        break;
    }
  }

  void _enter(GamePhase next) {
    phase = next;
    phaseTime = 0;
  }

  void _stepEffects(double dt) {
    for (final p in particles) {
      p.pos += p.vel * dt;
      // Un poco de gravedad: las esquirlas caen, no flotan.
      p.vel += const Offset(0, 240) * dt;
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);

    for (final p in pops) {
      p.pos += const Offset(0, -20) * dt;
      p.life -= dt;
    }
    pops.removeWhere((p) => p.life <= 0);
  }

  void _startLevel(int next) {
    level = next;
    bricks = BrickWall.build(field, level);
    _seedPowers();
    _paddleHits = 0;
    _brokeTopRows = false;
    combo = 0;
    particles.clear();
    pops.clear();
    _clearPowers();
    balls
      ..clear()
      ..add(Ball(servePoint, Offset.zero));
    paddlePos = Offset(Field.width / 2, field.height - field.mm(14));
    _enter(GamePhase.ready);
  }

  /// Reparte capsulas entre los ladrillos comunes. Los blindados no llevan:
  /// su recompensa ya es el puntaje extra.
  void _seedPowers() {
    for (final brick in bricks) {
      if (brick.hits == 1 && _rng.nextDouble() < powerChance) {
        brick.power =
            PowerType.values[_rng.nextInt(PowerType.values.length)];
      }
    }
  }

  void _clearPowers() {
    capsules.clear();
    bigRingLeft = 0;
    slowLeft = 0;
  }

  /// El saque: si el aro materializado toca la pelota, sale el golpe con la
  /// fisica de siempre — la direccion la pone el punto de contacto y el
  /// movimiento del aro. Unica concesion: siempre hacia arriba, porque sacar
  /// contra la linea de muerte que esta a dos centimetros no es un tiro, es
  /// un dedo resbalado.
  void _tryServe() {
    if (!ringActive) return;
    final ball = balls.first;
    final delta = ball.pos - paddlePos;
    final distance = delta.distance;
    if (distance >= ballRadius + paddleRadius) return;

    final normal = distance > 0.001 ? delta / distance : const Offset(0, -1);
    var v = normal * targetSpeed + paddleVel * paddleTransfer;
    if (v.dy > 0) v = Offset(v.dx, -v.dy);
    ball.vel = v;
    _normalize(ball);

    paddleFlash = 1;
    _enter(GamePhase.playing);
    _sound('launch');
  }

  void _movePaddle(double dt) {
    final target = _target;
    if (target == null || dt <= 0) {
      paddleVel = Offset.zero;
      _spawnProgress = max(0, _spawnProgress - dt / despawnTime);
      return;
    }
    _spawnProgress = min(1, _spawnProgress + dt / spawnTime);

    final before = paddlePos;
    final t = min(1.0, dt * followRate);
    // El centro se limita al campo, pero el circulo puede asomar por los
    // bordes: si no, no se podrian defender las esquinas.
    paddlePos = _clampToField(paddlePos + (target - paddlePos) * t);
    paddleVel = (paddlePos - before) / dt;
  }

  // --- Capsulas de poder -------------------------------------------------

  void _stepCapsules(double dt) {
    for (final c in capsules) {
      c.pos += const Offset(0, PowerUp.fallSpeed) * dt;
    }

    if (ringActive) {
      for (final c in List.of(capsules)) {
        if ((c.pos - paddlePos).distance < paddleRadius + PowerUp.radius) {
          capsules.remove(c);
          _applyPower(c.type);
        }
      }
    }

    capsules.removeWhere((c) => c.pos.dy - PowerUp.radius > field.height);
  }

  void _applyPower(PowerType type) {
    paddleFlash = 1;
    flash = 1;
    _sound('power');
    switch (type) {
      case PowerType.multibola:
        _splitBalls();
      case PowerType.aroGigante:
        bigRingLeft = bigRingDuration;
      case PowerType.lenta:
        slowLeft = slowDuration;
        for (final b in balls) {
          _normalize(b);
        }
    }
    _addPop(ScorePop(pos: paddlePos - const Offset(0, 14), text: _label(type)));
  }

  /// Techo de textos flotantes: en una racha de multibola se acumulaban y
  /// cada uno son cientos de rectangulos de fuente pixel por frame.
  void _addPop(ScorePop pop) {
    pops.add(pop);
    if (pops.length > 8) pops.removeAt(0);
  }

  static String _label(PowerType type) => switch (type) {
        PowerType.multibola => '¡MULTIBOLA!',
        PowerType.aroGigante => '¡ARO GIGANTE!',
        PowerType.lenta => '¡LENTA!',
      };

  /// Dos pelotas mas, abiertas en abanico desde la primera pelota viva.
  void _splitBalls() {
    if (balls.isEmpty) return;
    final source = balls.first;
    final speed = source.vel.distance < 1 ? targetSpeed : source.vel.distance;
    final angle = atan2(source.vel.dx, -source.vel.dy);
    for (final spread in const [-0.45, 0.45]) {
      if (balls.length >= maxBalls) break;
      final a = angle + spread;
      final ball = Ball(source.pos, Offset(sin(a) * speed, -cos(a) * speed));
      _normalize(ball);
      balls.add(ball);
    }
  }

  // --- Fisica de las pelotas ---------------------------------------------

  void _stepBalls(double dt) {
    // Se avanza en pasos cortos para que ninguna pelota atraviese un
    // ladrillo ni la paleta cuando va rapido o el telefono pierde frames.
    var fastest = 0.0;
    for (final b in balls) {
      fastest = max(fastest, b.vel.distance);
    }
    final maxStep = fastest > 0 ? 1.2 / fastest : dt;

    var remaining = dt;
    while (remaining > 0 && phase == GamePhase.playing) {
      final step = min(remaining, maxStep);
      _substep(step);
      remaining -= step;
    }
  }

  void _substep(double dt) {
    for (final ball in List.of(balls)) {
      ball.pos += ball.vel * dt;
      _bounceWalls(ball);
      _bouncePaddle(ball);
      _bounceBricks(ball);
      if (phase != GamePhase.playing) return;

      if (ball.pos.dy - ballRadius > field.height) {
        balls.remove(ball);
        if (balls.isEmpty) {
          _loseLife();
          return;
        }
        // Se fue una, pero quedan otras: sigue el juego.
        _sound('wall');
      }
    }
  }

  void _bounceWalls(Ball ball) {
    var (x, y) = (ball.pos.dx, ball.pos.dy);
    var (vx, vy) = (ball.vel.dx, ball.vel.dy);
    var hit = false;

    if (x - ballRadius < 0) {
      x = ballRadius;
      vx = vx.abs();
      hit = true;
    } else if (x + ballRadius > Field.width) {
      x = Field.width - ballRadius;
      vx = -vx.abs();
      hit = true;
    }
    if (y - ballRadius < field.top) {
      y = field.top + ballRadius;
      vy = vy.abs();
      hit = true;
    }

    if (hit) {
      ball.pos = Offset(x, y);
      ball.vel = Offset(vx, vy);
      if (_wallCooldown <= 0) {
        _wallCooldown = 0.05;
        _sound('wall');
      }
    }
  }

  void _bouncePaddle(Ball ball) {
    if (!ringActive) return;

    final delta = ball.pos - paddlePos;
    final distance = delta.distance;
    final touching = ballRadius + paddleRadius;
    if (distance >= touching) return;

    // Normal en el punto de contacto. Es de donde sale toda la gracia del
    // juego: contra una curva, dos milimetros de diferencia en el impacto
    // mandan la pelota a otro lado.
    final normal = distance > 0.001 ? delta / distance : const Offset(0, -1);

    ball.pos = paddlePos + normal * (touching + 0.02);

    final approaching = ball.vel.dx * normal.dx + ball.vel.dy * normal.dy;
    if (approaching < 0) {
      ball.vel -= normal * (2 * approaching);
    }
    // El movimiento de la paleta empuja la pelota: se puede golpear, no solo
    // interponerse.
    ball.vel += paddleVel * paddleTransfer;
    _normalize(ball);

    // El contacto puede durar varios sub-pasos: cuenta como UN golpe.
    if (_paddleCooldown <= 0) {
      _paddleCooldown = 0.12;
      _paddleHits++;
      combo = 0;
      paddleFlash = 1;
      _sound('paddle');
    }
  }

  void _bounceBricks(Ball ball) {
    Brick? hitBrick;
    var deepest = 0.0;
    var hitNormal = Offset.zero;

    for (final brick in bricks) {
      if (!brick.alive) continue;
      final closest = Offset(
        ball.pos.dx.clamp(brick.rect.left, brick.rect.right),
        ball.pos.dy.clamp(brick.rect.top, brick.rect.bottom),
      );
      final delta = ball.pos - closest;
      final distance = delta.distance;
      if (distance >= ballRadius) continue;

      final penetration = ballRadius - distance;
      if (penetration <= deepest) continue;

      deepest = penetration;
      hitBrick = brick;
      hitNormal =
          distance > 0.001 ? delta / distance : _escapeNormal(ball, brick.rect);
    }

    if (hitBrick == null) return;

    ball.pos += hitNormal * (deepest + 0.02);
    final approaching =
        ball.vel.dx * hitNormal.dx + ball.vel.dy * hitNormal.dy;
    if (approaching < 0) {
      ball.vel -= hitNormal * (2 * approaching);
    }
    _normalize(ball);

    hitBrick.hits--;
    if (hitBrick.alive) {
      _sound('crack');
    } else {
      // Racha sin tocar el aro: cada ladrillo seguido vale mas, hasta x4.
      combo++;
      final multiplier = combo < 4 ? combo : 4;
      final earned = hitBrick.points * multiplier;
      score += earned;
      if (hitBrick.isTop) _brokeTopRows = true;
      flash = 1;
      _spawnDebris(hitBrick);
      _addPop(
        ScorePop(
          pos: hitBrick.rect.center,
          text: combo > 1 ? '+$earned X$multiplier' : '+$earned',
        ),
      );
      final power = hitBrick.power;
      if (power != null) {
        capsules.add(PowerUp(pos: hitBrick.rect.center, type: power));
      }
      _sound('brick');
    }

    if (bricksLeft == 0) {
      _sound('clear');
      _enter(GamePhase.levelClear);
    }
  }

  void _spawnDebris(Brick brick) {
    // Techo holgado: si media pared cae en una racha, no acumulamos miles.
    if (particles.length > 90) return;
    for (var i = 0; i < 6; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = 35 + _rng.nextDouble() * 65;
      particles.add(
        Particle(
          pos: brick.rect.center,
          vel: Offset(cos(angle), sin(angle)) * speed,
          colorIndex: brick.colorIndex,
        ),
      );
    }
  }

  Offset _escapeNormal(Ball ball, Rect rect) {
    final toLeft = ball.pos.dx - rect.left;
    final toRight = rect.right - ball.pos.dx;
    final toTop = ball.pos.dy - rect.top;
    final toBottom = rect.bottom - ball.pos.dy;
    final least = [toLeft, toRight, toTop, toBottom].reduce(min);
    if (least == toLeft) return const Offset(-1, 0);
    if (least == toRight) return const Offset(1, 0);
    if (least == toTop) return const Offset(0, -1);
    return const Offset(0, 1);
  }

  /// Fija la rapidez a la que corresponde al momento de la partida y evita
  /// que la pelota quede casi horizontal.
  ///
  /// Sin el limite de angulo, un rebote desafortunado la deja rebotando de
  /// pared a pared sin bajar nunca, y la ronda se cuelga.
  void _normalize(Ball ball) {
    var v = ball.vel;
    if (v.distance < 0.001) v = const Offset(0, 1);

    final speed = targetSpeed;
    v = v / v.distance * speed;

    final minVertical = speed * 0.30;
    if (v.dy.abs() < minVertical) {
      final vy = (v.dy < 0 ? -1 : 1) * minVertical;
      final vx = (v.dx < 0 ? -1 : 1) * sqrt(max(0.0, speed * speed - vy * vy));
      v = Offset(vx, vy);
    }
    ball.vel = v;
  }

  void _loseLife() {
    lives--;
    shake = 1;
    combo = 0;
    _clearPowers();
    _sound('lose');
    _enter(GamePhase.lifeLost);
  }

  /// Golpes de paleta contados. Solo para tests.
  @visibleForTesting
  int get countedPaddleHits => _paddleHits;
}
