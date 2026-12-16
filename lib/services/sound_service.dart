import 'dart:async';
import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'synth.dart';

/// Singleton owner of SoLoud for metronome clicks and practice loops.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  static const _initTimeout = Duration(seconds: 3);

  final SoLoud _soloud = SoLoud.instance;
  final Map<String, AudioSource> _sources = {};
  final Map<String, double> _loopVolumes = {};
  final Map<String, SoundHandle> _loops = {};
  final Map<String, int> _lastPlayedMs = {};
  final Stopwatch _clock = Stopwatch()..start();
  final Random _random = Random();

  final ValueNotifier<bool> ready = ValueNotifier(false);
  final ValueNotifier<String?> error = ValueNotifier(null);

  Future<bool>? _starting;
  AppLifecycleListener? _lifecycle;
  StreamSubscription<AudioDeviceStartFailure>? _deviceFailures;
  bool _inBackground = false;
  bool _muted = false;
  bool _wakeOnTap = false;

  bool get isMuted => _muted;

  Future<bool> start() async {
    if (ready.value) {
      if (error.value != null) _recover();
      return true;
    }
    final starting =
        _starting ??= _start().whenComplete(() => _starting = null);
    try {
      return await starting.timeout(_initTimeout);
    } on TimeoutException {
      error.value ??= 'Sound is still starting.';
      return false;
    }
  }

  Future<bool> _start() async {
    try {
      await _configureSession();
      if (!_soloud.isInitialized) {
        try {
          await _soloud.init();
        } on SoLoudPlayerAlreadyInitializedException {
          await _soloud.deinitAsync();
          await _soloud.init();
        }
      }
      _soloud.setMaxActiveVoiceCount(32);
      _deviceFailures ??= _soloud.audioDeviceStartFailures.listen(
        (_) => error.value = 'Sound stopped: the speaker could not start.',
      );
      await _loadSounds();
      _lifecycle ??= AppLifecycleListener(
        onHide: () => _setInBackground(true),
        onShow: () => _setInBackground(false),
      );
      final state = WidgetsBinding.instance.lifecycleState;
      _inBackground =
          state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
      error.value = null;
      ready.value = true;
      _loopVolumes.keys.toList().forEach(_startLoop);
      return true;
    } catch (e) {
      error.value = 'Sound could not start: $e';
      return false;
    }
  }

  Future<void> _configureSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
        ),
      );
    } catch (_) {
      // Fallback to system default session.
    }
  }

  Future<void> _loadSounds() async {
    _sources.clear();
    _sources['tick'] = await _soloud.loadMem('tick.wav', Synth.tick());
    _sources['accent'] = await _soloud.loadMem('accent.wav', Synth.accent());
    _sources['turn'] = await _soloud.loadMem('turn.wav', Synth.pageTurn());
    _sources['practice'] = await _soloud.loadMem(
      'practice.wav',
      Synth.melody([
        for (final key in [
          57, 60, 64, 69, 64, 60, 53, 57, 60, 65, 60, 57,
          55, 59, 62, 67, 62, 59, 52, 55, 59, 64, 59, 55,
        ])
          (Synth.note(key), 340),
      ]),
    );
  }

  void play(String name, {double volume = 0.45, double pitchJitter = 0.04}) {
    final source = _sources[name];
    if (_muted || _inBackground || !ready.value || source == null) return;
    if (_wakeOnTap) {
      _wakeOnTap = false;
      unawaited(_startDevice());
    }
    final now = _clock.elapsedMilliseconds;
    if (now - (_lastPlayedMs[name] ?? -1000) < 40) return;
    _lastPlayedMs[name] = now;
    final speed = 1 + (_random.nextDouble() * 2 - 1) * pitchJitter;
    _guard(() => _soloud.play(source, volume: volume, scale: speed));
  }

  void playOnBeat(String name, Duration at, {double volume = 0.6}) {
    final source = _sources[name];
    if (_muted || _inBackground || !ready.value || source == null) return;
    if (_wakeOnTap) {
      _wakeOnTap = false;
      unawaited(_startDevice());
    }
    _guard(() => _soloud.playClocked(source, at, volume: volume));
  }

  void startLoop(String name, {double volume = 0.35, double speed = 1.0}) {
    final wanted = _loopVolumes.containsKey(name);
    _loopVolumes[name] = volume;
    if (wanted) {
      setLoopVolume(name, volume);
      setLoopSpeed(name, speed);
    } else {
      _startLoop(name, speed: speed);
    }
  }

  void _startLoop(String name, {double speed = 1.0}) {
    final source = _sources[name];
    final volume = _loopVolumes[name];
    if (!ready.value || source == null || volume == null) return;
    _guard(() {
      final current = _loops[name];
      if (current != null && _soloud.getIsValidVoiceHandle(current)) {
        _soloud.setRelativePlaySpeed(current, speed);
        return;
      }
      final handle = _soloud.play(
        source,
        looping: true,
        volume: 0,
        paused: _inBackground,
      );
      _soloud.setProtectVoice(handle, true);
      _soloud.setRelativePlaySpeed(handle, speed);
      _soloud.fadeVolume(
        handle,
        _muted ? 0 : volume,
        const Duration(milliseconds: 450),
      );
      _loops[name] = handle;
    });
  }

  void setLoopSpeed(String name, double speed) {
    final handle = _loops[name];
    if (handle == null || !ready.value) return;
    _guard(() {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        _soloud.setRelativePlaySpeed(handle, speed);
      }
    });
  }

  void setLoopVolume(String name, double volume) {
    if (!_loopVolumes.containsKey(name)) return;
    _loopVolumes[name] = volume;
    final handle = _loops[name];
    if (handle == null || _muted || !ready.value) return;
    _guard(
      () => _soloud.fadeVolume(
        handle,
        volume,
        const Duration(milliseconds: 250),
      ),
    );
  }

  void stopLoop(
    String name, {
    Duration fade = const Duration(milliseconds: 300),
  }) {
    _loopVolumes.remove(name);
    final handle = _loops.remove(name);
    if (handle == null || !ready.value) return;
    _guard(() {
      if (_inBackground) {
        unawaited(_soloud.stop(handle));
      } else {
        _soloud.fadeVolume(handle, 0, fade);
        _soloud.scheduleStop(handle, fade);
      }
    });
  }

  Future<void> preparePracticeTrack({
    required String scoreId,
    String? filePath,
  }) async {
    const key = 'practice';
    // Arrête une éventuelle boucle précédente
    stopLoop(key, fade: const Duration(milliseconds: 120));

    // Libère l'ancienne source 'practice' si elle venait d'un fichier spécifique
    final previousSource = _sources.remove(key);
    if (previousSource != null) {
      try {
        await _soloud.disposeSource(previousSource);
      } catch (_) {}
    }

    if (filePath != null && filePath.isNotEmpty) {
      try {
        final loaded = await _soloud.loadFile(filePath);
        _sources[key] = loaded;
        return;
      } catch (e) {
        error.value = 'Could not load audio file: $e';
      }
    }

    // Repli sur la boucle synthétique par défaut
    _sources[key] = await _soloud.loadMem(
      'practice_$scoreId.wav',
      Synth.melody([
        for (final key in [
          57, 60, 64, 69, 64, 60, 53, 57, 60, 65, 60, 57,
          55, 59, 62, 67, 62, 59, 52, 55, 59, 64, 59, 55,
        ])
          (Synth.note(key), 340),
      ]),
    );
  }

  void keepDeviceOpen(bool keep) {
    if (!ready.value) return;
    _guard(
      () => _soloud.setAudioDeviceIdleTimeout(
        keep
            ? const Duration(seconds: 30)
            : const Duration(milliseconds: 500),
      ),
    );
  }

  void seekLoop(String name, Duration position) {
    final handle = _loops[name];
    if (handle == null || !ready.value) return;
    _guard(() {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        final safePos = position.isNegative ? Duration.zero : position;
        _soloud.seek(handle, safePos);
      }
    });
  }

  void setMuted(bool muted) {
    _muted = muted;
    if (!ready.value) return;
    _loops.forEach((name, handle) {
      final volume = muted ? 0.0 : _loopVolumes[name] ?? 0.0;
      _guard(
        () => _soloud.fadeVolume(
          handle,
          volume,
          const Duration(milliseconds: 250),
        ),
      );
    });
  }

  void _setInBackground(bool background) {
    _inBackground = background;
    if (!ready.value) return;
    for (final handle in _loops.values) {
      _guard(() {
        if (_soloud.getIsValidVoiceHandle(handle)) {
          _soloud.setPause(handle, background);
        }
      });
    }
    if (!background) {
      _wakeOnTap = kIsWeb;
      _recover();
    }
  }

  void _recover() {
    error.value = null;
    unawaited(_startDevice());
    _loopVolumes.keys.toList().forEach(_startLoop);
  }

  Future<void> _startDevice() async {
    try {
      if (kIsWeb) await _soloud.stopAudioDevice(force: true);
      await _soloud.startAudioDevice();
    } catch (e) {
      error.value = 'Sound stopped: $e';
    }
  }

  void _guard(void Function() action) {
    try {
      action();
    } catch (e) {
      if (e is SoLoudNotInitializedException ||
          e is SoLoudSoundHashNotFoundCppException ||
          e is SoLoudSoundHashNotFoundDartException) {
        ready.value = false;
      }
      error.value = 'Sound stopped: $e';
    }
  }
}
