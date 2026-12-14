import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'audio_service.dart';
import 'mod_config_service.dart';

bool get isDesktopPlatform =>
    !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

enum ControlSlot { analog, basic, skill1, skill2, skill3 }

class ButtonPlacement {
  double nx; // 0.05 .. 0.95 of screen width
  double ny; // 0.20 .. 0.92 of screen height
  double scale; // 0.70 .. 1.45

  ButtonPlacement({
    required this.nx,
    required this.ny,
    this.scale = 1.0,
  });

  Map<String, dynamic> toJson() => {'nx': nx, 'ny': ny, 'sc': scale};

  factory ButtonPlacement.fromJson(Map<String, dynamic> j, ButtonPlacement fallback) =>
      ButtonPlacement(
        nx: ((j['nx'] as num?)?.toDouble() ?? fallback.nx).clamp(0.05, 0.95),
        ny: ((j['ny'] as num?)?.toDouble() ?? fallback.ny).clamp(0.18, 0.93),
        scale: ((j['sc'] as num?)?.toDouble() ?? fallback.scale).clamp(0.70, 1.45),
      );

  ButtonPlacement copy() => ButtonPlacement(nx: nx, ny: ny, scale: scale);
}

class MobileControlLayout {
  double opacity;
  Map<ControlSlot, ButtonPlacement> slots;

  MobileControlLayout({
    this.opacity = 0.9,
    required this.slots,
  });

  factory MobileControlLayout.defaults() => MobileControlLayout(
        opacity: 0.92,
        slots: {
          ControlSlot.analog: ButtonPlacement(nx: 0.11, ny: 0.79, scale: 1.0),
          ControlSlot.basic: ButtonPlacement(nx: 0.90, ny: 0.80, scale: 1.0),
          ControlSlot.skill1: ButtonPlacement(nx: 0.77, ny: 0.84, scale: 1.0),
          ControlSlot.skill2: ButtonPlacement(nx: 0.80, ny: 0.64, scale: 1.0),
          ControlSlot.skill3: ButtonPlacement(nx: 0.90, ny: 0.55, scale: 1.0),
        },
      );

  factory MobileControlLayout.leftHanded() => MobileControlLayout(
        opacity: 0.92,
        slots: {
          ControlSlot.analog: ButtonPlacement(nx: 0.89, ny: 0.79, scale: 1.0),
          ControlSlot.basic: ButtonPlacement(nx: 0.10, ny: 0.80, scale: 1.0),
          ControlSlot.skill1: ButtonPlacement(nx: 0.23, ny: 0.84, scale: 1.0),
          ControlSlot.skill2: ButtonPlacement(nx: 0.20, ny: 0.64, scale: 1.0),
          ControlSlot.skill3: ButtonPlacement(nx: 0.10, ny: 0.55, scale: 1.0),
        },
      );

  MobileControlLayout copy() => MobileControlLayout(
        opacity: opacity,
        slots: slots.map((k, v) => MapEntry(k, v.copy())),
      );

  Map<String, dynamic> toJson() => {
        'op': opacity,
        'slots': slots.map((k, v) => MapEntry(k.name, v.toJson())),
      };

  factory MobileControlLayout.fromJson(Map<String, dynamic> j) {
    final def = MobileControlLayout.defaults();
    final rawSlots = (j['slots'] as Map?) ?? {};
    final parsed = <ControlSlot, ButtonPlacement>{};
    for (final slot in ControlSlot.values) {
      final raw = rawSlots[slot.name];
      parsed[slot] = raw is Map<String, dynamic>
          ? ButtonPlacement.fromJson(raw, def.slots[slot]!)
          : def.slots[slot]!.copy();
    }
    return MobileControlLayout(
      opacity: ((j['op'] as num?)?.toDouble() ?? 0.92).clamp(0.35, 1.0),
      slots: parsed,
    );
  }
}

enum DesktopAction { moveLeft, moveRight, basicAttack, skill1, skill2, skill3, pause }

class DesktopKeyBindings {
  Map<DesktopAction, int> keyIds;

  DesktopKeyBindings({required this.keyIds});

  factory DesktopKeyBindings.defaults() => DesktopKeyBindings(
        keyIds: {
          DesktopAction.moveLeft: LogicalKeyboardKey.keyA.keyId,
          DesktopAction.moveRight: LogicalKeyboardKey.keyD.keyId,
          DesktopAction.basicAttack: LogicalKeyboardKey.keyJ.keyId,
          DesktopAction.skill1: LogicalKeyboardKey.keyK.keyId,
          DesktopAction.skill2: LogicalKeyboardKey.keyL.keyId,
          DesktopAction.skill3: LogicalKeyboardKey.keyU.keyId,
          DesktopAction.pause: LogicalKeyboardKey.escape.keyId,
        },
      );

  int keyIdOf(DesktopAction action) =>
      keyIds[action] ?? DesktopKeyBindings.defaults().keyIds[action]!;

  String labelOf(DesktopAction action) {
    final id = keyIdOf(action);
    final key = LogicalKeyboardKey.findKeyByKeyId(id) ?? LogicalKeyboardKey(id);
    if (key == LogicalKeyboardKey.space) return 'SPACE';
    if (key == LogicalKeyboardKey.escape) return 'ESC';
    if (key == LogicalKeyboardKey.arrowLeft) return '←';
    if (key == LogicalKeyboardKey.arrowRight) return '→';
    if (key == LogicalKeyboardKey.arrowUp) return '↑';
    if (key == LogicalKeyboardKey.arrowDown) return '↓';
    if (key == LogicalKeyboardKey.shiftLeft || key == LogicalKeyboardKey.shiftRight) return 'SHIFT';
    final lbl = key.keyLabel.trim();
    return lbl.isEmpty ? 'KEY' : lbl.toUpperCase();
  }

