import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/element_type.dart';

Color parseHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  var clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) clean = 'FF$clean';
  if (clean.length != 8) return fallback;
  final val = int.tryParse(clean, radix: 16);
  return val != null ? Color(val) : fallback;
}

class HomeModConfig {
  final String backgroundType;
  final Color backgroundColor1;
  final Color backgroundColor2;
  final String backgroundImage;
  final String logoTitle;
  final String logoSubtitle;
  final Color logoTitleColor;
  final Color logoStrokeColor;
  final Color logoBannerColor;
  final double logoTitleSize;
  final String logoImage;
  final double logoImageHeight;
  final String playText;
  final String playImage;
  final String settingsText;
  final String settingsImage;
  final String aboutText;
  final String aboutImage;
  final Color buttonPrimaryBgColor;
  final Color buttonPrimaryBorderColor;
  final Color buttonBgColor;
  final Color buttonBorderColor;
  final double buttonBorderWidth;
  final double buttonBorderRadius;
  final Color buttonTextColor;

  const HomeModConfig({
    this.backgroundType = 'procedural_temple',
    this.backgroundColor1 = const Color(0xFF1A1815),
    this.backgroundColor2 = const Color(0xFF2F2A24),
    this.backgroundImage = '',
    this.logoTitle = 'NUSANTARA',
    this.logoSubtitle = 'CHAMPIONS',
    this.logoTitleColor = const Color(0xFF1A1816),
    this.logoStrokeColor = Colors.white,
    this.logoBannerColor = const Color(0xFFE04848),
    this.logoTitleSize = 44.0,
    this.logoImage = '',
    this.logoImageHeight = 130.0,
    this.playText = 'Play Game',
    this.playImage = '',
    this.settingsText = 'Pengaturan',
    this.settingsImage = '',
    this.aboutText = 'Tentang',
    this.aboutImage = '',
    this.buttonPrimaryBgColor = const Color(0xFF7B2424),
    this.buttonPrimaryBorderColor = const Color(0xFFFF8A80),
    this.buttonBgColor = Colors.black,
    this.buttonBorderColor = const Color(0xFF616161),
    this.buttonBorderWidth = 1.5,
    this.buttonBorderRadius = 10.0,
    this.buttonTextColor = Colors.white,
  });

  factory HomeModConfig.fromJson(Map<String, dynamic> j) => HomeModConfig(
        backgroundType: j['backgroundType'] as String? ?? 'procedural_temple',
        backgroundColor1: parseHexColor(j['backgroundColor1'] as String?, const Color(0xFF1A1815)),
        backgroundColor2: parseHexColor(j['backgroundColor2'] as String?, const Color(0xFF2F2A24)),
        backgroundImage: j['backgroundImage'] as String? ?? '',
        logoTitle: j['logoTitle'] as String? ?? 'NUSANTARA',
        logoSubtitle: j['logoSubtitle'] as String? ?? 'CHAMPIONS',
        logoTitleColor: parseHexColor(j['logoTitleColor'] as String?, const Color(0xFF1A1816)),
        logoStrokeColor: parseHexColor(j['logoStrokeColor'] as String?, Colors.white),
        logoBannerColor: parseHexColor(j['logoBannerColor'] as String?, const Color(0xFFE04848)),
        logoTitleSize: (j['logoTitleSize'] as num?)?.toDouble() ?? 44.0,
        logoImage: j['logoImage'] as String? ?? '',
        logoImageHeight: (j['logoImageHeight'] as num?)?.toDouble() ?? 130.0,
        playText: j['playText'] as String? ?? 'Play Game',
        playImage: j['playImage'] as String? ?? '',
        settingsText: j['settingsText'] as String? ?? 'Pengaturan',
        settingsImage: j['settingsImage'] as String? ?? '',
        aboutText: j['aboutText'] as String? ?? 'Tentang',
        aboutImage: j['aboutImage'] as String? ?? '',
        buttonPrimaryBgColor: parseHexColor(j['buttonPrimaryBgColor'] as String?, const Color(0xFF7B2424)),
        buttonPrimaryBorderColor: parseHexColor(j['buttonPrimaryBorderColor'] as String?, const Color(0xFFFF8A80)),
        buttonBgColor: parseHexColor(j['buttonBgColor'] as String?, Colors.black),
        buttonBorderColor: parseHexColor(j['buttonBorderColor'] as String?, const Color(0xFF616161)),
        buttonBorderWidth: (j['buttonBorderWidth'] as num?)?.toDouble() ?? 1.5,
        buttonBorderRadius: (j['buttonBorderRadius'] as num?)?.toDouble() ?? 10.0,
        buttonTextColor: parseHexColor(j['buttonTextColor'] as String?, Colors.white),
      );
}

