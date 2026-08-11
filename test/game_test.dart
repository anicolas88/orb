import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:orb/core/bricks.dart';
import 'package:orb/core/field.dart';
import 'package:orb/core/game.dart';

BreakoutGame _newGame({int seed = 7}) => BreakoutGame(
      field: Field.reference,
      seed: seed,
    );

const _step = 1 / 120;

/// Saca tocando la pelota desde abajo, como un jugador: apoya el dedo, el
/// aro se materializa, golpea, y suelta.
void _serve(BreakoutGame game, {Offset touchOffset = const Offset(0, 6)}) {
  game.update(_step);
  expect(game.phase, GamePhase.ready);
  game.pointerDown(game.ballPos + touchOffset);
  var guard = 0;
  while (game.phase == GamePhase.ready && guard < 600) {
    game.update(_step);
    guard++;
  }
  game.pointerUp();
  expect(game.phase, GamePhase.playing, reason: 'el saque nunca salio');
}

/// Materializa el aro en [at] y espera a que este solido.
void _touchAt(BreakoutGame game, Offset at) {
  game.pointerDown(at);
  var guard = 0;
  while (!game.ringActive && guard < 200) {
    game.update(_step);
    guard++;
  }
  expect(game.ringActive, isTrue);
}

/// Deja la pelota estacionada y quieta en [at]: los tests de fisica arman la
/// escena mientras el aro se materializa, y sin esto la pelota servida sigue
/// volando (y a veces muere) durante esa espera.
void _parkBall(BreakoutGame game, Offset at) {
  game.ballPos = at;
  game.ballVel = Offset.zero;
}

