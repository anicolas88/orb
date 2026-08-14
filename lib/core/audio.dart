import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'store.dart';

/// Reproductor de efectos. Los WAV se generan con `dart run tool/make_sfx.dart`.
///
/// Cada efecto vive en un [AudioPool]: el archivo se carga UNA vez en el
/// SoundPool nativo y despues disparar es gratis. La version anterior hacia
/// `play(AssetSource(...))` por rebote, que re-manda el asset entero por el
/// canal de plataforma cada vez — con el sonido de pared sonando veinte veces
/// por segundo, el heap de Java crecia sin techo hasta un OutOfMemoryError
/// (crasheo real en el emulador tras unos minutos de juego).
///
/// Todo va envuelto en try/catch a proposito: que falle el audio no puede
/// romper una partida.
class Sfx {
  Sfx._();

  static final Sfx instance = Sfx._();

  final Map<String, AudioPool> _pools = {};
  final Map<String, int> _lastPlayMs = {};
  bool _ready = false;

  /// Minimo entre dos disparos del MISMO efecto. En una racha de multibola
  /// los ladrillos suenan a rafaga y cada disparo es un mensaje al canal
  /// nativo: sin este freno, la rafaga contribuia a los micro-freezes que
  /// el user sintio en el iPhone. A menos de 45 ms el oido tampoco los
  /// distingue.
  static const _minGapMs = 45;

  static const _volumes = <String, double>{
    'launch': 0.5,
    'wall': 0.25,
    'paddle': 0.45,
    'crack': 0.4,
    'brick': 0.5,
    'clear': 0.7,
    'lose': 0.6,
    'tap': 0.35,
    'power': 0.6,
  };

  Future<void> init() async {
    if (_ready) return;
    try {
      for (final cue in _volumes.keys) {
        // Hasta 3 instancias simultaneas por efecto: dos rebotes seguidos se
        // pisan sin cortarse.
        _pools[cue] = await AudioPool.createFromAsset(
          path: 'sfx/$cue.wav',
          maxPlayers: 3,
        );
      }
      _ready = true;
    } catch (e) {
      debugPrint('audio no disponible: $e');
      _ready = false;
    }
  }

  void play(String cue) {
    if (!_ready || !Store.instance.soundOn) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastPlayMs[cue] ?? 0) < _minGapMs) return;
    _lastPlayMs[cue] = now;
    try {
      // Sin await: el disparo del efecto no debe bloquear el frame.
      _pools[cue]
          ?.start(volume: _volumes[cue] ?? 0.5)
          .catchError((Object e) {
        debugPrint('audio: $e');
        return () async {};
      });
    } catch (e) {
      debugPrint('no se pudo reproducir $cue: $e');
    }
  }
}