class ModeSelectModConfig {
  final String pageTitle;
  final String pageTitleImage;
  final String singleTitle;
  final String singleTitleImage;
  final String singleDesc;
  final String singleDescImage;
  final String singleBtnText;
  final String singleBtnImage;
  final Color singleBgColor;
  final Color singleBorderColor;
  final double singleBorderWidth;
  final double singleBorderRadius;
  final String multiTitle;
  final String multiTitleImage;
  final String multiDesc;
  final String multiDescImage;
  final String multiBtnText;
  final String multiBtnImage;
  final Color multiBgColor;
  final Color multiBorderColor;
  final double multiBorderWidth;
  final double multiBorderRadius;

  const ModeSelectModConfig({
    this.pageTitle = 'PILIH MODE PERTARUNGAN',
    this.pageTitleImage = '',
    this.singleTitle = 'SINGLE PLAYER',
    this.singleTitleImage = '',
    this.singleDesc = 'Pertempuran 1 vs Komputer (Mode Offline).',
    this.singleDescImage = '',
    this.singleBtnText = 'Mulai Latihan',
    this.singleBtnImage = '',
    this.singleBgColor = Colors.black,
    this.singleBorderColor = const Color(0xFFFFB74D),
    this.singleBorderWidth = 1.8,
    this.singleBorderRadius = 14.0,
    this.multiTitle = 'MULTIPLAYER',
    this.multiTitleImage = '',
    this.multiDesc = 'Pertempuran 1 vs 1 Player (WiFi yang sama).',
    this.multiDescImage = '',
    this.multiBtnText = 'Buat Room / Gabung Room',
    this.multiBtnImage = '',
    this.multiBgColor = Colors.black,
    this.multiBorderColor = const Color(0xFF38BDF8),
    this.multiBorderWidth = 1.8,
    this.multiBorderRadius = 14.0,
  });

  factory ModeSelectModConfig.fromJson(Map<String, dynamic> j) => ModeSelectModConfig(
        pageTitle: j['pageTitle'] as String? ?? 'PILIH MODE PERTARUNGAN',
        pageTitleImage: j['pageTitleImage'] as String? ?? '',
        singleTitle: j['singleTitle'] as String? ?? 'SINGLE PLAYER',
        singleTitleImage: j['singleTitleImage'] as String? ?? '',
        singleDesc: j['singleDesc'] as String? ?? 'Pertempuran 1 vs Komputer (Mode Offline).',
        singleDescImage: j['singleDescImage'] as String? ?? '',
        singleBtnText: j['singleBtnText'] as String? ?? 'Mulai Latihan',
        singleBtnImage: j['singleBtnImage'] as String? ?? '',
        singleBgColor: parseHexColor(j['singleBgColor'] as String?, Colors.black),
        singleBorderColor: parseHexColor(j['singleBorderColor'] as String?, const Color(0xFFFFB74D)),
        singleBorderWidth: (j['singleBorderWidth'] as num?)?.toDouble() ?? 1.8,
        singleBorderRadius: (j['singleBorderRadius'] as num?)?.toDouble() ?? 14.0,
        multiTitle: j['multiTitle'] as String? ?? 'MULTIPLAYER',
        multiTitleImage: j['multiTitleImage'] as String? ?? '',
        multiDesc: j['multiDesc'] as String? ?? 'Pertempuran 1 vs 1 Player (WiFi yang sama).',
        multiDescImage: j['multiDescImage'] as String? ?? '',
        multiBtnText: j['multiBtnText'] as String? ?? 'Buat Room / Gabung Room',
        multiBtnImage: j['multiBtnImage'] as String? ?? '',
        multiBgColor: parseHexColor(j['multiBgColor'] as String?, Colors.black),
        multiBorderColor: parseHexColor(j['multiBorderColor'] as String?, const Color(0xFF38BDF8)),
        multiBorderWidth: (j['multiBorderWidth'] as num?)?.toDouble() ?? 1.8,
        multiBorderRadius: (j['multiBorderRadius'] as num?)?.toDouble() ?? 14.0,
      );
}

