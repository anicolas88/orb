// Genera hojas de contacto del juego sin necesidad de un dispositivo.
//
//   flutter test tool/screenshots.dart
//
// Deja los PNG en `shots/`.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb/core/bricks.dart';
import 'package:orb/core/field.dart';
import 'package:orb/core/game.dart';
import 'package:orb/core/palette.dart';
import 'package:orb/core/store.dart';
import 'package:orb/ui/game_painter.dart';
import 'package:orb/ui/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cell = Size(340, 737); // proporcion del telefono de referencia
const _gap = 16.0;
const _labelH = 34.0;

void main() {
  testWidgets('hojas de contacto', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'best_score': 1240,
      'best_level': 4,
    });
    await Store.instance.load();

    Directory('shots').createSync(recursive: true);

    final shots = <_Shot>[
      _Shot('SAQUE', _paint(Palette.cobalto, level: 1, seconds: 0.4, serve: false)),
      _Shot('JUGANDO', _paint(Palette.cobalto, level: 1, seconds: 4)),
      _Shot('AVANZADO', _paint(Palette.atardecer, level: 3, seconds: 9)),
      _Shot('NIVEL DURO', _paint(Palette.medianoche, level: 6, seconds: 6)),
      _Shot('ESMERALDA', _paint(Palette.esmeralda, level: 4, seconds: 7)),
      _Shot('NIVEL 2', _paint(Palette.cobalto, level: 2, seconds: 5)),
      _Shot('INICIO', await _paintWidget(tester, const HomeScreen())),
    ];
    await _writeSheet(tester, 'shots/01_orbe.png', shots, columns: 4);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _Shot {
  _Shot(this.label, this.image);

  final String label;
  final ui.Image image;
}

/// Juega unos segundos con un dedo simulado que persigue la pelota y captura
/// el estado.
ui.Image _paint(
  Palette palette, {
  required int level,
  required double seconds,
  bool serve = true,
}) {
  final field = Field.fromScreen(_cell);
  final game = BreakoutGame(field: field, seed: 11);

  const step = 1 / 120;

  void serveNow() {
    game.pointerDown(game.ballPos + const Offset(0, 6));
    var guard = 0;
    while (game.phase == GamePhase.ready && guard < 600) {
      game.update(step);
      guard++;
    }
  }

  // Saltar a un nivel mas alto: se deja UN ladrillo vivo, se tira la pelota
  // directo a el y se espera el cartel de nivel.
  while (game.level < level) {
    while (game.phase != GamePhase.playing && !game.isOver) {
      if (game.phase == GamePhase.ready) serveNow();
      game.update(step);
    }
    game.pointerUp();
    for (final b in game.bricks.skip(1)) {
      b.hits = 0;
    }
    game.bricks.first.hits = 1;
    game.ballPos = game.bricks.first.rect.center.translate(0, 12);
    game.ballVel = const Offset(0, -190);

    final target = game.level + 1;
    var guard = 0;
    while (game.level < target && !game.isOver && guard < 5000) {
      game.update(step);
      guard++;
    }
  }

  var t = 0.0;
  if (serve) {
    serveNow();
    // Una capsula en pantalla, para verla en la hoja.
    game.capsules.add(
      PowerUp(
        pos: Offset(Field.width * 0.3, game.field.height * 0.5),
        type: PowerType.values[level % PowerType.values.length],
      ),
    );
    while (t < seconds && !game.isOver) {
      // El dedo sigue a la pelota con torpeza, para que haya rebotes.
      game.pointerAt(Offset(game.ballPos.dx, game.field.height - 34));
      game.update(step);
      t += step;
    }
  } else {
    // Quedarse esperando el saque, con el aro cerca de la pelota.
    game.pointerDown(game.ballPos + const Offset(-34, 10));
    for (; t < seconds; t += step) {
      game.update(step);
    }
  }

  final recorder = ui.PictureRecorder();
  GamePainter(game: game, palette: palette, time: t)
      .paint(Canvas(recorder), _cell);
  return recorder.endRecording().toImageSync(
        _cell.width.toInt(),
        _cell.height.toInt(),
      );
}

Future<ui.Image> _paintWidget(WidgetTester tester, Widget screen) async {
  final key = GlobalKey();
  tester.view.physicalSize = _cell;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: screen,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 350));

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  // `toImageSync` se cuelga en el entorno de test (espera el hilo de
  // rasterizado); `toImage` dentro de `runAsync` funciona.
  late ui.Image image;
  await tester.runAsync(() async {
    image = await boundary.toImage(pixelRatio: 1);
  });
  return image;
}

Future<void> _writeSheet(
  WidgetTester tester,
  String path,
  List<_Shot> shots, {
  required int columns,
}) async {
  final rows = (shots.length / columns).ceil();
  final width = columns * _cell.width + (columns + 1) * _gap;
  final height = rows * (_cell.height + _labelH) + (rows + 1) * _gap;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width, height),
    Paint()..color = const Color(0xFF14161C),
  );

  for (var i = 0; i < shots.length; i++) {
    final col = i % columns;
    final row = i ~/ columns;
    final x = _gap + col * (_cell.width + _gap);
    final y = _gap + row * (_cell.height + _labelH + _gap);

    final textPainter = TextPainter(
      text: TextSpan(
        text: shots[i].label,
        style: const TextStyle(
          color: Color(0xFFE9EDF5),
          fontSize: 20,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset(x, y + 4));

    canvas.drawImage(shots[i].image, Offset(x, y + _labelH), Paint());
    canvas.drawRect(
      Rect.fromLTWH(x, y + _labelH, _cell.width, _cell.height),
      Paint()
        ..color = const Color(0xFF3A4152)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  final image = recorder.endRecording().toImageSync(
        width.toInt(),
        height.toInt(),
      );
  late ByteData? bytes;
  await tester.runAsync(() async {
    bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  });
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('escrito $path (${width.toInt()}x${height.toInt()})');
}
