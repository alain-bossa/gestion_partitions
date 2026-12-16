import 'dart:math';
import 'dart:typed_data';

/// Generates crisp mono WAV audio bytes in memory for SoLoud.
abstract final class Synth {
  static const _rate = 44100;

  static Uint8List tick() => tone(hz: 1650, ms: 32, decay: 130);
  static Uint8List accent() => tone(hz: 2450, ms: 36, decay: 120);
  static Uint8List pageTurn() => noise(ms: 65, decay: 55);

  static Uint8List noise({int ms = 100, double decay = 35}) {
    final random = Random(11);
    final frames = _rate * ms ~/ 1000;
    return _wav([
      for (var i = 0; i < frames; i++)
        (random.nextDouble() * 2 - 1) *
            exp(-decay * i / _rate) *
            _release(i, frames),
    ]);
  }

  static double note(int midi) => 440 * pow(2, (midi - 69) / 12).toDouble();

  static Uint8List tone({
    required double hz,
    double? toHz,
    int ms = 150,
    double decay = 25,
    List<double> harmonics = const [1],
  }) =>
      _wav(_tone(hz, toHz ?? hz, ms, decay, harmonics));

  static Uint8List melody(
    List<(double, int)> notes, {
    double decay = 4.5,
    List<double> harmonics = const [1, 0.35, 0.12],
  }) =>
      _wav([
        for (final (hz, ms) in notes)
          ...(hz > 0
              ? _tone(hz, hz, ms, decay, harmonics)
              : List.filled(_rate * ms ~/ 1000, 0.0)),
      ]);

  static List<double> _tone(
    double hz,
    double toHz,
    int ms,
    double decay,
    List<double> harmonics,
  ) {
    final frames = _rate * ms ~/ 1000;
    final norm = harmonics.fold<double>(0, (sum, level) => sum + level);
    final out = List<double>.filled(frames, 0);
    var phase = 0.0;
    for (var i = 0; i < frames; i++) {
      final t = i / _rate;
      phase += 2 * pi * hz * pow(toHz / hz, i / frames) / _rate;
      var value = 0.0;
      for (var h = 0; h < harmonics.length; h++) {
        value += harmonics[h] * sin(phase * (h + 1));
      }
      final attack = min(1.0, t * 500);
      out[i] = value / norm * attack * exp(-decay * t) * _release(i, frames);
    }
    return out;
  }

  static double _release(int i, int frames) =>
      min(1.0, (frames - i) / (_rate * 0.005));

  static Uint8List _wav(List<double> samples) {
    final bytes = ByteData(44 + samples.length * 2);
    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    bytes.setUint32(4, 36 + samples.length * 2, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, _rate, Endian.little);
    bytes.setUint32(28, _rate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    bytes.setUint32(40, samples.length * 2, Endian.little);
    for (var i = 0; i < samples.length; i++) {
      final value = samples[i].clamp(-1.0, 1.0) * 0.45;
      bytes.setInt16(44 + i * 2, (value * 32767).round(), Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
