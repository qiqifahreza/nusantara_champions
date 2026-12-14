import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'mod_config_service.dart';

enum SfxType { click, select, punch1, punch2, punch3, dash, skill, rage, dodge, ko }

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const MethodChannel _channel = MethodChannel('nusantara_champions/audio');

  bool musicEnabled = true;
  bool sfxEnabled = true;
  double musicVolume = 0.45;
  double sfxVolume = 0.8;

  bool _bgmStarted = false;
  Process? _desktopBgmProc;
  final Map<SfxType, Uint8List> _sfxCache = {};
  Uint8List? _bgmPcm;

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<void> initAndStartBgm() async {
    _bgmPcm ??= _generateBgmPcm();
    for (final type in SfxType.values) {
      _sfxCache[type] ??= _generateSfxPcm(type);
    }
    if (musicEnabled && !_bgmStarted) {
      await startBgm();
    }
  }

  Future<void> reloadModAudio() async {
    await stopBgm();
    if (musicEnabled) {
      await startBgm();
    }
  }

  Future<void> startBgm() async {
    if (!musicEnabled) return;
    _bgmStarted = true;
    final customMp3 = ModConfigService.instance.audio.bgmMp3;

    if (customMp3.isNotEmpty) {
      if (_isAndroid) {
        try {
          await _channel.invokeMethod('startBgmFile', {
            'path': customMp3,
            'volume': musicVolume,
          });
          return;
        } catch (_) {}
      } else if (!kIsWeb && (Platform.isLinux || Platform.isMacOS)) {
        await _startDesktopMp3Bgm(customMp3);
        return;
      }
    }

    if (!_isAndroid) return;
    _bgmPcm ??= _generateBgmPcm();
    try {
      await _channel.invokeMethod('startBgm', {
        'pcm': _bgmPcm,
        'volume': musicVolume,
      });
    } catch (_) {}
  }

  Future<void> _startDesktopMp3Bgm(String path) async {
    _desktopBgmProc?.kill();
    _desktopBgmProc = null;
    if (!File(path).existsSync()) return;
    try {
      if (Platform.isLinux) {
        final vol = (musicVolume * 100).round().clamp(0, 100);
        _desktopBgmProc = await Process.start(
          'ffplay',
          ['-nodisp', '-autoexit', '-loglevel', 'quiet', '-loop', '0', '-volume', '$vol', path],
        );
      } else if (Platform.isMacOS) {
        _desktopBgmProc = await Process.start('afplay', ['-v', '$musicVolume', path]);
      }
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    _bgmStarted = false;
    _desktopBgmProc?.kill();
    _desktopBgmProc = null;
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('stopBgm');
    } catch (_) {}
  }

  Future<void> updateMusicSettings(bool enabled, double volume) async {
    musicEnabled = enabled;
    musicVolume = volume.clamp(0.0, 1.0);
    if (!musicEnabled) {
      await stopBgm();
    } else if (!_bgmStarted) {
      await startBgm();
    } else if (_isAndroid) {
      try {
        await _channel.invokeMethod('setBgmVolume', {'volume': musicVolume});
      } catch (_) {}
    }
  }

  void updateSfxSettings(bool enabled, double volume) {
    sfxEnabled = enabled;
    sfxVolume = volume.clamp(0.0, 1.0);
  }

  String _customSfxPath(SfxType type) {
    final a = ModConfigService.instance.audio;
    switch (type) {
      case SfxType.punch1:
      case SfxType.punch2:
      case SfxType.punch3:
        return a.hitMp3;
      case SfxType.dash:
        return a.dashMp3;
      case SfxType.skill:
        return a.skillMp3;
      case SfxType.rage:
        return a.rageMp3;
      default:
        return '';
    }
  }

  void playSfx(SfxType type) {
    if (!sfxEnabled || sfxVolume <= 0.01) return;
    final customPath = _customSfxPath(type);
    if (customPath.isNotEmpty) {
      if (_isAndroid) {
        _channel
            .invokeMethod('playSfxFile', {'path': customPath, 'volume': sfxVolume})
            .catchError((_) {});
        return;
      } else if (!kIsWeb && Platform.isLinux && File(customPath).existsSync()) {
        final vol = (sfxVolume * 100).round().clamp(0, 100);
        Process.start(
          'ffplay',
          ['-nodisp', '-autoexit', '-loglevel', 'quiet', '-volume', '$vol', customPath],
        ).then<void>((_) {}).catchError((_) {});
        return;
      } else if (!kIsWeb && Platform.isMacOS && File(customPath).existsSync()) {
        Process.start('afplay', ['-v', '$sfxVolume', customPath])
            .then<void>((_) {})
            .catchError((_) {});
        return;
      }
    }

    if (!_isAndroid) return;
    final pcm = _sfxCache[type] ??= _generateSfxPcm(type);
    _channel
        .invokeMethod('playSfx', {'pcm': pcm, 'volume': sfxVolume})
        .catchError((_) {});
  }

  Uint8List _generateBgmPcm() {
    const sampleRate = 22050;
    const notes = [
      220.0, 261.63, 293.66, 329.63, 392.0, 329.63, 293.66, 261.63,
      220.0, 293.66, 392.0, 440.0, 392.0, 329.63, 261.63, 196.0,
    ];
    const noteSec = 0.4;
    final samplesPerNote = (sampleRate * noteSec).round();
    final totalSamples = notes.length * samplesPerNote;
    final bytes = ByteData(totalSamples * 2);

    for (int n = 0; n < notes.length; n++) {
      final freq = notes[n];
      final bassFreq = (n % 4 == 0) ? 110.0 : (n % 4 == 2 ? 146.83 : 98.0);
      for (int i = 0; i < samplesPerNote; i++) {
        final t = i / sampleRate;
        final env = exp(-t * 4.5) * (1.0 - exp(-t * 90.0));
        final bassEnv = exp(-t * 3.0);
        final lead = sin(2 * pi * freq * t) * 0.45 +
            sin(2 * pi * freq * 2.0 * t) * 0.15;
        final bass = sin(2 * pi * bassFreq * t) * 0.35;
        final sample = ((lead * env + bass * bassEnv) * 0.35 * 32767.0)
            .clamp(-32767.0, 32767.0)
            .round();
        bytes.setInt16((n * samplesPerNote + i) * 2, sample, Endian.little);
      }
    }
    return bytes.buffer.asUint8List();
  }

  Uint8List _generateSfxPcm(SfxType type) {
    const sampleRate = 22050;
    final rng = Random(type.index + 7);
    double duration = 0.15;
    switch (type) {
      case SfxType.click:
        duration = 0.07;
        break;
      case SfxType.select:
        duration = 0.16;
        break;
      case SfxType.punch1:
        duration = 0.11;
        break;
      case SfxType.punch2:
        duration = 0.15;
        break;
      case SfxType.punch3:
        duration = 0.24;
        break;
      case SfxType.dash:
        duration = 0.18;
        break;
      case SfxType.skill:
        duration = 0.28;
        break;
      case SfxType.rage:
        duration = 0.42;
        break;
      case SfxType.dodge:
        duration = 0.16;
        break;
      case SfxType.ko:
        duration = 0.55;
        break;
    }

    final count = (sampleRate * duration).round();
    final bytes = ByteData(count * 2);

    for (int i = 0; i < count; i++) {
      final t = i / sampleRate;
      final p = i / count;
      double val = 0.0;

      switch (type) {
        case SfxType.click:
          val = sin(2 * pi * (700 + 300 * p) * t) * (1 - p) * 0.5;
          break;
        case SfxType.select:
          final f = p < 0.5 ? 523.25 : 783.99;
          val = sin(2 * pi * f * t) * (1 - p * 0.7) * 0.55;
          break;
        case SfxType.punch1:
          val = (sin(2 * pi * (180 * (1 - p * 0.5)) * t) * 0.6 +
                  (rng.nextDouble() * 2 - 1) * 0.4) *
              exp(-t * 25);
          break;
        case SfxType.punch2:
          val = (sin(2 * pi * (240 * (1 - p * 0.6)) * t) * 0.6 +
                  (rng.nextDouble() * 2 - 1) * 0.45) *
              exp(-t * 18);
          break;
        case SfxType.punch3:
          val = (sin(2 * pi * (140 * (1 - p * 0.7)) * t) * 0.75 +
                  (rng.nextDouble() * 2 - 1) * 0.5) *
              exp(-t * 10);
          break;
        case SfxType.dash:
          val = (rng.nextDouble() * 2 - 1) * sin(pi * p) * 0.45 +
              sin(2 * pi * (400 + 500 * p) * t) * (1 - p) * 0.25;
          break;
        case SfxType.skill:
          val = sin(2 * pi * (300 + 500 * sin(p * pi)) * t) *
              (1 - p * 0.5) *
              0.6;
          break;
        case SfxType.rage:
          val = (sin(2 * pi * (110 + 220 * p) * t) +
                  sin(2 * pi * (165 + 330 * p) * t) * 0.5) *
              sin(pi * p) *
              0.55;
          break;
        case SfxType.dodge:
          val = sin(2 * pi * (900 + 450 * p) * t) * (1 - p) * 0.5;
          break;
        case SfxType.ko:
          val = (sin(2 * pi * (220 * (1 - p * 0.75)) * t) * 0.7 +
                  (rng.nextDouble() * 2 - 1) * 0.35) *
              (1 - p * 0.8);
          break;
      }

      final sample = (val * 32767.0).clamp(-32767.0, 32767.0).round();
      bytes.setInt16(i * 2, sample, Endian.little);
    }
    return bytes.buffer.asUint8List();
  }
}
