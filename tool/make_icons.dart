// Genera los iconos de la app desde el kit de diseno, sin depender de
// herramientas graficas.
//
//   flutter test tool/make_icons.dart
//
// Deja los PNG en `assets/icon/`. La geometria es la del kit
// (design_kit/Orbe - Kit de Tienda.dc.html) y los colores salen de la
// paleta REAL del juego, asi que el icono y la partida no pueden divergir.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orb/core/palette.dart';

/// El lienzo del kit: todo esta expresado en esta grilla.
const _size = 1024.0;

/// Tema del icono. El kit permite los cuatro; cobalto es el elegido.
final _theme = Palette.cobalto;

void main() {
  test('iconos', () async {
    final dir = Directory('assets/icon')..createSync(recursive: true);

    await _write('${dir.path}/icon_1024.png', _paintFull(), 1024);
    await _write('${dir.path}/icon_play_512.png', _paintFull(), 512);
    await _write('${dir.path}/adaptive_fore.png', _paintAdaptiveFore(), 1024);
    await _write('${dir.path}/adaptive_back.png', _paintAdaptiveBack(), 1024);

    stdout.writeln('iconos escritos en ${dir.path}');
  });
}

// --- Piezas del dibujo -------------------------------------------------

Color _lt(Color c, double f) => Color.lerp(c, Colors.white, f)!;
Color _dk(Color c, double f) => Color.lerp(c, Colors.black, f)!;

void _fill(Canvas c, Rect r, Color color) =>
    c.drawRect(r, Paint()..color = color);

void _dot(Canvas c, Offset at, double radius, Color color) =>
    c.drawCircle(at, radius, Paint()..color = color);

/// Fondo con degrade y las dos capas de estrellas del kit.
void _background(Canvas canvas) {
  final full = const Rect.fromLTWH(0, 0, _size, _size);
  canvas.drawRect(
    full,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_theme.bgTop, _theme.bgBottom],
      ).createShader(full),
  );
  _stars(canvas, tile: const Size(420, 380), origin: const Offset(70, 120),
      radius: 3.6, alpha: 0.30 * 0.5);
  _stars(canvas, tile: const Size(260, 230), origin: const Offset(30, 40),
      radius: 2.8, alpha: 0.16 * 0.5);
}

/// El patron de estrellas del CSS es un mosaico: un punto por baldosa.
void _stars(
  Canvas canvas, {
  required Size tile,
  required Offset origin,
  required double radius,
  required double alpha,
}) {
  final paint = Paint()..color = Colors.white.withValues(alpha: alpha);
  for (var y = origin.dy + tile.height / 2; y < _size; y += tile.height) {
    for (var x = origin.dx + tile.width / 2; x < _size; x += tile.width) {
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }
}

/// Una fila de ladrillos: banda continua recortada cada 171 px, con el
/// bisel de luz arriba y de sombra abajo, igual que en el juego.
void _brickRow(
  Canvas canvas, {
  required double left,
  required double top,
  required double width,
  required Color base,
}) {
  const brick = 152.0;
  const step = 171.0;
  const height = 100.0;

  for (var x = left; x < left + width; x += step) {
    final w = (x + brick).clamp(0.0, _size) - x.clamp(0.0, _size);
    if (w <= 0) continue;
    final bx = x.clamp(0.0, _size);
    _fill(canvas, Rect.fromLTWH(bx, top, w, height), base);
    _fill(canvas, Rect.fromLTWH(bx, top, w, 14), _lt(base, 0.4));
    _fill(canvas, Rect.fromLTWH(bx, top + height - 16, w, 16), _dk(base, 0.35));
  }
}

/// El aro: banda de color con reborde oscuro por fuera y por dentro, el
/// reflejo del arco superior y la cruz del centro.
void _ring(
  Canvas canvas, {
  required Offset center,
  required double outer,
  required double band,
  required double edge,
  required double arcRadius,
  required double arcBand,
  required double crossLong,
  required double crossThick,
}) {
  final dark = _dk(_theme.ring, 0.45);

  void stroke(double radius, double width, Color color) => canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );

  // Reborde exterior, cuerpo, reborde interior.
  stroke(outer + edge / 2, edge, dark);
  stroke(outer - band / 2, band, _theme.ring);
  stroke(outer - band - edge / 2, edge, dark);

  // Reflejo: el cuarto superior del arco, girado como en el kit.
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(-28 * 3.14159265 / 180);
  canvas.drawArc(
    Rect.fromCircle(center: Offset.zero, radius: arcRadius),
    -2.36, // -135 grados: el borde superior del CSS
    1.57, // 90 grados
    false,
    Paint()
      ..color = _lt(_theme.ring, 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = arcBand,
  );
  canvas.restore();

  // Cruz del centro: marca donde cae el dedo.
  final cross = Paint()..color = _theme.ring.withValues(alpha: 0.5);
  canvas.drawRect(
    Rect.fromCenter(center: center, width: crossLong, height: crossThick),
    cross,
  );
  canvas.drawRect(
    Rect.fromCenter(center: center, width: crossThick, height: crossLong),
    cross,
  );
}

/// La pelota, con su estela y el brillo de 16 bits arriba a la izquierda.
void _ball(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required double edge,
  bool trail = true,
}) {
  if (trail) {
    _dot(canvas, center + const Offset(-6, 84), 52,
        _theme.ball.withValues(alpha: 0.15));
    _dot(canvas, center + const Offset(-3, 43), 69,
        _theme.ball.withValues(alpha: 0.30));
  }
  _dot(canvas, center, radius + edge, _dk(_theme.ball, 0.55));
  _dot(canvas, center, radius, _theme.ball);
  _dot(canvas, center + Offset(-radius * 0.33, -radius * 0.33), radius * 0.32,
      Colors.white);
}