class ElementModOverride {
  final String nameId;
  final String nameEn;
  final Color primaryColor;
  final Color secondaryColor;
  final String customLogo;

  const ElementModOverride({
    required this.nameId,
    required this.nameEn,
    required this.primaryColor,
    required this.secondaryColor,
    this.customLogo = '',
  });
}

class ElementSelectModConfig {
  final String backgroundType;
  final Color backgroundColor1;
  final Color backgroundColor2;
  final String backgroundImage;
  final String headerText;
  final String headerImage;
  final String selectBtnText;
  final String selectBtnImage;
  final String readyBtnText;
  final String readyBtnImage;
  final Color gridBorderColor;
  final Color p1HighlightColor;
  final Color p2HighlightColor;
  final Map<String, ElementModOverride> elements;

  const ElementSelectModConfig({
    this.backgroundType = 'procedural_temple',
    this.backgroundColor1 = const Color(0xFF1A1815),
    this.backgroundColor2 = const Color(0xFF2F2A24),
    this.backgroundImage = '',
    this.headerText = 'Pilih Elemen Anda',
    this.headerImage = '',
    this.selectBtnText = 'Pilih',
    this.selectBtnImage = '',
    this.readyBtnText = 'Siap',
    this.readyBtnImage = '',
    this.gridBorderColor = Colors.white54,
    this.p1HighlightColor = const Color(0xFFFF4D4D),
    this.p2HighlightColor = const Color(0xFF38BDF8),
    this.elements = const {},
  });

  factory ElementSelectModConfig.fromJson(Map<String, dynamic> j) {
    final rawEls = (j['elements'] as Map?) ?? {};
    final parsedEls = <String, ElementModOverride>{};
    for (final e in ElementType.values) {
      final entry = rawEls[e.name] as Map?;
      parsedEls[e.name] = ElementModOverride(
        nameId: entry?['nameId'] as String? ?? e.displayName('id'),
        nameEn: entry?['nameEn'] as String? ?? e.displayName('en'),
        primaryColor: parseHexColor(entry?['primaryColor'] as String?, e.primaryColor),
        secondaryColor: parseHexColor(entry?['secondaryColor'] as String?, e.secondaryColor),
        customLogo: entry?['customLogo'] as String? ?? '',
      );
    }
    return ElementSelectModConfig(
      backgroundType: j['backgroundType'] as String? ?? 'procedural_temple',
      backgroundColor1: parseHexColor(j['backgroundColor1'] as String?, const Color(0xFF1A1815)),
      backgroundColor2: parseHexColor(j['backgroundColor2'] as String?, const Color(0xFF2F2A24)),
      backgroundImage: j['backgroundImage'] as String? ?? '',
      headerText: j['headerText'] as String? ?? 'Pilih Elemen Anda',
      headerImage: j['headerImage'] as String? ?? '',
      selectBtnText: j['selectBtnText'] as String? ?? 'Pilih',
      selectBtnImage: j['selectBtnImage'] as String? ?? '',
      readyBtnText: j['readyBtnText'] as String? ?? 'Siap',
      readyBtnImage: j['readyBtnImage'] as String? ?? '',
      gridBorderColor: parseHexColor(j['gridBorderColor'] as String?, Colors.white54),
      p1HighlightColor: parseHexColor(j['p1HighlightColor'] as String?, const Color(0xFFFF4D4D)),
      p2HighlightColor: parseHexColor(j['p2HighlightColor'] as String?, const Color(0xFF38BDF8)),
      elements: parsedEls,
    );
  }
}

class StickmanModConfig {
  final Color bodyColor;
  final double boneWidth;
  final double headRadius;
  final double glowWidth;
  final double glowBlur;
  final double scaleMultiplier;
  final Color pedestalTopColor;
  final Color pedestalBottomColor;
  final int auraParticleCount;
  final double auraParticleSize;
  final double auraParticleSpeed;
  final int hitBurstCount;
  final Color rageAuraColor;

