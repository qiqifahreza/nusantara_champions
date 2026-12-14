import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../painters/background_painter.dart';
import '../services/audio_service.dart';
import '../services/desktop_nav_helper.dart';
import '../services/mod_config_service.dart';
import '../services/settings_service.dart';
import 'about_screen.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final SettingsService settings;
  const HomeScreen({super.key, required this.settings});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final FocusNode _focusNode = FocusNode();
  int _selectedIdx = 0; // Hanya 1 tombol yang aktif/menyala pada satu waktu

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
    AudioService.instance.initAndStartBgm();
  }

  @override
  void dispose() {
    _animController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _activate(int idx) async {
    AudioService.instance.playSfx(SfxType.click);
    if (idx == 0) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ModeSelectScreen(settings: widget.settings)),
      );
    } else if (idx == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => SettingsScreen(settings: widget.settings)),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AboutScreen(settings: widget.settings)),
      );
    }
    if (mounted) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final mod = ModConfigService.instance;
    final h = mod.home;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (DesktopNav.isUp(event)) {
          AudioService.instance.playSfx(SfxType.click);
          setState(() => _selectedIdx = (_selectedIdx - 1) % 3);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isDown(event)) {
          AudioService.instance.playSfx(SfxType.click);
          setState(() => _selectedIdx = (_selectedIdx + 1) % 3);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isConfirm(event)) {
          _activate(_selectedIdx);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final uiScale = (constraints.maxHeight / 420.0).clamp(1.0, 1.75);

            return Stack(
              children: [
                Positioned.fill(
                  child: h.backgroundType == 'image' && h.backgroundImage.isNotEmpty
                      ? ModImageView(path: h.backgroundImage, fit: BoxFit.cover)
                      : h.backgroundType == 'gradient'
                          ? Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [h.backgroundColor1, h.backgroundColor2],
                                ),
                              ),
                            )
                          : AnimatedBuilder(
                              animation: _animController,
                              builder: (_, _) => CustomPaint(
                                painter: TempleHallPainter(
                                  animTime: _animController.value * 10,
                                  color1: h.backgroundColor1,
                                  color2: h.backgroundColor2,
                                ),
                              ),
                            ),
                ),
                Positioned(
                  top: 8,
                  right: 12,
                  child: SafeArea(
                    child: IconButton(
                      focusNode: FocusNode(skipTraversal: true),
                      tooltip: 'Reload Mod',
                      onPressed: () async {
                        AudioService.instance.playSfx(SfxType.click);
                        await ModConfigService.instance.load();
                        await AudioService.instance.reloadModAudio();
                        if (mounted) {
                          setState(() {});
                          _focusNode.requestFocus();
                        }
                      },
                      icon: const Icon(Icons.refresh, color: Colors.white54, size: 22),
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (h.logoImage.isNotEmpty)
                          SizedBox(
                            height: h.logoImageHeight * uiScale,
                            child: ModImageView(path: h.logoImage, fit: BoxFit.contain),
                          )
                        else
                          Column(
                            children: [
                              Stack(
                                children: [
                                  Text(
                                    h.logoTitle,
                                    style: TextStyle(
                                      fontSize: h.logoTitleSize * uiScale,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 3 * uiScale,
                                      foreground: Paint()
                                        ..style = PaintingStyle.stroke
                                        ..strokeWidth = 6 * uiScale
                                        ..color = h.logoStrokeColor,
                                    ),
                                  ),
                                  Text(
                                    h.logoTitle,
                                    style: TextStyle(
                                      fontSize: h.logoTitleSize * uiScale,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 3 * uiScale,
                                      color: h.logoTitleColor,
                                    ),
                                  ),
                                ],
                              ),
                              Transform.translate(
                                offset: Offset(0, -6 * uiScale),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 26 * uiScale,
                                    vertical: 3 * uiScale,
                                  ),
                                  decoration: BoxDecoration(
                                    color: h.logoBannerColor,
                                    borderRadius: BorderRadius.circular(4),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.6),
                                        blurRadius: 8,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    h.logoSubtitle,
                                    style: TextStyle(
                                      fontSize: 18 * uiScale,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 4 * uiScale,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        SizedBox(height: 16 * uiScale),
                        _MenuButton(
                          label: h.playText.isNotEmpty ? h.playText : s.playGame,
                          imagePath: h.playImage,
                          isFocused: _selectedIdx == 0,
                          uiScale: uiScale,
                          config: h,
                          onTap: () {
                            setState(() => _selectedIdx = 0);
                            _activate(0);
                          },
                        ),
                        SizedBox(height: 10 * uiScale),
                        _MenuButton(
                          label: widget.settings.language == 'id' ? h.settingsText : s.settings,
                          imagePath: h.settingsImage,
                          isFocused: _selectedIdx == 1,
                          uiScale: uiScale,
                          config: h,
                          onTap: () {
                            setState(() => _selectedIdx = 1);
                            _activate(1);
                          },
                        ),
                        SizedBox(height: 10 * uiScale),
                        _MenuButton(
                          label: widget.settings.language == 'id' ? h.aboutText : s.about,
                          imagePath: h.aboutImage,
                          isFocused: _selectedIdx == 2,
                          uiScale: uiScale,
                          config: h,
                          onTap: () {
                            setState(() => _selectedIdx = 2);
                            _activate(2);
                          },
                        ),
                        if (isDesktopPlatform) ...[
                          SizedBox(height: 12 * uiScale),
                          Text(
                            'WASD / ↑↓ : Navigasi   •   ENTER / SPACE : Pilih',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11 * uiScale.clamp(1.0, 1.2),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final String label;
  final String imagePath;
  final bool isFocused;
  final double uiScale;
  final HomeModConfig config;
  final VoidCallback onTap;

  const _MenuButton({
    required this.label,
    required this.imagePath,
    required this.isFocused,
    required this.uiScale,
    required this.config,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      canRequestFocus: false,
      onTap: onTap,
      borderRadius: BorderRadius.circular(config.buttonBorderRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: (isFocused ? 232 : 216) * uiScale,
        padding: EdgeInsets.symmetric(vertical: 9 * uiScale, horizontal: 10),
        decoration: BoxDecoration(
          color: isFocused
              ? config.buttonPrimaryBgColor.withValues(alpha: 0.92)
              : config.buttonBgColor.withValues(alpha: 0.52),
          borderRadius: BorderRadius.circular(config.buttonBorderRadius),
          border: Border.all(
            color: isFocused ? config.buttonPrimaryBorderColor : config.buttonBorderColor,
            width: isFocused ? config.buttonBorderWidth + 1.2 : config.buttonBorderWidth,
          ),
          boxShadow: isFocused
              ? [BoxShadow(color: config.buttonPrimaryBorderColor.withValues(alpha: 0.45), blurRadius: 14)]
              : null,
        ),
        alignment: Alignment.center,
        child: ModTextOrImage(
          imagePath: imagePath,
          imageHeight: 28 * uiScale,
          textWidget: Text(
            label,
            style: TextStyle(
              fontSize: (isFocused ? 20 : 17) * uiScale,
              fontWeight: FontWeight.w800,
              color: config.buttonTextColor,
              letterSpacing: 1.1,
              shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
            ),
          ),
        ),
      ),
    );
  }
}
