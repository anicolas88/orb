// Genera los efectos de sonido del juego como WAV de 8 bits.
//
//   dart run tool/make_sfx.dart
//
// Se sintetizan en codigo en vez de bajar samples: son ondas cuadradas y
// ruido, exactamente lo que tenia un chip de sonido de los 80, y asi el
// repositorio no depende de assets de terceros ni de licencias.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 22050;

void main() {
  final dir = Directory('assets/sfx')..createSync(recursive: true);

  _write('${dir.path}/tap.wav', _square(freq: 880, seconds: 0.045, decay: 60));

  _write(
    '${dir.path}/launch.wav',
    _sweep(from: 300, to: 880, seconds: 0.13, decay: 18),
  );

  // Rebote contra la pared: seco y grave, casi un tic.
  _write(
    '${dir.path}/wall.wav',
    _square(freq: 340, seconds: 0.035, decay: 70, duty: 0.25),
  );

  // Rebote contra la paleta: mas brillante que la pared, es "tu" golpe.
  _write(
    '${dir.path}/paddle.wav',
    _sweep(from: 520, to: 700, seconds: 0.06, decay: 40),
  );

  // Ladrillo duro que aguanta: dos notas secas iguales.
  _write(
    '${dir.path}/crack.wav',
    _concat([
      _square(freq: 620, seconds: 0.035, decay: 40, duty: 0.25),
      _square(freq: 620, seconds: 0.045, decay: 55, duty: 0.25),
    ]),
  );

  // Ladrillo roto: nota corta que sube, la recompensa basica del juego.
  _write(
    '${dir.path}/brick.wav',
    _concat([
      _square(freq: 784, seconds: 0.04, decay: 12),
      _square(freq: 1175, seconds: 0.07, decay: 30),
    ]),
  );

  // Nivel limpio: arpegio mayor ascendente.
  _write(
    '${dir.path}/clear.wav',
    _concat([
      for (final f in [523.0, 659.0, 784.0, 1047.0, 1319.0])
        _square(freq: f, seconds: 0.06, decay: 5),
      _square(freq: 1568, seconds: 0.16, decay: 14),
    ]),
  );

  // Capsula agarrada: fanfarria cortita, dos notas y brillo.
  _write(
    '${dir.path}/power.wav',
    _concat([
      _square(freq: 659, seconds: 0.05, decay: 8),
      _square(freq: 880, seconds: 0.05, decay: 8),
      _sweep(from: 1175, to: 1760, seconds: 0.12, decay: 18),
    ]),
  );

  // Pelota perdida: descendente y desafinado.
  _write(
    '${dir.path}/lose.wav',
    _concat([
      _square(freq: 330, seconds: 0.09, decay: 4, duty: 0.25),
      _square(freq: 262, seconds: 0.09, decay: 4, duty: 0.25),
      _sweep(from: 220, to: 90, seconds: 0.28, decay: 9, duty: 0.25),
    ]),
  );

  stdout.writeln('Listo: ${dir.path}');
}

// --- Sintesis ------------------------------------------------------------

/// Onda cuadrada con caida exponencial. [decay] mas alto = mas corto.
Float64List _square({
  required double freq,
  required double seconds,
  required double decay,
  double duty = 0.5,
  double gain = 0.55,
}) {
  final n = (seconds * _rate).round();
  final out = Float64List(n);
  final period = _rate / freq;
  for (var i = 0; i < n; i++) {
    final phase = (i % period) / period;
    final level = phase < duty ? 1.0 : -1.0;
    out[i] = level * gain * exp(-decay * i / _rate) * _attack(i);
  }
  return out;
}

/// Barrido de frecuencia.
Float64List _sweep({
  required double from,
  required double to,
  required double seconds,
  required double decay,
  double duty = 0.5,
  double gain = 0.55,
}) {
  final n = (seconds * _rate).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final freq = from + (to - from) * t;
    phase += freq / _rate;
    final level = (phase % 1) < duty ? 1.0 : -1.0;
    out[i] = level * gain * exp(-decay * i / _rate) * _attack(i);
  }
  return out;
}

/// Ataque de 2 ms: sin esto cada nota arranca con un chasquido.
double _attack(int i) => min(1, i / (_rate * 0.002));

Float64List _concat(List<Float64List> parts) {
  final total = parts.fold<int>(0, (sum, p) => sum + p.length);
  final out = Float64List(total);
  var at = 0;
  for (final p in parts) {
    out.setRange(at, at + p.length, p);
    at += p.length;
  }
  return out;
}

// --- Escritura del WAV ---------------------------------------------------

void _write(String path, Float64List samples) {
  final pcm = Uint8List(samples.length);
  for (var i = 0; i < samples.length; i++) {
    final v = samples[i].clamp(-1.0, 1.0);
    pcm[i] = ((v * 0.5 + 0.5) * 255).round().clamp(0, 255);
  }

  final bytes = BytesBuilder();
  void ascii(String s) => bytes.add(s.codeUnits);
  void u32(int v) => bytes.add(
      Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
  void u16(int v) => bytes.add(
      Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little));

  ascii('RIFF');
  u32(36 + pcm.length);
  ascii('WAVE');
  ascii('fmt ');
  u32(16);
  u16(1); // PCM
  u16(1); // mono
  u32(_rate);
  u32(_rate);
  u16(1);
  u16(8);
  ascii('data');
  u32(pcm.length);
  bytes.add(pcm);

  File(path).writeAsBytesSync(bytes.toBytes());
  stdout.writeln('  ${path.split('/').last}  ${pcm.length} muestras');
}
