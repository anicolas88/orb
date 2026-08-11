import 'dart:ui';

/// Geometria del campo de juego.
///
/// El ancho siempre vale 160 unidades —una grilla fina, de 16 bits, no los
/// bloques gruesos de un Atari— y el alto sale del alto real de la pantalla:
/// el juego usa toda la pantalla, sin franjas, y sigue siendo independiente
/// del telefono.
///
/// Lo importante es [unitsPerMm]. La paleta de este juego es un circulo del
/// tamano de un dedo, y un dedo mide lo que mide: no puede escalar con la
/// resolucion. Todo lo que tenga que sentirse fisico se define en milimetros
/// y se convierte aca.
class Field {
  const Field({required this.height, required this.unitsPerMm});

  static const double width = 160;

  /// Franja superior reservada al marcador.
  static const double hudHeight = 24;

  /// Alto total en unidades logicas.
  final double height;

  /// Cuantas unidades logicas mide un milimetro real de pantalla.
  final double unitsPerMm;

  /// Flutter define el pixel logico como 1/160 de pulgada, en las dos
  /// plataformas. De ahi salen los milimetros.
  static const double logicalPixelsPerMm = 160 / 25.4;

  /// Deriva el campo del tamano de la pantalla en pixeles logicos.
  factory Field.fromScreen(Size screen) {
    final aspect = screen.height / screen.width;
    final screenMm = screen.width / logicalPixelsPerMm;
    return Field(
      height: width * aspect,
      unitsPerMm: width / screenMm,
    );
  }

  /// Campo de referencia para tests y capturas: un telefono de 6,1 pulgadas.
  static final reference = Field.fromScreen(const Size(393, 852));

  /// Borde superior del area jugable.
  double get top => hudHeight;

  double get playHeight => height - hudHeight;

  Rect get playArea => Rect.fromLTRB(0, top, width, height);

  double mm(double millimetres) => millimetres * unitsPerMm;
}
