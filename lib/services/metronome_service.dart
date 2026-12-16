import 'dart:async';

/// Steady beat scheduler anchored to a monotonic stopwatch.
class MetronomeService {
  MetronomeService(this.onTick);

  final void Function(int beat, Duration at) onTick;
  final Stopwatch _clock = Stopwatch();
  final List<int> _tapTimestampsMs = [];

  Timer? _timer;
  Duration _interval = Duration.zero;
  Duration _next = Duration.zero;
  int _beat = 0;

  bool get running => _timer != null;

  void start(int bpm) {
    stop();
    _interval = _intervalFor(bpm);
    _beat = 0;
    _next = Duration.zero;
    _clock
      ..reset()
      ..start();
    _schedule();
  }

  void setBpm(int bpm) {
    final interval = _intervalFor(bpm);
    _next += interval - _interval;
    _interval = interval;
    if (running) {
      _timer!.cancel();
      _schedule();
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  int? recordTapTempo(int nowMs) {
    if (_tapTimestampsMs.isNotEmpty &&
        nowMs - _tapTimestampsMs.last > 2000) {
      _tapTimestampsMs.clear();
    }
    _tapTimestampsMs.add(nowMs);
    if (_tapTimestampsMs.length > 5) {
      _tapTimestampsMs.removeAt(0);
    }
    if (_tapTimestampsMs.length < 2) return null;
    var sumGaps = 0;
    for (var i = 1; i < _tapTimestampsMs.length; i++) {
      sumGaps += _tapTimestampsMs[i] - _tapTimestampsMs[i - 1];
    }
    final avgMs = sumGaps / (_tapTimestampsMs.length - 1);
    if (avgMs <= 0) return null;
    return (60000 / avgMs).round().clamp(30, 300);
  }

  void _schedule() {
    final delay = _next - _clock.elapsed;
    _timer = Timer(delay.isNegative ? Duration.zero : delay, _fire);
  }

  void _fire() {
    final late = _clock.elapsed - _next;
    if (late > _maxLate) {
      final missed = late.inMicroseconds ~/ _interval.inMicroseconds + 1;
      _beat += missed;
      _next += _interval * missed;
      _schedule();
      return;
    }
    final timer = _timer;
    onTick(_beat, _next);
    if (_timer != timer) return;
    _beat++;
    _next += _interval;
    _schedule();
  }

  static const _maxLate = Duration(milliseconds: 80);

  static Duration _intervalFor(int bpm) =>
      Duration(microseconds: 60000000 ~/ bpm.clamp(30, 300));
}
