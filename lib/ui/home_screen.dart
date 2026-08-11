import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/audio.dart';
import '../core/palette.dart';
import '../core/store.dart';
import 'backdrop.dart';
import 'game_screen.dart';
import 'pixel_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _time = elapsed.inMicroseconds / 1e6);
    })..start();
    Store.instance.addListener(_onStore);
  }

  void _onStore() => setState(() {});

  @override
  void dispose() {
    Store.instance.removeListener(_onStore);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final p = store.palette;

    return Scaffold(
      backgroundColor: p.bgTop,
      body: Stack(
        children: [
          Backdrop(palette: p, time: _time),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PixelLabel('ORBE', scale: 8, color: p.text, shadow: p.accent),
                    const SizedBox(height: 10),
                    PixelLabel(
                      'ROMPÉ TODO · UN DEDO',
                      scale: 1.8,
                      color: p.text,
                    ),
                    const SizedBox(height: 22),
                    _Demo(palette: p, time: _time),
                    const SizedBox(height: 22),
                    PixelButton(
                      label: 'JUGAR',
                      fg: p.text,
                      bg: p.panel,
                      scale: 4.5,
                      minWidth: 250,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GameScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _PalettePicker(store: store),
                    const SizedBox(height: 14),
                    PixelButton(
                      label: store.soundOn ? 'SONIDO ON' : 'SONIDO OFF',
                      fg: store.soundOn ? p.text : p.text.withValues(alpha: 0.5),
                      bg: p.panel,
                      scale: 2,
                      minWidth: 250,
                      onPressed: () {
                        Store.instance.toggleSound();
                        Sfx.instance.play('tap');
                      },
                    ),
                    const SizedBox(height: 24),
                    PixelLabel('RÉCORD ${store.best}', scale: 2.4, color: p.text),
                    const SizedBox(height: 8),
                    PixelLabel(
                      'MEJOR NIVEL ${store.bestLevel}',
                      scale: 1.8,
                      color: p.text.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// El aro rebotando una pelota contra ladrillos, en miniatura: explica el
/// juego antes de que arranque.
class _Demo extends StatelessWidget {
  const _Demo({required this.palette, required this.time});

  final Palette palette;
  final double time;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      height: 110,
      child: CustomPaint(painter: _DemoPainter(palette, time)),
    );
  }
}

class _DemoPainter extends CustomPainter {
  _DemoPainter(this.palette, this.time);

  final Palette palette;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    for (var col = 0; col < 5; col++) {
      for (var row = 0; row < 2; row++) {
        final broken = col == 2 && row == 1 && sin(time * 4) > 0;
        if (broken) continue;
        final base = palette.rows[(row * 2 + 1) % palette.rows.length];
        final r = Rect.fromLTWH(col * 30.0 + 2, row * 14.0, 26, 11);
        canvas.drawRect(r, Paint()..color = base);
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.top, r.width, 1.6),
          Paint()..color = Palette.lighten(base, 0.4),
        );
        canvas.drawRect(
          Rect.fromLTWH(r.left, r.bottom - 1.8, r.width, 1.8),
          Paint()..color = Palette.darken(base, 0.35),
        );
      }
    }

    final t = (sin(time * 2.2) + 1) / 2;
    final ball = Offset(24 + t * 100, 44 + sin(time * 4.4).abs() * 30);
    canvas.drawCircle(ball, 5.4, Paint()..color = Palette.darken(palette.ball, 0.5));
    canvas.drawCircle(ball, 4.6, Paint()..color = palette.ball);
    canvas.drawCircle(
      ball + const Offset(-1.5, -1.5),
      1.5,
      Paint()..color = const Color(0xFFFFFFFF),
    );

    final paddle = Offset(24 + t * 100, 92.0);
    canvas.drawCircle(
      paddle,
      15,
      Paint()
        ..color = Palette.darken(palette.ring, 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
    canvas.drawCircle(
      paddle,
      15,
      Paint()
        ..color = palette.ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(_DemoPainter old) =>
      old.time != time || old.palette != palette;
}

class _PalettePicker extends StatelessWidget {
  const _PalettePicker({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final p = store.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in Palette.all) ...[
          if (item != Palette.all.first) const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Paleta ${item.name}',
            child: GestureDetector(
              onTap: () {
                store.selectPalette(item);
                Sfx.instance.play('tap');
              },
              child: Container(
                width: 38,
                height: 28,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: store.paletteId == item.id
                        ? p.accent
                        : p.text.withValues(alpha: 0.25),
                    width: 3,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(child: Container(color: item.bgTop)),
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < 3; i++)
                            Expanded(child: Container(color: item.rows[i])),
                        ],
                      ),
                    ),
                    Expanded(child: Container(color: item.bgBottom)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