  Map<String, dynamic> toJson() => keyIds.map((k, v) => MapEntry(k.name, v));

  factory DesktopKeyBindings.fromJson(Map<String, dynamic> j) {
    final def = DesktopKeyBindings.defaults();
    final map = <DesktopAction, int>{};
    for (final a in DesktopAction.values) {
      map[a] = (j[a.name] as num?)?.toInt() ?? def.keyIds[a]!;
    }
    return DesktopKeyBindings(keyIds: map);
  }
}

class SettingsService extends ChangeNotifier {
  String _language = 'id';
  bool _musicEnabled = true;
  bool _sfxEnabled = true;
  double _musicVolume = 0.45;
  double _sfxVolume = 0.8;
  String _selectedMapId = ModConfigService.instance.defaultMapId;
  DesktopKeyBindings _keyBindings = DesktopKeyBindings.defaults();
  MobileControlLayout _mobileLayout = MobileControlLayout.defaults();

  String get language => _language;
  bool get musicEnabled => _musicEnabled;
  bool get sfxEnabled => _sfxEnabled;
  double get musicVolume => _musicVolume;
  double get sfxVolume => _sfxVolume;
  DesktopKeyBindings get keyBindings => _keyBindings;
  MobileControlLayout get mobileLayout => _mobileLayout;

  String get selectedMapId {
    final maps = ModConfigService.instance.maps;
    if (maps.any((m) => m.id == _selectedMapId)) return _selectedMapId;
    return ModConfigService.instance.defaultMapId;
  }

  File? _settingsFile() {
    if (kIsWeb) return null;
    try {
      final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
      if (home != null && home.isNotEmpty) {
        return File('$home${Platform.pathSeparator}.nusantara_champions_settings.json');
      }
      return File('${Directory.systemTemp.path}${Platform.pathSeparator}nc_settings.json');
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    final f = _settingsFile();
    if (f == null || !await f.exists()) return;
    try {
      final data = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      _language = data['lang'] as String? ?? _language;
      _musicEnabled = data['music'] as bool? ?? _musicEnabled;
      _sfxEnabled = data['sfx'] as bool? ?? _sfxEnabled;
      _musicVolume = (data['musicVol'] as num?)?.toDouble() ?? _musicVolume;
      _sfxVolume = (data['sfxVol'] as num?)?.toDouble() ?? _sfxVolume;
      if (data['keys'] is Map<String, dynamic>) {
        _keyBindings = DesktopKeyBindings.fromJson(data['keys'] as Map<String, dynamic>);
      }
      if (data['mobileLayout'] is Map<String, dynamic>) {
        _mobileLayout = MobileControlLayout.fromJson(data['mobileLayout'] as Map<String, dynamic>);
      }
      AudioService.instance.updateMusicSettings(_musicEnabled, _musicVolume);
      AudioService.instance.updateSfxSettings(_sfxEnabled, _sfxVolume);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    final f = _settingsFile();
    if (f == null) return;
    try {
      await f.writeAsString(jsonEncode({
        'lang': _language,
        'music': _musicEnabled,
        'sfx': _sfxEnabled,
        'musicVol': _musicVolume,
        'sfxVol': _sfxVolume,
        'keys': _keyBindings.toJson(),
        'mobileLayout': _mobileLayout.toJson(),
      }));
    } catch (_) {}
  }

  void setLanguage(String lang) {
    if (_language == lang) return;
    _language = lang;
    _save();
    notifyListeners();
  }

  void setMusicEnabled(bool enabled) {
    _musicEnabled = enabled;
    AudioService.instance.updateMusicSettings(_musicEnabled, _musicVolume);
    _save();
    notifyListeners();
  }

  void setMusicVolume(double volume) {
    _musicVolume = volume.clamp(0.0, 1.0);
    AudioService.instance.updateMusicSettings(_musicEnabled, _musicVolume);
    _save();
    notifyListeners();
  }

  void setSfxEnabled(bool enabled) {
    _sfxEnabled = enabled;
    AudioService.instance.updateSfxSettings(_sfxEnabled, _sfxVolume);
    _save();
    notifyListeners();
  }

  void setSfxVolume(double volume) {
    _sfxVolume = volume.clamp(0.0, 1.0);
    AudioService.instance.updateSfxSettings(_sfxEnabled, _sfxVolume);
    _save();
    notifyListeners();
  }

  void setSelectedMapId(String mapId) {
    _selectedMapId = mapId;
    notifyListeners();
  }

  void setDesktopKey(DesktopAction action, int keyId) {
    // Swap if already assigned to another action
    final existing = _keyBindings.keyIds.entries
        .where((e) => e.value == keyId && e.key != action)
        .map((e) => e.key)
        .toList();
    final oldKeyId = _keyBindings.keyIdOf(action);
    for (final other in existing) {
      _keyBindings.keyIds[other] = oldKeyId;
    }
    _keyBindings.keyIds[action] = keyId;
    _save();
    notifyListeners();
  }

  void resetDesktopKeys() {
    _keyBindings = DesktopKeyBindings.defaults();
    _save();
    notifyListeners();
  }

  void setMobileLayout(MobileControlLayout layout) {
    _mobileLayout = layout.copy();
    _save();
    notifyListeners();
  }

  void resetMobileLayout() {
    _mobileLayout = MobileControlLayout.defaults();
    _save();
    notifyListeners();
  }
}