void main() {
  group('poderes', () {
    test('un ladrillo con poder suelta una capsula que cae', () {
      final game = _newGame();
      _serve(game);

      final brick = Brick(
        rect: Rect.fromCenter(
          center: Offset(80, game.field.height - 90),
          width: 14,
          height: 7,
        ),
        hits: 1,
        points: 10,
        colorIndex: 0,
        isTop: false,
        power: PowerType.aroGigante,
      );
      game.bricks.add(brick);
      game.ballPos = Offset(80, game.field.height - 60);
      game.ballVel = Offset(0, -game.targetSpeed);

      var t = 0.0;
      while (brick.alive && t < 3) {
        game.update(_step);
        t += _step;
      }
      expect(game.capsules, hasLength(1));

      final y0 = game.capsules.first.pos.dy;
      for (var i = 0; i < 30; i++) {
        game.update(_step);
      }
      expect(game.capsules.first.pos.dy, greaterThan(y0),
          reason: 'la capsula no cae');
    });

    test('la capsula que llega abajo se pierde sin efecto', () {
      final game = _newGame();
      _serve(game);
      _parkBall(game, Offset(30, 200));
      game.capsules.add(
        PowerUp(pos: Offset(80, game.field.height - 10), type: PowerType.lenta),
      );
      var t = 0.0;
      while (game.capsules.isNotEmpty && t < 2) {
        game.update(_step);
        t += _step;
      }
      expect(game.capsules, isEmpty);
      expect(game.slowLeft, 0);
    });

    test('ARO GIGANTE: agarrarla con el aro lo agranda un rato', () {
      final game = _newGame();
      _serve(game);
      _parkBall(game, Offset(30, 200));
      final normal = game.paddleRadius;
      _touchAt(game, Offset(80, game.field.height - 40));

      game.capsules.add(
        PowerUp(pos: game.paddlePos - const Offset(0, 30), type: PowerType.aroGigante),
      );
      var t = 0.0;
      while (game.capsules.isNotEmpty && t < 2) {
        game.update(_step);
        t += _step;
      }
      expect(game.capsules, isEmpty, reason: 'no la agarro');
      expect(game.paddleRadius, greaterThan(normal));
      expect(game.bigRingLeft, greaterThan(0));

      // Y se apaga solo.
      for (var i = 0; i < (BreakoutGame.bigRingDuration * 120).ceil() + 10; i++) {
        game.update(_step);
      }
      expect(game.paddleRadius, closeTo(normal, 0.001));
    });

    test('MULTIBOLA: agrega dos pelotas y la vida aguanta hasta la ultima',
        () {
      final game = _newGame();
      _serve(game);
      _parkBall(game, Offset(80, 200));
      game.balls.first.vel = Offset(0, -game.targetSpeed);
      _touchAt(game, Offset(30, game.field.height - 40));

      game.capsules.add(
        PowerUp(pos: game.paddlePos - const Offset(0, 30), type: PowerType.multibola),
      );
      var t = 0.0;
      while (game.capsules.isNotEmpty && t < 2) {
        game.update(_step);
        t += _step;
      }
      expect(game.balls, hasLength(3));

      // Se dejan caer todas menos una: la vida sigue.
      game.pointerUp();
      final lives = game.lives;
      game.balls[1].pos = Offset(80, game.field.height - 5);
      game.balls[1].vel = const Offset(0, 300);
      game.balls[2].pos = Offset(100, game.field.height - 5);
      game.balls[2].vel = const Offset(0, 300);
      _parkBall(game, Offset(80, 200));
      for (var i = 0; i < 30; i++) {
        game.update(_step);
      }
      expect(game.balls, hasLength(1));
      expect(game.lives, lives, reason: 'perdio vida con pelotas en juego');
      expect(game.phase, GamePhase.playing);

      // Cae la ultima: ahora si.
      game.balls.first.pos = Offset(80, game.field.height - 5);
      game.balls.first.vel = const Offset(0, 300);
      for (var i = 0; i < 30 && game.phase == GamePhase.playing; i++) {
        game.update(_step);
      }
      expect(game.lives, lives - 1);
    });

    test('LENTA: frena la pelota un rato y despues vuelve', () {
      final game = _newGame();
      _serve(game);
      final normal = game.targetSpeed;
      _parkBall(game, Offset(30, 200));
      _touchAt(game, Offset(80, game.field.height - 40));

      game.capsules.add(
        PowerUp(pos: game.paddlePos - const Offset(0, 30), type: PowerType.lenta),
      );
      var t = 0.0;
      while (game.capsules.isNotEmpty && t < 2) {
        game.update(_step);
        t += _step;
      }
      expect(game.targetSpeed, lessThan(normal));
      expect(game.slowLeft, greaterThan(0));

      for (var i = 0; i < (BreakoutGame.slowDuration * 120).ceil() + 10; i++) {
        game.update(_step);
      }
      expect(game.targetSpeed, closeTo(normal, 0.001));
    });

    test('perder la vida apaga los poderes y limpia las capsulas', () {
      final game = _newGame();
      _serve(game);
      game.bigRingLeft = 5;
      game.slowLeft = 5;
      game.capsules.add(PowerUp(pos: const Offset(80, 200), type: PowerType.lenta));
      // La unica pelota cae.
      game.ballPos = Offset(80, game.field.height - 5);
      game.ballVel = const Offset(0, 300);
      var guard = 0;
      while (game.phase == GamePhase.playing && guard < 100) {
        game.update(_step);
        guard++;
      }
      expect(game.phase, GamePhase.lifeLost);
      expect(game.bigRingLeft, 0);
      expect(game.slowLeft, 0);
      expect(game.capsules, isEmpty);
    });

    test('algunos ladrillos comunes traen poder; los blindados nunca', () {
      var withPower = 0;
      var total = 0;
      for (var seed = 0; seed < 20; seed++) {
        final game = BreakoutGame(field: Field.reference, seed: seed);
        for (final b in game.bricks) {
          total++;
          if (b.power != null) {
            withPower++;
            expect(b.hits, 1, reason: 'un blindado trae poder');
          }
        }
      }
      // ~10% con margen amplio.
      expect(withPower / total, inInclusiveRange(0.04, 0.18));
    });
  });

  group('campo', () {
    test('el tamano de la paleta es fisico, no relativo a la pantalla', () {
      final small = Field.fromScreen(const Size(360, 640));
      final large = Field.fromScreen(const Size(430, 932));
      expect(small.mm(20), greaterThan(large.mm(20)));

      final smallPx = small.mm(20) / Field.width * 360;
      final largePx = large.mm(20) / Field.width * 430;
      expect(smallPx, closeTo(largePx, 0.01));
    });

    test('el campo usa el alto real de la pantalla', () {
      final tall = Field.fromScreen(const Size(390, 900));
      final short = Field.fromScreen(const Size(390, 700));
      expect(tall.height, greaterThan(short.height));
      expect(tall.height / Field.width, closeTo(900 / 390, 1e-9));
    });
  });

  group('pared de ladrillos', () {
    test('crece con el nivel y se endurece despues', () {
      expect(BrickWall.rowsFor(1), 4);
      expect(BrickWall.rowsFor(5), 8);
      expect(BrickWall.rowsFor(9), 8);
      expect(BrickWall.toughRowsFor(1), 0);
      expect(BrickWall.toughRowsFor(4), 1);
      expect(BrickWall.toughRowsFor(7), 3);
    });

    test('la pared deja lugar para maniobrar abajo', () {
      final field = Field.reference;
      for (var level = 1; level <= 12; level++) {
        final bottom = BrickWall.bottomOf(field, level);
        expect(
          field.height - bottom,
          greaterThan(field.playHeight * 0.4),
          reason: 'nivel $level: la pared baja demasiado',
        );
      }
    });

    test('los ladrillos duros aguantan dos golpes', () {
      final bricks = BrickWall.build(Field.reference, 5);
      final tough = bricks.where((b) => b.hits == 2);
      expect(tough.length, BrickWall.columns * 2);
    });
  });

  group('saque manual', () {
    test('la pelota espera quieta hasta que se la toca', () {
      final game = _newGame();
      // Dos segundos sin tocar: sigue en ready, quieta, sin romper nada.
      final total = game.bricksLeft;
      for (var i = 0; i < 240; i++) {
        game.update(_step);
      }
      expect(game.phase, GamePhase.ready);
      expect(game.ballVel, Offset.zero);
      expect(game.ballPos, game.servePoint);
      expect(game.bricksLeft, total);
    });

    test('tocarla desde abajo la saca hacia arriba a la rapidez del nivel',
        () {
      final game = _newGame();
      _serve(game);
      expect(game.ballVel.dy, lessThan(0));
      expect(game.ballVel.distance, closeTo(game.targetSpeed, 0.1));
    });

    test('el punto de contacto dirige el saque', () {
      final left = _newGame();
      _serve(left, touchOffset: const Offset(-8, 5));
      expect(left.ballVel.dx, greaterThan(0),
          reason: 'toque abajo-izquierda -> sale arriba-derecha');

      final right = _newGame();
      _serve(right, touchOffset: const Offset(8, 5));
      expect(right.ballVel.dx, lessThan(0),
          reason: 'toque abajo-derecha -> sale arriba-izquierda');
    });

    test('el saque nunca sale hacia abajo, ni tocando desde arriba', () {
      final game = _newGame();
      _serve(game, touchOffset: const Offset(0, -6));
      expect(game.ballVel.dy, lessThan(0));
    });

    test('la pelota espera lejos de la pared de ladrillos', () {
      final game = _newGame();
      game.update(_step);
      for (final brick in game.bricks) {
        expect(
          game.ballPos.dy - BreakoutGame.ballRadius,
          greaterThan(brick.rect.bottom),
        );
      }
    });
  });

  group('aro', () {
    test('no existe hasta que se toca, y choca recien al materializarse', () {
      final game = _newGame();
      expect(game.ringVisibility, 0);
      expect(game.ringActive, isFalse);

      game.pointerDown(const Offset(80, 300));
      expect(game.ringVisibility, 0, reason: 'aparece en el primer frame');
      game.update(_step);
      expect(game.ringVisibility, greaterThan(0));
      expect(game.ringActive, isFalse, reason: 'todavia no choca');

      var guard = 0;
      while (!game.ringActive && guard < 200) {
        game.update(_step);
        guard++;
      }
      expect(game.ringVisibility, 1);
    });

    test('se desvanece al soltar y deja de chocar al instante', () {
      final game = _newGame();
      _touchAt(game, const Offset(80, 300));
      game.pointerUp();
      expect(game.ringActive, isFalse);
      for (var i = 0; i < 30; i++) {
        game.update(_step);
      }
      expect(game.ringVisibility, 0);
    });

    test('se materializa DONDE se toca, no donde estaba', () {
      final game = _newGame();
      _touchAt(game, const Offset(20, 300));
      game.pointerUp();
      for (var i = 0; i < 30; i++) {
        game.update(_step);
      }
      game.pointerDown(const Offset(140, 100));
      expect(game.paddlePos, const Offset(140, 100));
    });

    test('sin dedo, la pelota atraviesa donde estaba el aro', () {
      final game = _newGame();
      _serve(game);
      // El aro quedo en la zona del saque, pero el dedo se levanto: la
      // pelota tiene que pasar de largo por ahi sin rebotar.
      game.ballPos = game.paddlePos - const Offset(0, 40);
      game.ballVel = Offset(0, game.targetSpeed);
      final vyBefore = game.ballVel.dy;
      for (var i = 0; i < 30 && game.phase == GamePhase.playing; i++) {
        game.update(_step);
      }
      expect(game.ballVel.dy, vyBefore, reason: 'reboto contra un aro ausente');
    });

    test('persigue al dedo mientras se arrastra y se frena al soltar', () {
      final game = _newGame();
      _touchAt(game, const Offset(80, 300));
      game.pointerAt(const Offset(110, 260));
      for (var i = 0; i < 60; i++) {
        game.update(_step);
      }
      expect((game.paddlePos - const Offset(110, 260)).distance, lessThan(1));

      game.pointerUp();
      final at = game.paddlePos;
      for (var i = 0; i < 30; i++) {
        game.update(_step);
      }
      expect(game.paddlePos, at);
      expect(game.paddleVel, Offset.zero);
    });

    test('puede recorrer toda la pantalla, no solo la franja de abajo', () {
      final game = _newGame();
      _touchAt(game, Offset(80, game.field.height - 20));
      game.pointerAt(Offset(10, game.field.top + 5));
      for (var i = 0; i < 120; i++) {
        game.update(_step);
      }
      expect(game.paddlePos.dy, lessThan(game.field.top + 8));
    });

    test('el centro no se sale del campo', () {
      final game = _newGame();
      game.pointerDown(const Offset(-50, -50));
      for (var i = 0; i < 120; i++) {
        game.update(_step);
      }
      expect(game.paddlePos.dx, greaterThanOrEqualTo(0));
      expect(game.paddlePos.dy, greaterThanOrEqualTo(game.field.top));
    });
  });

  group('fisica de la pelota', () {
    test('nunca queda casi horizontal', () {
      final game = _newGame();
      _serve(game);
      var t = 0.0;
      while (t < 60 && game.phase == GamePhase.playing) {
        game.update(_step);
        t += _step;
        if (game.phase != GamePhase.playing) break;
        final v = game.ballVel;
        expect(
          v.dy.abs() / v.distance,
          greaterThan(0.28),
          reason: 'pelota casi horizontal en t=$t',
        );
      }
    });

    test('el rebote contra el circulo depende del punto de contacto', () {
      Offset outgoing(double paddleOffsetX) {
        final game = _newGame();
        _serve(game);
        final y = game.field.height - 60;
        _parkBall(game, Offset(80, 200));
        _touchAt(game, Offset(50 + paddleOffsetX, y + 12));
        game.ballPos = Offset(50, y);
        game.ballVel = Offset(0, game.targetSpeed);
        // Se lee la velocidad EN el rebote: unos pasos mas tarde la pelota
        // llega a la pared lateral y el signo se invierte.
        for (var i = 0; i < 40 && game.ballVel.dy > 0; i++) {
          game.update(_step);
        }
        return game.ballVel;
      }

      final left = outgoing(-6);
      final right = outgoing(6);
      expect(left.dx, greaterThan(0), reason: 'aro a la izq -> sale a der');
      expect(right.dx, lessThan(0), reason: 'aro a la der -> sale a izq');
      expect(left.dy, lessThan(0), reason: 'rebota hacia arriba');
      expect(right.dy, lessThan(0), reason: 'rebota hacia arriba');
    });

    test('el golpe del aro en movimiento empuja la pelota', () {
      final game = _newGame(seed: 3);
      _serve(game);
      final y = game.field.height - 60;
      _parkBall(game, Offset(30, 200));
      _touchAt(game, Offset(120, y));
      game.ballPos = Offset(80, y);
      game.ballVel = const Offset(0, 15);
      // El dedo barre hacia la izquierda a traves de la pelota.
      game.pointerAt(Offset(15, y));

      var pushed = false;
      var t = 0.0;
      while (t < 0.5 && game.phase == GamePhase.playing && !pushed) {
        game.update(_step);
        t += _step;
        if (game.ballVel.dx < -15) pushed = true;
      }
      expect(pushed, isTrue,
          reason: 'el golpe en movimiento no empujo la pelota');
    });

    test('la pelota no atraviesa una pared de ladrillos a maxima velocidad',
        () {
      for (var seed = 0; seed < 20; seed++) {
        final game = _newGame(seed: seed);
        _serve(game);

        // Directo contra la pared, al doble de la rapidez que el juego
        // llega a usar. El aro ya no existe (el dedo se levanto).
        game.ballPos = Offset(80, game.field.height - 30);
        game.ballVel = Offset(18, -game.targetSpeed * 2);

        final before = game.bricksLeft;
        for (var i = 0; i < 240; i++) {
          game.update(_step);
          if (game.phase != GamePhase.playing) break;
        }
        expect(game.bricksLeft, lessThan(before), reason: 'semilla $seed');
      }
    });
  });

  group('partida', () {
    test('sin sacar nunca, el juego espera para siempre', () {
      final game = _newGame();
      for (var i = 0; i < 120 * 5; i++) {
        game.update(_step);
      }
      expect(game.phase, GamePhase.ready);
      expect(game.lives, BreakoutGame.startLives);
    });

    test('sacar y no defender pierde las tres vidas y termina', () {
      final game = _newGame();
      var guard = 0;
      while (!game.isOver && guard < 120 * 240) {
        if (game.phase == GamePhase.ready) {
          _serve(game);
        }
        game.update(_step);
        guard++;
      }
      expect(game.isOver, isTrue);
      expect(game.lives, 0);
    });

    test('limpiar la pared pasa de nivel y la pelota espera el saque', () {
      final game = _newGame();
      _serve(game);
      expect(game.level, 1);

      for (final b in game.bricks.skip(1)) {
        b.hits = 0;
      }
      game.bricks.first.hits = 1;
      game.ballPos = game.bricks.first.rect.center.translate(0, 10);
      game.ballVel = Offset(0, -game.targetSpeed);

      var t = 0.0;
      while (game.phase == GamePhase.playing && t < 5) {
        game.update(_step);
        t += _step;
      }
      expect(game.phase, GamePhase.levelClear);

      while (game.phase == GamePhase.levelClear) {
        game.update(_step);
      }
      expect(game.level, 2);
      expect(game.phase, GamePhase.ready);
      expect(game.bricksLeft, greaterThan(0));
      expect(game.ballVel, Offset.zero);
    });

    test('romper seguido sin tocar el aro multiplica los puntos', () {
      final game = _newGame();
      _serve(game);

      for (final b in game.bricks) {
        b.hits = 0;
      }
      Brick custom(double y) => Brick(
            rect: Rect.fromCenter(
              center: Offset(80, y),
              width: 14,
              height: 7,
            ),
            hits: 1,
            points: 10,
            colorIndex: 0,
            isTop: false,
          );
      game.bricks
        ..add(custom(game.field.height - 90))
        ..add(custom(game.field.height - 130));
      game.ballPos = Offset(80, game.field.height - 60);
      game.ballVel = Offset(0, -game.targetSpeed);

      var t = 0.0;
      while (game.score == 0 && t < 3) {
        game.update(_step);
        t += _step;
      }
      expect(game.score, 10, reason: 'primer ladrillo a x1');

      game.ballPos = Offset(80, game.field.height - 110);
      game.ballVel = Offset(0, -game.targetSpeed);
      t = 0.0;
      while (game.score == 10 && t < 3 && game.phase == GamePhase.playing) {
        game.update(_step);
        t += _step;
      }
      expect(game.score, 30, reason: 'el segundo vale doble');
    });

    test('tocar el aro resetea el combo', () {
      final game = _newGame();
      _serve(game);
      final y = game.field.height - 60;
      _parkBall(game, Offset(30, 200));
      _touchAt(game, Offset(80, y + 14));
      game.combo = 3;
      game.ballPos = Offset(80, y - 20);
      game.ballVel = Offset(0, game.targetSpeed);
      var t = 0.0;
      while (game.combo == 3 && t < 1) {
        game.update(_step);
        t += _step;
      }
      expect(game.combo, 0);
    });

    test('los puntos suman solo al romper, no al golpear un ladrillo duro',
        () {
      final game = _newGame();
      _serve(game);
      final tough = Brick(
        rect: Rect.fromCenter(
          center: Offset(80, game.field.height - 60),
          width: 14,
          height: 7,
        ),
        hits: 2,
        points: 10,
        colorIndex: 0,
        isTop: false,
      );
      game.bricks.add(tough);

      game.ballPos = Offset(80, game.field.height - 40);
      game.ballVel = Offset(0, -game.targetSpeed);
      var t = 0.0;
      while (tough.hits == 2 && t < 3) {
        game.update(_step);
        t += _step;
      }
      expect(tough.hits, 1);
      expect(game.score, 0, reason: 'el primer golpe no suma');
    });

    test('la pelota acelera con los golpes del aro', () {
      final game = _newGame();
      _serve(game);
      final initial = game.targetSpeed;

      final y = game.field.height - 60;
      _parkBall(game, Offset(30, 200));
      _touchAt(game, Offset(80, y + 14));
      for (var i = 0; i < 14; i++) {
        game.ballPos = Offset(80, y - 25);
        game.ballVel = Offset(0, game.targetSpeed);
        var t = 0.0;
        while (game.ballVel.dy > 0 &&
            t < 1 &&
            game.phase == GamePhase.playing) {
          game.update(_step);
          t += _step;
        }
        for (var j = 0; j < 20; j++) {
          game.update(_step);
        }
      }
      expect(game.countedPaddleHits, greaterThanOrEqualTo(12));
      expect(game.targetSpeed, greaterThan(initial * 1.1));
    });

    test('apoyar el aro contra la pelota cuenta UN golpe, no treinta', () {
      final game = _newGame();
      _serve(game);
      final y = game.field.height - 60;
      _parkBall(game, Offset(80, 200));
      _touchAt(game, Offset(80, y + 8));
      final before = game.countedPaddleHits;
      game.ballPos = Offset(80, y);
      game.ballVel = const Offset(0, 8);
      for (var i = 0; i < 12; i++) {
        game.update(_step);
      }
      expect(game.countedPaddleHits - before, 1,
          reason: 'el contacto sostenido inflaba el contador de velocidad');
    });
  });

  group('cordura numerica', () {
    test('nada explota en una partida larga con un dedo erratico', () {
      final game = _newGame(seed: 42);
      final rng = Random(1);
      var t = 0.0;
      var touching = false;
      while (!game.isOver && t < 120) {
        if (rng.nextDouble() < 0.04) {
          final at = Offset(
            rng.nextDouble() * Field.width,
            game.field.top + rng.nextDouble() * game.field.playHeight,
          );
          if (touching) {
            game.pointerAt(at);
          } else {
            game.pointerDown(at);
            touching = true;
          }
        }
        if (touching && rng.nextDouble() < 0.02) {
          game.pointerUp();
          touching = false;
        }
        // De vez en cuando toca la pelota para sacar.
        if (game.phase == GamePhase.ready && rng.nextDouble() < 0.03) {
          game.pointerDown(game.ballPos + const Offset(0, 6));
          touching = true;
        }
        game.update(_step);
        t += _step;

        for (final v in [
          game.ballPos.dx,
          game.ballPos.dy,
          game.ballVel.dx,
          game.ballVel.dy,
          game.paddlePos.dx,
          game.paddlePos.dy,
        ]) {
          expect(v.isFinite, isTrue, reason: 'valor no finito en t=$t');
        }
        expect(game.ballPos.dx.abs(), lessThan(800));
        expect(game.ballPos.dy.abs(), lessThan(1600));
      }
    });
  });
}
