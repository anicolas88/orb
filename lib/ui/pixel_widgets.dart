import 'package:flutter/material.dart';

import '../core/pixel_font.dart';

/// Texto dibujado con la fuente de mapa de bits del juego, como widget.
///
/// Existe para que los menus usen exactamente la misma tipografia que el
/// lienzo del juego: si los menus usaran una fuente del sistema, la ilusion
/// retro se rompe en la primera pantalla.
class PixelLabel extends StatelessWidget {
  const PixelLabel(
    this.text, {
    super.key,
    this.scale = 3,
    required this.color,
    this.shadow,
  });

  final String text;
  final double scale;
  final Color color;
  final Color? shadow;

  @override
  Widget build(BuildContext context) {
    final extra = shadow != null ? scale : 0.0;
    return CustomPaint(
      size: Size(
        PixelFont.width(text, scale) + extra,
        // Dos filas extra arriba para los acentos.
        (PixelFont.glyphH + 2) * scale + extra,
      ),
      painter: _LabelPainter(text, scale, color, shadow),
    );
  }
}

class _LabelPainter extends CustomPainter {
  _LabelPainter(this.text, this.scale, this.color, this.shadow);

  final String text;
  final double scale;
  final Color color;
  final Color? shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final top = 2 * scale;
    if (shadow != null) {
      PixelFont.draw(canvas, text, Offset(scale, top + scale), scale, shadow!);
    }
    PixelFont.draw(canvas, text, Offset(0, top), scale, color);
  }

  @override
  bool shouldRepaint(_LabelPainter old) =>
      old.text != text ||
      old.scale != scale ||
      old.color != color ||
      old.shadow != shadow;
}

/// Boton con marco duro de 3 px y sombra solida: el lenguaje visual de una
/// caratula de 8 bits.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.fg,
    required this.bg,
    this.scale = 3,
    this.enabled = true,
    this.minWidth = 0,
  });

  final String label;
  final VoidCallback onPressed;
  final Color fg;
  final Color bg;
  final double scale;
  final bool enabled;
  final double minWidth;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final fg = widget.enabled ? widget.fg : widget.fg.withValues(alpha: 0.35);
    final offset = _down ? 3.0 : 0.0;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: widget.enabled ? () => setState(() => _down = false) : null,
        onTap: widget.enabled
            ? () {
                setState(() => _down = false);
                widget.onPressed();
              }
            : null,
        child: Stack(
          children: [
            // Sombra dura: el boton parece "levantado" y se hunde al tocarlo.
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Opacity(
                opacity: widget.enabled ? 1 : 0.3,
                child: _frame(fg, fg, const SizedBox.shrink()),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: offset, top: offset),
              child: _frame(
                fg,
                widget.bg,
                PixelLabel(widget.label, scale: widget.scale, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frame(Color border, Color fill, Widget child) {
    return Container(
      constraints: BoxConstraints(minWidth: widget.minWidth),
      padding: EdgeInsets.symmetric(
        horizontal: widget.scale * 4,
        vertical: widget.scale * 3,
      ),
      decoration: BoxDecoration(
        color: fill,
        border: Border.all(color: border, width: 3),
      ),
      child: Center(widthFactor: 1, heightFactor: 1, child: child),
    );
  }
}

/// Panel con el mismo marco duro que los botones.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    required this.fg,
    required this.bg,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color fg;
  final Color bg;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: fg, width: 3),
      ),
      child: child,
    );
  }
}
