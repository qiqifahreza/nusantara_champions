import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/element_type.dart';
import '../models/game_models.dart';
import '../painters/background_painter.dart';
import '../painters/stickman_painter.dart';
import '../services/audio_service.dart';
import '../services/desktop_nav_helper.dart';
import '../services/lan_multiplayer_service.dart';
import '../services/mod_config_service.dart';
import '../services/settings_service.dart';
import 'battle_screen.dart';

class ElementSelectScreen extends StatefulWidget {
  final SettingsService settings;
  final GameMode mode;
  final BotDifficulty botDifficulty;
  final LanMultiplayerService? lanService;

  const ElementSelectScreen({
    super.key,
    required this.settings,
    required this.mode,
    this.botDifficulty = BotDifficulty.medium,
    this.lanService,
  });

  @override
  State<ElementSelectScreen> createState() => _ElementSelectScreenState();
}

class _ElementSelectScreenState extends State<ElementSelectScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  final FocusNode _focusNode = FocusNode();

  static const List<ElementType> _gridElements = [
    ElementType.api,
    ElementType.air,
    ElementType.es,
    ElementType.tanah,
    ElementType.tumbuhan,
    ElementType.petir,
    ElementType.kegelapan,
    ElementType.cahaya,
    ElementType.angin,
  ];

  int _cursorIdx = 0;
  ElementType _p1Element = ElementType.api;
  ElementType _p2Element = ElementType.petir;

  bool _p1Confirmed = false;
  bool _p2Confirmed = false;
  bool _p1Ready = false;
  bool _p2Ready = false;
  bool _battleLaunched = false;

  bool get _isMultiplayer => widget.mode == GameMode.multiplayer;
  bool get _isHost => !_isMultiplayer || (widget.lanService?.isHost ?? true);
  int get _localPlayerIdx => _isHost ? 0 : 1;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    if (!_isMultiplayer) {
      _p2Element = ElementType.values[Random().nextInt(ElementType.values.length)];
    } else {
      _cursorIdx = _localPlayerIdx == 0 ? 0 : 5;
      final lan = widget.lanService!;
      lan.onElementUpdate = (pIdx, el, confirmed) {
        if (!mounted) return;
        setState(() {
          if (pIdx == 0) {
            _p1Element = el;
            _p1Confirmed = confirmed;
          } else {
            _p2Element = el;
            _p2Confirmed = confirmed;
          }
        });
      };
      lan.onPeerReady = (pIdx) {
        if (!mounted) return;
        setState(() {
          if (pIdx == 0) _p1Ready = true;
          if (pIdx == 1) _p2Ready = true;
        });
        _checkLaunchMultiplayerBattle();
      };
      lan.onPeerDisconnected = () {
        if (!mounted) return;
        _showDisconnectAndExit();
      };
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _focusNode.dispose();
    if (_isMultiplayer && !_battleLaunched) {
      widget.lanService?.close();
    }
    super.dispose();
  }

  void _showDisconnectAndExit() {
    final s = AppStrings(widget.settings.language);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1F1D1B),
        content: Text(s.disconnected, style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: Text(s.backToMenu),
          ),
        ],
      ),
    );
  }

  void _moveGridCursor(int dRow, int dCol) {
    int row = _cursorIdx ~/ 3;
    int col = _cursorIdx % 3;
    row = (row + dRow) % 3;
    col = (col + dCol) % 3;
    final nextIdx = row * 3 + col;
    _cursorIdx = nextIdx;
    _tapGridElement(_gridElements[nextIdx]);
  }

  void _tapGridElement(ElementType el) {
    AudioService.instance.playSfx(SfxType.click);
    _cursorIdx = _gridElements.indexOf(el);
    if (!_isMultiplayer) {
      setState(() {
        if (!_p1Confirmed) {
          _p1Element = el;
        } else {
          _p2Element = el;
        }
      });
      return;
    }

    if (_localPlayerIdx == 0 && !_p1Confirmed) {
      setState(() => _p1Element = el);
    } else if (_localPlayerIdx == 1 && !_p2Confirmed) {
      setState(() => _p2Element = el);
    }
  }

  void _onPrimaryButtonPressed() {
    AudioService.instance.playSfx(SfxType.select);

    if (!_isMultiplayer) {
      if (!_p1Confirmed) {
        setState(() {
          _p1Confirmed = true;
          _p2Confirmed = true;
        });
      } else {
        _launchBattle();
      }
      return;
    }

    final lan = widget.lanService!;
    final bothConfirmed = _p1Confirmed && _p2Confirmed;

    if (!bothConfirmed) {
      if (_localPlayerIdx == 0 && !_p1Confirmed) {
        setState(() => _p1Confirmed = true);
        lan.sendElementUpdate(0, _p1Element, true);
      } else if (_localPlayerIdx == 1 && !_p2Confirmed) {
        setState(() => _p2Confirmed = true);
        lan.sendElementUpdate(1, _p2Element, true);
      }
    } else {
      if (_localPlayerIdx == 0 && !_p1Ready) {
        setState(() => _p1Ready = true);
        lan.sendReady(0);
      } else if (_localPlayerIdx == 1 && !_p2Ready) {
        setState(() => _p2Ready = true);
        lan.sendReady(1);
      }
      _checkLaunchMultiplayerBattle();
    }
  }

  void _checkLaunchMultiplayerBattle() {
    if (_p1Ready && _p2Ready && !_battleLaunched) {
      _launchBattle();
    }
  }

  void _launchBattle() {
    if (_battleLaunched) return;
    _battleLaunched = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          settings: widget.settings,
          mode: widget.mode,
          botDifficulty: widget.botDifficulty,
          p1Element: _p1Element,
          p2Element: _p2Element,
          lanService: widget.lanService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final mod = ModConfigService.instance;
    final es = mod.elementSelect;
    final bothConfirmed = _p1Confirmed && _p2Confirmed;

    final showP1Side = (!_isMultiplayer) || (_localPlayerIdx == 0) || (_p1Confirmed && _p2Confirmed);
    final showP2Side = (!_isMultiplayer && _p2Confirmed) || (_localPlayerIdx == 1) || (_p1Confirmed && _p2Confirmed);

    final bool localConfirmed = _localPlayerIdx == 0 ? _p1Confirmed : _p2Confirmed;
    final bool localReady = _localPlayerIdx == 0 ? _p1Ready : _p2Ready;
    final ElementType activeSelectedElement = (_localPlayerIdx == 0) ? _p1Element : _p2Element;

    String btnText;
    String btnImg = '';
    String hintText;
    bool btnEnabled = true;

    if (!_isMultiplayer) {
      btnText = _p1Confirmed
          ? (widget.settings.language == 'id' ? es.readyBtnText : s.readyBtn)
          : (widget.settings.language == 'id' ? es.selectBtnText : s.selectBtn);
      btnImg = _p1Confirmed ? es.readyBtnImage : es.selectBtnImage;
      hintText = _p1Confirmed ? s.clickReadyHint : s.clickSelectHint;
    } else if (!bothConfirmed) {
      btnText = localConfirmed
          ? s.waitingReady
          : (widget.settings.language == 'id' ? es.selectBtnText : s.selectBtn);
      btnImg = localConfirmed ? '' : es.selectBtnImage;
      hintText = localConfirmed
          ? (_localPlayerIdx == 0 ? s.waitingP2 : s.waitingP1)
          : s.clickSelectHint;
      btnEnabled = !localConfirmed;
    } else {
      btnText = localReady
          ? s.waitingReady
          : (widget.settings.language == 'id' ? es.readyBtnText : s.readyBtn);
      btnImg = localReady ? '' : es.readyBtnImage;
      hintText = localReady ? s.waitingReady : s.clickReadyHint;
      btnEnabled = !localReady;
    }

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (DesktopNav.isBack(event)) {
          AudioService.instance.playSfx(SfxType.click);
          Navigator.pop(context);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isUp(event)) {
          _moveGridCursor(-1, 0);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isDown(event)) {
          _moveGridCursor(1, 0);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isLeft(event)) {
          _moveGridCursor(0, -1);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isRight(event)) {
          _moveGridCursor(0, 1);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isConfirm(event) && btnEnabled) {
          _onPrimaryButtonPressed();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: es.backgroundType == 'image' && es.backgroundImage.isNotEmpty
                  ? ModImageView(path: es.backgroundImage, fit: BoxFit.cover)
                  : es.backgroundType == 'gradient'
                      ? Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [es.backgroundColor1, es.backgroundColor2],
                            ),
                          ),
                        )
                      : AnimatedBuilder(
                          animation: _animController,
                          builder: (_, _) => CustomPaint(
                            painter: TempleHallPainter(
                              animTime: _animController.value * 6,
                              color1: es.backgroundColor1,
                              color2: es.backgroundColor2,
                            ),
                          ),
                        ),
            ),

            if (!showP1Side)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: MediaQuery.of(context).size.width * 0.34,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black.withValues(alpha: 0.92), Colors.transparent],
                    ),
                  ),
                ),
              ),
            if (!showP2Side)
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: MediaQuery.of(context).size.width * 0.34,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [Colors.black.withValues(alpha: 0.92), Colors.transparent],
                    ),
                  ),
                ),
              ),

            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Row(
                      children: [
                        IconButton(
                          focusNode: FocusNode(skipTraversal: true),
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white60, width: 1.5),
                          ),
                          child: ModTextOrImage(
                            imagePath: es.headerImage,
                            imageHeight: 28,
                            textWidget: Text(
                              widget.settings.language == 'id' ? es.headerText : s.chooseElement,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!_isMultiplayer && _p1Confirmed)
                          TextButton.icon(
                            onPressed: () {
                              AudioService.instance.playSfx(SfxType.click);
                              setState(() {
                                _p2Element = ElementType.values[Random().nextInt(9)];
                              });
                            },
                            icon: const Icon(Icons.casino, color: Colors.amber, size: 18),
                            label: Text(
                              '${s.botElementLabel}: ${s.randomBot}',
                              style: const TextStyle(color: Colors.amber, fontSize: 12),
                            ),
                          )
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: showP1Side
                              ? _FighterPreviewColumn(
                                  label: 'PLAYER1',
                                  element: _p1Element,
                                  facing: 1,
                                  animController: _animController,
                                )
                              : Center(
                                  child: Text(
                                    s.waitingP1,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),

                        Expanded(
                          flex: 4,
                          child: LayoutBuilder(
                            builder: (context, gridBox) {
                              final tileSize = min(
                                (gridBox.maxWidth - 40) / 3.2,
                                (gridBox.maxHeight - 54) / 3.2,
                              ).clamp(42.0, 92.0);
                              final spacing = (tileSize * 0.16).clamp(6.0, 14.0);

                              return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (int row = 0; row < 3; row++) ...[
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        for (int col = 0; col < 3; col++) ...[
                                          Builder(
                                            builder: (_) {
                                              final idx = row * 3 + col;
                                              final el = _gridElements[idx];
                                              final ov = mod.getElementOverride(el);
                                              final isP1 = showP1Side && _p1Element == el;
                                              final isP2 = showP2Side && _p2Element == el;

                                              return GestureDetector(
                                                onTap: () => _tapGridElement(el),
                                                child: Stack(
                                                  clipBehavior: Clip.none,
                                                  children: [
                                                    Container(
                                                      width: tileSize,
                                                      height: tileSize,
                                                      decoration: BoxDecoration(
                                                        color: Colors.black.withValues(alpha: 0.78),
                                                        borderRadius: BorderRadius.circular(10),
                                                        border: Border.all(
                                                          color: isP1
                                                              ? es.p1HighlightColor
                                                              : (isP2 ? es.p2HighlightColor : es.gridBorderColor),
                                                          width: (isP1 || isP2) ? 2.6 : 1.4,
                                                        ),
                                                      ),
                                                      child: Center(
                                                        child: ov.customLogo.isNotEmpty
                                                            ? Padding(
                                                                padding: const EdgeInsets.all(6),
                                                                child: ModImageView(
                                                                  path: ov.customLogo,
                                                                  fit: BoxFit.contain,
                                                                  fallback: Icon(el.icon, color: ov.primaryColor, size: tileSize * 0.54),
                                                                ),
                                                              )
                                                            : Icon(
                                                                el.icon,
                                                                color: ov.primaryColor,
                                                                size: tileSize * 0.54,
                                                              ),
                                                      ),
                                                    ),
                                                    if (isP1)
                                                      Positioned(
                                                        top: -5,
                                                        right: -5,
                                                        child: _PlayerBadge(numText: '1', color: es.p1HighlightColor),
                                                      ),
                                                    if (isP2)
                                                      Positioned(
                                                        bottom: -5,
                                                        right: -5,
                                                        child: _PlayerBadge(numText: '2', color: es.p2HighlightColor),
                                                      ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                          if (col < 2) SizedBox(width: spacing),
                                        ],
                                      ],
                                    ),
                                    if (row < 2) SizedBox(height: spacing),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(
                                    '${mod.elementName(activeSelectedElement, widget.settings.language)} • Skill 2: ${activeSelectedElement.skill2Name(widget.settings.language)}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: mod.primaryColorOf(activeSelectedElement),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),

                        Expanded(
                          flex: 3,
                          child: showP2Side
                              ? _FighterPreviewColumn(
                                  label: _isMultiplayer ? 'PLAYER2' : 'BOT P2',
                                  element: _p2Element,
                                  facing: -1,
                                  animController: _animController,
                                )
                              : Center(
                                  child: Text(
                                    s.waitingP2,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      children: [
                        Text(
                          isDesktopPlatform
                              ? '$hintText  •  (WASD / ↑↓←→ : Pilih Elemen, ENTER : $btnText)'
                              : hintText,
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: bothConfirmed ? Colors.amber.shade700 : const Color(0xFFE5E5E5),
                            foregroundColor: bothConfirmed ? Colors.white : Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 46, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: btnEnabled ? _onPrimaryButtonPressed : null,
                          child: ModTextOrImage(
                            imagePath: btnImg,
                            imageHeight: 26,
                            textWidget: Text(
                              btnText,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerBadge extends StatelessWidget {
  final String numText;
  final Color color;
  const _PlayerBadge({required this.numText, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 19,
      height: 19,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      alignment: Alignment.center,
      child: Text(
        numText,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _FighterPreviewColumn extends StatelessWidget {
  final String label;
  final ElementType element;
  final int facing;
  final AnimationController animController;

  const _FighterPreviewColumn({
    required this.label,
    required this.element,
    required this.facing,
    required this.animController,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animController,
      builder: (_, _) => CustomPaint(
        size: const Size(double.infinity, double.infinity),
        painter: ElementPreviewStickmanPainter(
          label: label,
          element: element,
          facing: facing,
          animTime: animController.value * 6,
        ),
      ),
    );
  }
}