  const StickmanModConfig({
    this.bodyColor = const Color(0xFF0B0B0D),
    this.boneWidth = 5.2,
    this.headRadius = 9.0,
    this.glowWidth = 8.5,
    this.glowBlur = 4.5,
    this.scaleMultiplier = 1.0,
    this.pedestalTopColor = const Color(0xFF3B3E42),
    this.pedestalBottomColor = const Color(0xFF131416),
    this.auraParticleCount = 6,
    this.auraParticleSize = 3.2,
    this.auraParticleSpeed = 3.5,
    this.hitBurstCount = 12,
    this.rageAuraColor = const Color(0xFFFF3B1F),
  });

  factory StickmanModConfig.fromJson(Map<String, dynamic> j) => StickmanModConfig(
        bodyColor: parseHexColor(j['bodyColor'] as String?, const Color(0xFF0B0B0D)),
        boneWidth: (j['boneWidth'] as num?)?.toDouble() ?? 5.2,
        headRadius: (j['headRadius'] as num?)?.toDouble() ?? 9.0,
        glowWidth: (j['glowWidth'] as num?)?.toDouble() ?? 8.5,
        glowBlur: (j['glowBlur'] as num?)?.toDouble() ?? 4.5,
        scaleMultiplier: (j['scaleMultiplier'] as num?)?.toDouble() ?? 1.0,
        pedestalTopColor: parseHexColor(j['pedestalTopColor'] as String?, const Color(0xFF3B3E42)),
        pedestalBottomColor: parseHexColor(j['pedestalBottomColor'] as String?, const Color(0xFF131416)),
        auraParticleCount: (j['auraParticleCount'] as num?)?.toInt() ?? 6,
        auraParticleSize: (j['auraParticleSize'] as num?)?.toDouble() ?? 3.2,
        auraParticleSpeed: (j['auraParticleSpeed'] as num?)?.toDouble() ?? 3.5,
        hitBurstCount: (j['hitBurstCount'] as num?)?.toInt() ?? 12,
        rageAuraColor: parseHexColor(j['rageAuraColor'] as String?, const Color(0xFFFF3B1F)),
      );
}

class EffectsModConfig {
  final String effectBlendMode;
  final double effectScale;
  final String auraEffect;
  final String attackEffect;
  final String skill2Effect;
  final String rageEffect;
  final String hitEffect;

  const EffectsModConfig({
    this.effectBlendMode = 'screen',
    this.effectScale = 1.0,
    this.auraEffect = '',
    this.attackEffect = '',
    this.skill2Effect = '',
    this.rageEffect = '',
    this.hitEffect = '',
  });

  factory EffectsModConfig.fromJson(Map<String, dynamic> j) => EffectsModConfig(
        effectBlendMode: j['effectBlendMode'] as String? ?? 'screen',
        effectScale: (j['effectScale'] as num?)?.toDouble() ?? 1.0,
        auraEffect: j['auraEffect'] as String? ?? '',
        attackEffect: j['attackEffect'] as String? ?? '',
        skill2Effect: j['skill2Effect'] as String? ?? '',
        rageEffect: j['rageEffect'] as String? ?? '',
        hitEffect: j['hitEffect'] as String? ?? '',
      );
}

class AudioModConfig {
  final String bgmMp3;
  final String hitMp3;
  final String dashMp3;
  final String skillMp3;
  final String rageMp3;

  const AudioModConfig({
    this.bgmMp3 = '',
    this.hitMp3 = '',
    this.dashMp3 = '',
    this.skillMp3 = '',
    this.rageMp3 = '',
  });

  factory AudioModConfig.fromJson(Map<String, dynamic> j) => AudioModConfig(
        bgmMp3: j['bgmMp3'] as String? ?? '',
        hitMp3: j['hitMp3'] as String? ?? '',
        dashMp3: j['dashMp3'] as String? ?? '',
        skillMp3: j['skillMp3'] as String? ?? '',
        rageMp3: j['rageMp3'] as String? ?? '',
      );
}

class HudModConfig {
  final String healthBarStyle;
  final double healthBarHeight;
  final double healthBarRadius;
  final double healthBarBorderWidth;
  final Color healthBarBorderColor;
  final Color healthBarBgColor;
  final Color healthColorLow;
  final Color healthColorMid;
  final Color healthColorHigh;
  final String profileShape;
  final double profileSize;
  final double profileBorderWidth;
  final Color profileBgColor;
  final bool showHpNumber;

