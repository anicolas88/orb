import 'dart:ui';

/// Tema de color estilo 16 bits.
///
/// A diferencia de las paletas de 4 colores de la era Game Boy, aca hay
/// degrade de fondo, una fila de colores para los ladrillos y roles
/// separados para pelota, aro y acentos: es lo que separa visualmente un
/// SNES de un Atari.
class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.bgTop,
    required this.bgBottom,
    required this.panel,
    required this.text,
    required this.accent,
    required this.ball,
    required this.ring,
    required this.rows,
  });

  final String id;
  final String name;

  /// Degrade del fondo, de arriba hacia abajo.
  final Color bgTop;
  final Color bgBottom;

  /// Paneles de interfaz: marcador, carteles, botones.
  final Color panel;

  /// Texto sobre [panel] y sobre el fondo.
  final Color text;

  /// Avisos, linea de muerte, destellos, puntos flotantes con combo.
  final Color accent;

  final Color ball;
  final Color ring;

  /// Colores de los ladrillos, una entrada por fila (ciclan).
  final List<Color> rows;

  /// Aclara un color hacia blanco. Para los biseles de luz.
  static Color lighten(Color c, double f) => Color.lerp(c, const Color(0xFFFFFFFF), f)!;

  /// Oscurece un color hacia negro. Para los biseles de sombra.
  static Color darken(Color c, double f) => Color.lerp(c, const Color(0xFF000000), f)!;

  static const cobalto = Palette(
    id: 'cobalto',
    name: 'COBALTO',
    bgTop: Color(0xFF0A1230),
    bgBottom: Color(0xFF23408F),
    panel: Color(0xFF060B1E),
    text: Color(0xFFE9F0FF),
    accent: Color(0xFFFFD84A),
    ball: Color(0xFFF6F8FF),
    ring: Color(0xFF9FD8FF),
    rows: [
      Color(0xFFE8504A),
      Color(0xFFF08A30),
      Color(0xFFF6C93C),
      Color(0xFF57C24E),
      Color(0xFF3FA9E8),
      Color(0xFF9D6BE8),
    ],
  );

  static const atardecer = Palette(
    id: 'atardecer',
    name: 'ATARDECER',
    bgTop: Color(0xFF2B0F45),
    bgBottom: Color(0xFF8A2E63),
    panel: Color(0xFF1A0930),
    text: Color(0xFFFFE9F2),
    accent: Color(0xFF66E8D8),
    ball: Color(0xFFFFF4E8),
    ring: Color(0xFFFFB6C8),
    rows: [
      Color(0xFFFF5E5B),
      Color(0xFFFF8E4F),
      Color(0xFFFFC145),
      Color(0xFFE86BA0),
      Color(0xFFB05BD8),
      Color(0xFF7C6FE8),
    ],
  );

  static const esmeralda = Palette(
    id: 'esmeralda',
    name: 'ESMERALDA',
    bgTop: Color(0xFF04231C),
    bgBottom: Color(0xFF14603F),
    panel: Color(0xFF021510),
    text: Color(0xFFEAFFF2),
    accent: Color(0xFFFFE066),
    ball: Color(0xFFF2FFF8),
    ring: Color(0xFF8CE8B0),
    rows: [
      Color(0xFFFFD23F),
      Color(0xFFF08A30),
      Color(0xFFE8504A),
      Color(0xFF3FA9E8),
      Color(0xFF57C24E),
      Color(0xFF2BC4A8),
    ],
  );

  static const medianoche = Palette(
    id: 'medianoche',
    name: 'MEDIANOCHE',
    bgTop: Color(0xFF05060C),
    bgBottom: Color(0xFF1A1030),
    panel: Color(0xFF000000),
    text: Color(0xFFE8E9F5),
    accent: Color(0xFFFF3B6B),
    ball: Color(0xFFFFFFFF),
    ring: Color(0xFF2DE2E6),
    rows: [
      Color(0xFFFF3B6B),
      Color(0xFFFF8E3C),
      Color(0xFFF6E84A),
      Color(0xFF3BE86B),
      Color(0xFF2DB8E6),
      Color(0xFFB05BFF),
    ],
  );

  static const all = <Palette>[cobalto, atardecer, esmeralda, medianoche];

  static Palette byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}
