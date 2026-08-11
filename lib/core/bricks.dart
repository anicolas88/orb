import 'dart:ui';

import 'field.dart';

/// Poderes que puede soltar un ladrillo al romperse.
enum PowerType {
  /// Dos pelotas mas en juego.
  multibola,

  /// El aro crece un rato.
  aroGigante,

  /// La pelota va mas lenta un rato.
  lenta,
}

class Brick {
  Brick({
    required this.rect,
    required this.hits,
    required this.points,
    required this.colorIndex,
    required this.isTop,
    this.power,
  });

  final Rect rect;

  /// Golpes que le quedan. Los de las filas altas de niveles avanzados
  /// aguantan dos.
  int hits;

  final int points;

  /// Fila a la que pertenece: define su color en la paleta.
  final int colorIndex;

  /// `true` para la mitad alta de la pared: romperla acelera la pelota.
  final bool isTop;

  /// Si lo tiene, al romperse suelta una capsula con este poder.
  PowerType? power;

  bool get alive => hits > 0;
}

/// Construye la pared de ladrillos de un nivel.
///
/// El nivel 1 arranca con cuatro filas y va sumando hasta ocho; a partir de
/// ahi crecen las filas duras, que aguantan dos golpes. La pared nunca baja
/// mas de la mitad de la pantalla: por debajo tiene que quedar lugar para
/// maniobrar con la paleta.
class BrickWall {
  static const int columns = 13;
  static const double sideMargin = 6;
  static const double gap = 1.4;
  static const double rowHeight = 7.0;
  static const double topOffset = 26;

  static int rowsFor(int level) => (3 + level).clamp(4, 8);

  static int toughRowsFor(int level) => (level - 3).clamp(0, 3);

  static List<Brick> build(Field field, int level) {
    final rows = rowsFor(level);
    final tough = toughRowsFor(level);
    final cellWidth = (Field.width - sideMargin * 2) / columns;
    final brickWidth = cellWidth - gap;
    final bricks = <Brick>[];

    for (var row = 0; row < rows; row++) {
      final top = field.top + topOffset + row * (rowHeight + gap);
      final isTough = row < tough;
      final isTop = row < (rows / 2).ceil();
      final points = (rows - row) * 2 + (isTough ? 4 : 0);

      for (var col = 0; col < columns; col++) {
        final left = sideMargin + col * cellWidth + gap / 2;
        bricks.add(
          Brick(
            rect: Rect.fromLTWH(left, top, brickWidth, rowHeight),
            hits: isTough ? 2 : 1,
            points: points,
            colorIndex: row,
            isTop: isTop,
          ),
        );
      }
    }
    return bricks;
  }

  /// Altura a la que llega la fila mas baja de la pared.
  static double bottomOf(Field field, int level) =>
      field.top + topOffset + rowsFor(level) * (rowHeight + gap);
}