  const HudModConfig({
    this.healthBarStyle = 'gradient',
    this.healthBarHeight = 20.0,
    this.healthBarRadius = 6.0,
    this.healthBarBorderWidth = 1.5,
    this.healthBarBorderColor = Colors.white,
    this.healthBarBgColor = const Color(0xFF1A2942),
    this.healthColorLow = const Color(0xFFB71C1C),
    this.healthColorMid = const Color(0xFFFFB300),
    this.healthColorHigh = const Color(0xFF76FF03),
    this.profileShape = 'circle',
    this.profileSize = 34.0,
    this.profileBorderWidth = 2.2,
    this.profileBgColor = Colors.black,
    this.showHpNumber = true,
  });

  factory HudModConfig.fromJson(Map<String, dynamic> j) => HudModConfig(
        healthBarStyle: j['healthBarStyle'] as String? ?? 'gradient',
        healthBarHeight: (j['healthBarHeight'] as num?)?.toDouble() ?? 20.0,
        healthBarRadius: (j['healthBarRadius'] as num?)?.toDouble() ?? 6.0,
        healthBarBorderWidth: (j['healthBarBorderWidth'] as num?)?.toDouble() ?? 1.5,
        healthBarBorderColor: parseHexColor(j['healthBarBorderColor'] as String?, Colors.white),
        healthBarBgColor: parseHexColor(j['healthBarBgColor'] as String?, const Color(0xFF1A2942)),
        healthColorLow: parseHexColor(j['healthColorLow'] as String?, const Color(0xFFB71C1C)),
        healthColorMid: parseHexColor(j['healthColorMid'] as String?, const Color(0xFFFFB300)),
        healthColorHigh: parseHexColor(j['healthColorHigh'] as String?, const Color(0xFF76FF03)),
        profileShape: j['profileShape'] as String? ?? 'circle',
        profileSize: (j['profileSize'] as num?)?.toDouble() ?? 34.0,
        profileBorderWidth: (j['profileBorderWidth'] as num?)?.toDouble() ?? 2.2,
        profileBgColor: parseHexColor(j['profileBgColor'] as String?, Colors.black),
        showHpNumber: j['showHpNumber'] as bool? ?? true,
      );
}

class MapModConfig {
  final String id;
  final String nameId;
  final String nameEn;
  final String type;
  final Color skyTopColor;
  final Color skyBottomColor;
  final Color groundColor;
  final Color groundLineColor;
  final String imagePath;

  const MapModConfig({
    required this.id,
    required this.nameId,
    required this.nameEn,
    required this.type,
    required this.skyTopColor,
    required this.skyBottomColor,
    required this.groundColor,
    required this.groundLineColor,
    this.imagePath = '',
  });

  String displayName(String lang) => lang == 'id' ? nameId : nameEn;

  factory MapModConfig.fromJson(Map<String, dynamic> j) => MapModConfig(
        id: j['id'] as String? ?? 'mountain',
        nameId: j['nameId'] as String? ?? 'Puncak Awan',
        nameEn: j['nameEn'] as String? ?? 'Cloud Peaks',
        type: j['type'] as String? ?? 'procedural_mountain',
        skyTopColor: parseHexColor(j['skyTopColor'] as String?, const Color(0xFF0A244D)),
        skyBottomColor: parseHexColor(j['skyBottomColor'] as String?, const Color(0xFFA9C9DF)),
        groundColor: parseHexColor(j['groundColor'] as String?, const Color(0xFF2F3136)),
        groundLineColor: parseHexColor(j['groundLineColor'] as String?, const Color(0xFF9FB4C7)),
        imagePath: j['imagePath'] as String? ?? '',
      );
}

class ModConfigService extends ChangeNotifier {
  ModConfigService._();
  static final ModConfigService instance = ModConfigService._();

  String version = '1.0.0';
  HomeModConfig home = const HomeModConfig();
  ModeSelectModConfig modeSelect = const ModeSelectModConfig();
  ElementSelectModConfig elementSelect = const ElementSelectModConfig();
  StickmanModConfig stickman = const StickmanModConfig();
  EffectsModConfig effects = const EffectsModConfig();
  AudioModConfig audio = const AudioModConfig();
  HudModConfig hud = const HudModConfig();
  String defaultMapId = 'mountain';
  List<MapModConfig> maps = const [
    MapModConfig(
      id: 'mountain',
      nameId: 'Puncak Awan',
      nameEn: 'Cloud Peaks',
      type: 'procedural_mountain',
      skyTopColor: Color(0xFF0A244D),
      skyBottomColor: Color(0xFFA9C9DF),
      groundColor: Color(0xFF2F3136),
      groundLineColor: Color(0xFF9FB4C7),
    ),
  ];

