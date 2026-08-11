import 'dart:ui';

/// Fuente de mapa de bits 5x7 dibujada a mano.
///
/// No usamos una tipografia real a proposito: los glifos se pintan como
/// rectangulos alineados a la grilla logica, asi el texto escala con el resto
/// del juego y nunca se ve suavizado. Ademas evita depender de un asset.
class PixelFont {
  PixelFont._();

  /// Ancho de un glifo en pixeles logicos.
  static const int glyphW = 5;

  /// Alto de un glifo en pixeles logicos.
  static const int glyphH = 7;

  /// Separacion entre glifos, en pixeles logicos.
  static const int tracking = 1;

  static const Map<String, List<String>> _glyphs = {
    'A': ['.XXX.', 'X...X', 'X...X', 'XXXXX', 'X...X', 'X...X', 'X...X'],
    'B': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X...X', 'X...X', 'XXXX.'],
    'C': ['.XXX.', 'X...X', 'X....', 'X....', 'X....', 'X...X', '.XXX.'],
    'D': ['XXXX.', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', 'XXXX.'],
    'E': ['XXXXX', 'X....', 'X....', 'XXXX.', 'X....', 'X....', 'XXXXX'],
    'F': ['XXXXX', 'X....', 'X....', 'XXXX.', 'X....', 'X....', 'X....'],
    'G': ['.XXX.', 'X...X', 'X....', 'X..XX', 'X...X', 'X...X', '.XXX.'],
    'H': ['X...X', 'X...X', 'X...X', 'XXXXX', 'X...X', 'X...X', 'X...X'],
    'I': ['XXXXX', '..X..', '..X..', '..X..', '..X..', '..X..', 'XXXXX'],
    'J': ['..XXX', '...X.', '...X.', '...X.', '...X.', 'X..X.', '.XX..'],
    'K': ['X...X', 'X..X.', 'X.X..', 'XX...', 'X.X..', 'X..X.', 'X...X'],
    'L': ['X....', 'X....', 'X....', 'X....', 'X....', 'X....', 'XXXXX'],
    'M': ['X...X', 'XX.XX', 'X.X.X', 'X.X.X', 'X...X', 'X...X', 'X...X'],
    'N': ['X...X', 'XX..X', 'XX..X', 'X.X.X', 'X..XX', 'X..XX', 'X...X'],
    'O': ['.XXX.', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.XXX.'],
    'P': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X....', 'X....', 'X....'],
    'Q': ['.XXX.', 'X...X', 'X...X', 'X...X', 'X.X.X', 'X..X.', '.XX.X'],
    'R': ['XXXX.', 'X...X', 'X...X', 'XXXX.', 'X.X..', 'X..X.', 'X...X'],
    'S': ['.XXXX', 'X....', 'X....', '.XXX.', '....X', '....X', 'XXXX.'],
    'T': ['XXXXX', '..X..', '..X..', '..X..', '..X..', '..X..', '..X..'],
    'U': ['X...X', 'X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.XXX.'],
    'V': ['X...X', 'X...X', 'X...X', 'X...X', 'X...X', '.X.X.', '..X..'],
    'W': ['X...X', 'X...X', 'X...X', 'X.X.X', 'X.X.X', 'XX.XX', 'X...X'],
    'X': ['X...X', 'X...X', '.X.X.', '..X..', '.X.X.', 'X...X', 'X...X'],
    'Y': ['X...X', 'X...X', '.X.X.', '..X..', '..X..', '..X..', '..X..'],
    'Z': ['XXXXX', '....X', '...X.', '..X..', '.X...', 'X....', 'XXXXX'],
    '0': ['.XXX.', 'X...X', 'X..XX', 'X.X.X', 'XX..X', 'X...X', '.XXX.'],
    '1': ['..X..', '.XX..', '..X..', '..X..', '..X..', '..X..', 'XXXXX'],
    '2': ['.XXX.', 'X...X', '....X', '...X.', '..X..', '.X...', 'XXXXX'],
    '3': ['XXXXX', '...X.', '..X..', '...X.', '....X', 'X...X', '.XXX.'],
    '4': ['...X.', '..XX.', '.X.X.', 'X..X.', 'XXXXX', '...X.', '...X.'],
    '5': ['XXXXX', 'X....', 'XXXX.', '....X', '....X', 'X...X', '.XXX.'],
    '6': ['..XX.', '.X...', 'X....', 'XXXX.', 'X...X', 'X...X', '.XXX.'],
    '7': ['XXXXX', '....X', '...X.', '..X..', '.X...', '.X...', '.X...'],
    '8': ['.XXX.', 'X...X', 'X...X', '.XXX.', 'X...X', 'X...X', '.XXX.'],
    '9': ['.XXX.', 'X...X', 'X...X', '.XXXX', '....X', '...X.', '.XX..'],
    ' ': ['.....', '.....', '.....', '.....', '.....', '.....', '.....'],
    '!': ['..X..', '..X..', '..X..', '..X..', '..X..', '.....', '..X..'],
    '?': ['.XXX.', 'X...X', '....X', '...X.', '..X..', '.....', '..X..'],
    '.': ['.....', '.....', '.....', '.....', '.....', '.....', '..X..'],
    ',': ['.....', '.....', '.....', '.....', '.....', '..X..', '.X...'],
    ':': ['.....', '..X..', '..X..', '.....', '..X..', '..X..', '.....'],
    '-': ['.....', '.....', '.....', 'XXXXX', '.....', '.....', '.....'],
    '+': ['.....', '..X..', '..X..', 'XXXXX', '..X..', '..X..', '.....'],
    '/': ['....X', '....X', '...X.', '..X..', '.X...', 'X....', 'X....'],
    "'": ['..X..', '..X..', '.....', '.....', '.....', '.....', '.....'],
    '*': ['.....', 'X...X', '.X.X.', '..X..', '.X.X.', 'X...X', '.....'],
    '(': ['...X.', '..X..', '.X...', '.X...', '.X...', '..X..', '...X.'],
    ')': ['.X...', '..X..', '...X.', '...X.', '...X.', '..X..', '.X...'],
    '>': ['.X...', '..X..', '...X.', '....X', '...X.', '..X..', '.X...'],
    '<': ['...X.', '..X..', '.X...', 'X....', '.X...', '..X..', '...X.'],
    '%': ['X...X', '....X', '...X.', '..X..', '.X...', 'X....', 'X...X'],
    '=': ['.....', '.....', 'XXXXX', '.....', 'XXXXX', '.....', '.....'],
    '·': ['.....', '.....', '.....', '..X..', '.....', '.....', '.....'],
    '#': ['.X.X.', 'XXXXX', '.X.X.', '.X.X.', 'XXXXX', '.X.X.', '.....'],
    '¡': ['..X..', '.....', '..X..', '..X..', '..X..', '..X..', '..X..'],
    '¿': ['..X..', '.....', '..X..', '.X...', 'X....', 'X...X', '.XXX.'],
  };

  /// Marcas diacriticas: el glifo base se dibuja normal y la marca se pinta
  /// dos filas mas arriba, en el espacio libre entre lineas.
  static const List<String> _acute = ['...X.', '..X..'];
  static const List<String> _tilde = ['.....', '.XXX.'];

  static const Map<String, String> _accentBase = {
    'Á': 'A',
    'É': 'E',
    'Í': 'I',
    'Ó': 'O',
    'Ú': 'U',
    'Ñ': 'N',
    'Ü': 'U',
  };

  static const Map<String, List<String>> _accentMark = {
    'Á': _acute,
    'É': _acute,
    'Í': _acute,
    'Ó': _acute,
    'Ú': _acute,
    'Ñ': _tilde,
    'Ü': _tilde,
  };

  /// Ancho total de [text] en pixeles logicos, con [scale] pixeles por celda.
  static double width(String text, double scale) {
    if (text.isEmpty) return 0;
    return (text.length * (glyphW + tracking) - tracking) * scale;
  }

  /// Alto de una linea (sin contar el espacio del acento).
  static double height(double scale) => glyphH * scale;

  /// Dibuja [text] con la esquina superior izquierda en [origin].
  ///
  /// [scale] es el tamano de cada pixel del glifo en unidades logicas.
  static void draw(
    Canvas canvas,
    String text,
    Offset origin,
    double scale,
    Color color,
  ) {
    final paint = Paint()..color = color;
    final upper = text.toUpperCase();
    var x = origin.dx;

    for (final char in upper.characters) {
      final base = _accentBase[char] ?? char;
      final glyph = _glyphs[base];

      if (glyph != null) {
        _paintRows(canvas, glyph, x, origin.dy, scale, paint);
        final mark = _accentMark[char];
        if (mark != null) {
          _paintRows(canvas, mark, x, origin.dy - 2 * scale, scale, paint);
        }
      }
      x += (glyphW + tracking) * scale;
    }
  }

  /// Dibuja [text] centrado horizontalmente en [centerX].
  static void drawCentered(
    Canvas canvas,
    String text,
    double centerX,
    double top,
    double scale,
    Color color,
  ) {
    draw(
      canvas,
      text,
      Offset(centerX - width(text, scale) / 2, top),
      scale,
      color,
    );
  }

  /// Dibuja [text] centrado con una sombra dura de 1 pixel, para que se lea
  /// sobre cualquier fondo.
  static void drawCenteredShadow(
    Canvas canvas,
    String text,
    double centerX,
    double top,
    double scale,
    Color color,
    Color shadow,
  ) {
    drawCentered(canvas, text, centerX + scale, top + scale, scale, shadow);
    drawCentered(canvas, text, centerX, top, scale, color);
  }

  static void _paintRows(
    Canvas canvas,
    List<String> rows,
    double x,
    double y,
    double scale,
    Paint paint,
  ) {
    for (var row = 0; row < rows.length; row++) {
      final line = rows[row];
      for (var col = 0; col < line.length; col++) {
        if (line.codeUnitAt(col) != 0x2E) {
          canvas.drawRect(
            Rect.fromLTWH(
              x + col * scale,
              y + row * scale,
              // Un pelo mas grande evita costuras de subpixel entre celdas.
              scale + 0.02,
              scale + 0.02,
            ),
            paint,
          );
        }
      }
    }
  }
}

extension on String {
  Iterable<String> get characters sync* {
    for (var i = 0; i < length; i++) {
      yield this[i];
    }
  }
}
