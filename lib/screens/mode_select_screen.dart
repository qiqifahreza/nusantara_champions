import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../models/game_models.dart';
import '../painters/background_painter.dart';
import '../services/audio_service.dart';
import '../services/desktop_nav_helper.dart';
import '../services/lan_multiplayer_service.dart';
import '../services/mod_config_service.dart';
import '../services/settings_service.dart';
import 'element_select_screen.dart';

class ModeSelectScreen extends StatefulWidget {
  final SettingsService settings;
  const ModeSelectScreen({super.key, required this.settings});

  @override
  State<ModeSelectScreen> createState() => _ModeSelectScreenState();
}

class _ModeSelectScreenState extends State<ModeSelectScreen> {
  final FocusNode _focusNode = FocusNode();
  BotDifficulty _difficulty = BotDifficulty.medium;
  int _selectedCard = 0;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _openSinglePlayer() async {
    AudioService.instance.playSfx(SfxType.select);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ElementSelectScreen(
          settings: widget.settings,
          mode: GameMode.singlePlayer,
          botDifficulty: _difficulty,
        ),
      ),
    );
    if (mounted) _focusNode.requestFocus();
  }

  Future<void> _openMultiplayerDialog() async {
    AudioService.instance.playSfx(SfxType.click);
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MultiplayerRoomDialog(settings: widget.settings),
    );
    if (mounted) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final mod = ModConfigService.instance;
    final mc = mod.modeSelect;
    final maps = mod.maps;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (DesktopNav.isBack(event)) {
          AudioService.instance.playSfx(SfxType.click);
          Navigator.pop(context);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isLeft(event) || DesktopNav.isRight(event)) {
          AudioService.instance.playSfx(SfxType.click);
          setState(() => _selectedCard = _selectedCard == 0 ? 1 : 0);
          return KeyEventResult.handled;
        }
        if (_selectedCard == 0 && (DesktopNav.isUp(event) || DesktopNav.isDown(event))) {
          AudioService.instance.playSfx(SfxType.click);
          final vals = BotDifficulty.values;
          final next = (vals.indexOf(_difficulty) + (DesktopNav.isDown(event) ? 1 : -1)) % vals.length;
          setState(() => _difficulty = vals[next]);
          return KeyEventResult.handled;
        }
        if (DesktopNav.isConfirm(event)) {
          if (_selectedCard == 0) {
            _openSinglePlayer();
          } else {
            _openMultiplayerDialog();
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: TempleHallPainter(animTime: 2.0)),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          focusNode: FocusNode(skipTraversal: true),
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ModTextOrImage(
                              imagePath: mc.pageTitleImage,
                              imageHeight: 30,
                              textWidget: Text(
                                widget.settings.language == 'id' ? mc.pageTitle : s.selectMode,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${s.stageLabel}: ',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                              DropdownButton<String>(
                                value: widget.settings.selectedMapId,
                                dropdownColor: const Color(0xFF231F1B),
                                underline: const SizedBox(),
                                isDense: true,
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                                items: maps
                                    .map((m) => DropdownMenuItem(
                                          value: m.id,
                                          child: Text(m.displayName(widget.settings.language)),
                                        ))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    AudioService.instance.playSfx(SfxType.click);
                                    setState(() => widget.settings.setSelectedMapId(v));
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedCard = 0),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: mc.singleBgColor.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(mc.singleBorderRadius),
                                  border: Border.all(
                                    color: _selectedCard == 0 ? Colors.amberAccent : mc.singleBorderColor,
                                    width: _selectedCard == 0 ? mc.singleBorderWidth + 1.5 : mc.singleBorderWidth,
                                  ),
                                  boxShadow: _selectedCard == 0
                                      ? [BoxShadow(color: mc.singleBorderColor.withValues(alpha: 0.3), blurRadius: 14)]
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.person, color: mc.singleBorderColor, size: 24),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: ModTextOrImage(
                                              imagePath: mc.singleTitleImage,
                                              imageHeight: 26,
                                              textWidget: Text(
                                                mc.singleTitle,
                                                style: TextStyle(
                                                  color: mc.singleBorderColor,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ModTextOrImage(
                                      imagePath: mc.singleDescImage,
                                      imageHeight: 56,
                                      textWidget: Text(
                                        widget.settings.language == 'id' ? mc.singleDesc : s.singlePlayerDesc,
                                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      s.botDifficulty,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        _DiffChip(
                                          label: s.easy,
                                          selected: _difficulty == BotDifficulty.easy,
                                          color: Colors.greenAccent,
                                          onTap: () => setState(() {
                                            _selectedCard = 0;
                                            _difficulty = BotDifficulty.easy;
                                          }),
                                        ),
                                        const SizedBox(width: 6),
                                        _DiffChip(
                                          label: s.medium,
                                          selected: _difficulty == BotDifficulty.medium,
                                          color: Colors.amberAccent,
                                          onTap: () => setState(() {
                                            _selectedCard = 0;
                                            _difficulty = BotDifficulty.medium;
                                          }),
                                        ),
                                        const SizedBox(width: 6),
                                        _DiffChip(
                                          label: s.hard,
                                          selected: _difficulty == BotDifficulty.hard,
                                          color: Colors.redAccent,
                                          onTap: () => setState(() {
                                            _selectedCard = 0;
                                            _difficulty = BotDifficulty.hard;
                                          }),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFD97706),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                        ),
                                        onPressed: _openSinglePlayer,
                                        child: ModTextOrImage(
                                          imagePath: mc.singleBtnImage,
                                          imageHeight: 24,
                                          textWidget: Text(
                                            widget.settings.language == 'id' ? mc.singleBtnText : s.startSingle,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedCard = 1),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 120),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: mc.multiBgColor.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(mc.multiBorderRadius),
                                  border: Border.all(
                                    color: _selectedCard == 1 ? Colors.lightBlueAccent : mc.multiBorderColor,
                                    width: _selectedCard == 1 ? mc.multiBorderWidth + 1.5 : mc.multiBorderWidth,
                                  ),
                                  boxShadow: _selectedCard == 1
                                      ? [BoxShadow(color: mc.multiBorderColor.withValues(alpha: 0.3), blurRadius: 14)]
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.wifi, color: mc.multiBorderColor, size: 24),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: ModTextOrImage(
                                              imagePath: mc.multiTitleImage,
                                              imageHeight: 26,
                                              textWidget: Text(
                                                mc.multiTitle,
                                                style: TextStyle(
                                                  color: mc.multiBorderColor,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ModTextOrImage(
                                      imagePath: mc.multiDescImage,
                                      imageHeight: 56,
                                      textWidget: Text(
                                        widget.settings.language == 'id' ? mc.multiDesc : s.multiplayerDesc,
                                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.info_outline, color: Colors.lightBlueAccent, size: 16),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              s.sameWifiHint,
                                              style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Spacer(),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF0284C7),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 11),
                                        ),
                                        onPressed: _openMultiplayerDialog,
                                        icon: const Icon(Icons.people),
                                        label: ModTextOrImage(
                                          imagePath: mc.multiBtnImage,
                                          imageHeight: 24,
                                          textWidget: Text(
                                            widget.settings.language == 'id'
                                                ? mc.multiBtnText
                                                : '${s.createRoom} / ${s.joinRoom}',
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isDesktopPlatform)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'A/D / ←→ : Pilih Mode   •   W/S / ↑↓ : Tingkat Kesulitan   •   ENTER : Mulai   •   ESC : Kembali',
                          style: TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiffChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _DiffChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        canRequestFocus: false,
        onTap: () {
          AudioService.instance.playSfx(SfxType.click);
          onTap();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.25) : Colors.white10,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? color : Colors.white24, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? color : Colors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _MultiplayerRoomDialog extends StatefulWidget {
  final SettingsService settings;
  const _MultiplayerRoomDialog({required this.settings});

  @override
  State<_MultiplayerRoomDialog> createState() => _MultiplayerRoomDialogState();
}

class _MultiplayerRoomDialogState extends State<_MultiplayerRoomDialog> {
  final LanMultiplayerService _lan = LanMultiplayerService();
  final TextEditingController _codeController = TextEditingController();

  bool _isHosting = false;
  bool _isJoining = false;
  String? _createdCode;
  String? _error;
  bool _navigatedToGame = false;

  @override
  void dispose() {
    if (!_navigatedToGame) {
      _lan.close();
    }
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _startHost() async {
    AudioService.instance.playSfx(SfxType.click);
    setState(() {
      _isHosting = true;
      _error = null;
    });

    _lan.onPeerConnected = () {
      if (!mounted || _navigatedToGame) return;
      _navigatedToGame = true;
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ElementSelectScreen(
            settings: widget.settings,
            mode: GameMode.multiplayer,
            lanService: _lan,
          ),
        ),
      );
    };

    try {
      final code = await _lan.createRoom();
      if (!mounted) return;
      setState(() => _createdCode = code);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isHosting = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _joinRoom() async {
    final s = AppStrings(widget.settings.language);
    final code = _codeController.text.trim();
    if (code.length != 4 || int.tryParse(code) == null) {
      setState(() => _error = s.enterCode);
      return;
    }

    AudioService.instance.playSfx(SfxType.click);
    setState(() {
      _isJoining = true;
      _error = null;
    });

    _lan.onPeerConnected = () {
      if (!mounted || _navigatedToGame) return;
      _navigatedToGame = true;
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ElementSelectScreen(
            settings: widget.settings,
            mode: GameMode.multiplayer,
            lanService: _lan,
          ),
        ),
      );
    };

    final ok = await _lan.joinRoom(code);
    if (!mounted) return;
    if (!ok && !_navigatedToGame) {
      setState(() {
        _isJoining = false;
        _error = s.roomNotFound;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    return AlertDialog(
      backgroundColor: const Color(0xFF1F1D1B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFF38BDF8), width: 1.5),
      ),
      title: const Text(
        'MULTIPLAYER (WiFi ROOM CODE)',
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: _isHosting
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.roomCode, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 8),
                    Text(
                      _createdCode ?? '....',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 12,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const CircularProgressIndicator(color: Color(0xFF38BDF8)),
                    const SizedBox(height: 12),
                    Text(
                      s.waitingOpponent,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.createRoom,
                            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.sameWifiHint,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber.shade700,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _isJoining ? null : _startHost,
                            icon: const Icon(Icons.add_box),
                            label: Text(s.createRoom),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 140, color: Colors.white24, margin: const EdgeInsets.symmetric(horizontal: 12)),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.joinRoom,
                            style: const TextStyle(color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            onSubmitted: (_) => _joinRoom(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              letterSpacing: 10,
                            ),
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: '0000',
                              hintStyle: const TextStyle(color: Colors.white24),
                              labelText: s.enterCode,
                              labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (_isJoining)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(s.searchingRoom, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                ),
                              ],
                            )
                          else
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0284C7),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _joinRoom,
                              icon: const Icon(Icons.login),
                              label: Text(s.connect),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
      actions: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ),
        TextButton(
          onPressed: () {
            _lan.close();
            Navigator.of(context).pop();
          },
          child: Text(s.cancel, style: const TextStyle(color: Colors.white70)),
        ),
      ],
    );
  }
}
