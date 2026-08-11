import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/audio.dart';
import '../core/field.dart';
import '../core/game.dart';
import '../core/store.dart';
import 'game_painter.dart';
import 'pixel_widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  BreakoutGame? _game;
  AppLifecycleListener? _lifecycle;

  Duration _last = Duration.zero;
  double _time = 0;
  bool _paused = false;
  bool _saved = false;
  bool _isRecord = false;
  int _runToken = 0;

  /// Solo manda el primer dedo que se apoya: con dos, la paleta saltaba de
  /// uno al otro.
  int? _activePointer;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _lifecycle = AppLifecycleListener(
      onInactive: _pauseForInterruption,
      onHide: _pauseForInterruption,
      onPause: _pauseForInterruption,
    );
  }

  void _pauseForInterruption() {
    final game = _game;
    if (!mounted || game == null || game.isOver || _paused) return;
    setState(() {
      _paused = true;
      _activePointer = null;
      game.pointerUp();
    });
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // Un salto grande (app en segundo plano, primer frame) no se simula de
    // golpe: se descarta y se sigue desde el frame siguiente.
    if (dt <= 0 || dt > 0.1) dt = 1 / 60;

    _time += dt;
    final game = _game;
    if (game != null && !_paused && !game.isOver) game.update(dt);
    if (game != null && game.isOver && !_saved) _saveRun();
    setState(() {});
  }

  Future<void> _saveRun() async {
    final game = _game!;
    _saved = true;
    final token = _runToken;
    final record = await Store.instance.finishRun(
      score: game.score,
      level: game.level,
    );
    if (mounted && token == _runToken) setState(() => _isRecord = record);
  }

  BreakoutGame _newGame(Size screen) => BreakoutGame(
        field: Field.fromScreen(screen),
        onSound: Sfx.instance.play,
      );

  void _restart(Size screen) {
    setState(() {
      _runToken++;
      _game = _newGame(screen);
      _saved = false;
      _isRecord = false;
      _paused = false;
      _activePointer = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Store.instance.palette;

    return Scaffold(
      backgroundColor: palette.bgTop,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screen = Size(constraints.maxWidth, constraints.maxHeight);
          // El campo depende del alto real de la pantalla, asi que la partida
          // se crea recien cuando se conoce.
          final game = _game ??= _newGame(screen);
          final scale = screen.width / Field.width;
          final playable = !_paused && !game.isOver;

          Offset toField(Offset local) => local / scale;

          return Stack(
            children: [
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: playable
                    ? (e) {
                        if (_activePointer != null) return;
                        _activePointer = e.pointer;
                        game.pointerDown(toField(e.localPosition));
                      }
                    : null,
                onPointerMove: playable
                    ? (e) {
                        if (e.pointer != _activePointer) return;
                        game.pointerAt(toField(e.localPosition));
                      }
                    : null,
                onPointerUp: playable
                    ? (e) {
                        if (e.pointer != _activePointer) return;
                        _activePointer = null;
                        game.pointerUp();
                      }
                    : null,
                onPointerCancel: playable
                    ? (e) {
                        if (e.pointer != _activePointer) return;
                        _activePointer = null;
                        game.pointerUp();
                      }
                    : null,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: GamePainter(
                    game: game,
                    palette: palette,
                    time: _time,
                  ),
                ),
              ),
              if (playable)
                Positioned(
                  left: 6,
                  top: MediaQuery.paddingOf(context).top + 4,
                  child: _PauseButton(
                    fg: palette.text,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _paused = true;
                        _activePointer = null;
                        game.pointerUp();
                      });
                    },
                  ),
                ),
              if (_paused) _pauseOverlay(),
              if (game.isOver) _gameOverOverlay(screen, game),
            ],
          );
        },
      ),
    );
  }

  Widget _pauseOverlay() {
    final p = Store.instance.palette;
    return Container(
      color: Color.lerp(p.bgTop, Colors.black, 0.5)!.withValues(alpha: 0.92),
      alignment: Alignment.center,
      child: PixelPanel(
        fg: p.text,
        bg: p.panel,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PixelLabel('PAUSA', scale: 4, color: p.text),
            const SizedBox(height: 24),
            PixelButton(
              label: 'SEGUIR',
              fg: p.text,
              bg: p.panel,
              minWidth: 180,
              onPressed: () => setState(() => _paused = false),
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: 'SALIR',
              fg: p.accent,
              bg: p.panel,
              minWidth: 180,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gameOverOverlay(Size screen, BreakoutGame game) {
    final p = Store.instance.palette;
    final store = Store.instance;

    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isRecord)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PixelLabel('¡RÉCORD!', scale: 3, color: p.accent),
              ),
            PixelLabel('SE ACABÓ', scale: 4, color: p.text),
            const SizedBox(height: 26),
            PixelLabel('${game.score}', scale: 9, color: p.text, shadow: p.accent),
            const SizedBox(height: 10),
            PixelLabel('NIVEL ${game.level}', scale: 2, color: p.text),
            const SizedBox(height: 20),
            PixelLabel('RÉCORD ${store.best}', scale: 2, color: p.text),
            const SizedBox(height: 30),
            PixelButton(
              label: 'OTRA VEZ',
              fg: p.text,
              bg: p.panel,
              scale: 3.4,
              minWidth: 220,
              onPressed: () => _restart(screen),
            ),
            const SizedBox(height: 14),
            PixelButton(
              label: 'MENÚ',
              fg: p.text,
              bg: p.panel,
              scale: 2.2,
              minWidth: 220,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.fg, required this.onTap});

  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pausa',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 4, height: 14, color: fg),
                const SizedBox(width: 3),
                Container(width: 4, height: 14, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