/// Vineta suave, para que el icono no quede plano.
void _vignette(Canvas canvas) {
  final full = const Rect.fromLTWH(0, 0, _size, _size);
  canvas.drawRect(
    full,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.16),
        radius: 0.78,
        colors: const [Color(0x00000000), Color(0x38000000)],
        stops: const [0.58, 1.0],
      ).createShader(full),
  );
}

// --- Composiciones -----------------------------------------------------

/// Icono completo, para iOS y Play.
ui.Picture _paintFull() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  _background(canvas);

  _brickRow(canvas, left: -20, top: 58, width: 1080, base: _theme.rows[0]);
  _brickRow(canvas, left: -96, top: 178, width: 1160, base: _theme.rows[1]);

  // El hueco en la pared: la pelota ya paso por ahi.
  _fill(canvas, const Rect.fromLTWH(588, 170, 160, 118),
      Color.lerp(_theme.bgTop, _theme.bgBottom, 0.14)!);

  // Esquirlas volando del ladrillo roto.
  _fill(canvas, const Rect.fromLTWH(576, 186, 22, 22), _theme.rows[1]);
  _fill(canvas, const Rect.fromLTWH(742, 216, 18, 18), _theme.rows[0]);
  _fill(canvas, const Rect.fromLTWH(610, 286, 16, 16), _theme.rows[1]);
  _fill(canvas, const Rect.fromLTWH(700, 158, 14, 14), _theme.accent);

  _ball(canvas, center: const Offset(662, 416), radius: 88, edge: 20);

  _ring(
    canvas,
    center: const Offset(512, 680),
    outer: 246,
    band: 54,
    edge: 20,
    arcRadius: 208,
    arcBand: 16,
    crossLong: 92,
    crossThick: 18,
  );

  _vignette(canvas);
  return recorder.endRecording();
}

/// Capa de frente del icono adaptativo de Android: solo aro y pelota,
/// dentro de la zona segura del 66%.
ui.Picture _paintAdaptiveFore() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  _ring(
    canvas,
    center: const Offset(512, 512),
    outer: 215,
    band: 48,
    edge: 18,
    arcRadius: 182,
    arcBand: 14,
    crossLong: 82,
    crossThick: 16,
  );
  _ball(canvas, center: const Offset(671, 337), radius: 75, edge: 18,
      trail: false);

  return recorder.endRecording();
}

/// Capa de fondo del icono adaptativo: el degrade con estrellas.
ui.Picture _paintAdaptiveBack() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  _background(canvas);
  return recorder.endRecording();
}

// --- Salida ------------------------------------------------------------

Future<void> _write(String path, ui.Picture picture, int size) async {
  // Se graba a 1024 y se escala al vuelo: asi un mismo dibujo sirve para
  // todos los tamanos sin volver a componerlo.
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(size / _size);
  canvas.drawPicture(picture);

  final image = await recorder.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(
    Uint8List.view(data!.buffer, data.offsetInBytes, data.lengthInBytes),
  );
  stdout.writeln('  ${path.split('/').last}  ${size}x$size');
}