  Future<void> load() async {
    String? raw;
    if (!kIsWeb) {
      try {
        final localFile = File('assets/mod/game_config.json');
        if (await localFile.exists()) {
          raw = await localFile.readAsString();
        }
      } catch (_) {}
    }
    if (raw == null) {
      try {
        raw = await rootBundle.loadString('assets/mod/game_config.json');
      } catch (_) {}
    }
    if (raw == null) return;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      version = map['version'] as String? ?? '1.0.0';
      if (map['home'] is Map<String, dynamic>) {
        home = HomeModConfig.fromJson(map['home'] as Map<String, dynamic>);
      }
      if (map['modeSelect'] is Map<String, dynamic>) {
        modeSelect = ModeSelectModConfig.fromJson(map['modeSelect'] as Map<String, dynamic>);
      }
      if (map['elementSelect'] is Map<String, dynamic>) {
        elementSelect = ElementSelectModConfig.fromJson(map['elementSelect'] as Map<String, dynamic>);
      }
      if (map['stickman'] is Map<String, dynamic>) {
        stickman = StickmanModConfig.fromJson(map['stickman'] as Map<String, dynamic>);
      }
      if (map['effects'] is Map<String, dynamic>) {
        effects = EffectsModConfig.fromJson(map['effects'] as Map<String, dynamic>);
      }
      if (map['audio'] is Map<String, dynamic>) {
        audio = AudioModConfig.fromJson(map['audio'] as Map<String, dynamic>);
      }
      if (map['hud'] is Map<String, dynamic>) {
        hud = HudModConfig.fromJson(map['hud'] as Map<String, dynamic>);
      }
      defaultMapId = map['defaultMapId'] as String? ?? 'mountain';
      final rawMaps = map['maps'] as List?;
      if (rawMaps != null && rawMaps.isNotEmpty) {
        maps = rawMaps.map((m) => MapModConfig.fromJson(m as Map<String, dynamic>)).toList();
      }
      notifyListeners();
    } catch (_) {}
  }

  ElementModOverride getElementOverride(ElementType el) {
    return elementSelect.elements[el.name] ??
        ElementModOverride(
          nameId: el.displayName('id'),
          nameEn: el.displayName('en'),
          primaryColor: el.primaryColor,
          secondaryColor: el.secondaryColor,
        );
  }

  Color primaryColorOf(ElementType el) => getElementOverride(el).primaryColor;
  Color secondaryColorOf(ElementType el) => getElementOverride(el).secondaryColor;
  String elementName(ElementType el, String lang) =>
      lang == 'id' ? getElementOverride(el).nameId : getElementOverride(el).nameEn;

  MapModConfig mapById(String id) {
    for (final m in maps) {
      if (m.id == id) return m;
    }
    return maps.first;
  }
}

class ModImageView extends StatelessWidget {
  final String path;
  final BoxFit fit;
  final Widget? fallback;

  const ModImageView({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) return fallback ?? const SizedBox.shrink();
    if (!kIsWeb) {
      final f = File(path);
      if (f.existsSync()) {
        return Image.file(
          f,
          fit: fit,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
        );
      }
    }
    return Image.asset(
      path,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => fallback ?? const SizedBox.shrink(),
    );
  }
}

/// Renders an animated GIF / image when [imagePath] is set, otherwise renders [textWidget].
class ModTextOrImage extends StatelessWidget {
  final String imagePath;
  final double imageHeight;
  final Widget textWidget;

  const ModTextOrImage({
    super.key,
    required this.imagePath,
    required this.imageHeight,
    required this.textWidget,
  });

  @override
  Widget build(BuildContext context) {
    if (imagePath.isEmpty) return textWidget;
    return SizedBox(
      height: imageHeight,
      child: ModImageView(
        path: imagePath,
        fit: BoxFit.contain,
        fallback: textWidget,
      ),
    );
  }
}
