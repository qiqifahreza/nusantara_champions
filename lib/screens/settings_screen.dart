import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../l10n/app_strings.dart';
import '../painters/background_painter.dart';
import '../services/audio_service.dart';
import '../services/desktop_nav_helper.dart';
import '../services/settings_service.dart';
import 'mobile_layout_editor_screen.dart';

class SettingsScreen extends StatefulWidget {
  final SettingsService settings;
  const SettingsScreen({super.key, required this.settings});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final FocusNode _focusNode = FocusNode();
  int _keyCursor = 0; // Navigasi keyboard pada daftar tombol kustom di desktop

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _captureKey(DesktopAction action) async {
    final s = AppStrings(widget.settings.language);
    final focusNode = FocusNode();
    await showDialog(
      context: context,
      builder: (ctx) => KeyboardListener(
        focusNode: focusNode..requestFocus(),
        autofocus: true,
        onKeyEvent: (event) {
          if (event is KeyDownEvent) {
            AudioService.instance.playSfx(SfxType.select);
            widget.settings.setDesktopKey(action, event.logicalKey.keyId);
            Navigator.of(ctx).pop();
          }
        },
        child: AlertDialog(
          backgroundColor: const Color(0xFF1F1D1B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Colors.amber),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.keyboard, color: Colors.amber, size: 42),
              const SizedBox(height: 10),
              Text(
                s.pressAnyKey,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
    focusNode.dispose();
    if (mounted) {
      setState(() {});
      _focusNode.requestFocus();
    }
  }

  String _actionName(DesktopAction a, AppStrings s) {
    switch (a) {
      case DesktopAction.moveLeft:
        return s.actionMoveLeft;
      case DesktopAction.moveRight:
        return s.actionMoveRight;
      case DesktopAction.basicAttack:
        return s.actionBasic;
      case DesktopAction.skill1:
        return s.actionSkill1;
      case DesktopAction.skill2:
        return s.actionSkill2;
      case DesktopAction.skill3:
        return s.actionSkill3;
      case DesktopAction.pause:
        return s.actionPause;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final isDesktop = isDesktopPlatform;
    final actions = DesktopAction.values;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (DesktopNav.isBack(event)) {
          AudioService.instance.playSfx(SfxType.click);
          Navigator.pop(context);
          return KeyEventResult.handled;
        }
        if (isDesktop) {
          if (DesktopNav.isUp(event)) {
            AudioService.instance.playSfx(SfxType.click);
            setState(() => _keyCursor = (_keyCursor - 1) % actions.length);
            return KeyEventResult.handled;
          }
          if (DesktopNav.isDown(event)) {
            AudioService.instance.playSfx(SfxType.click);
            setState(() => _keyCursor = (_keyCursor + 1) % actions.length);
            return KeyEventResult.handled;
          }
          if (DesktopNav.isLeft(event) || DesktopNav.isRight(event)) {
            AudioService.instance.playSfx(SfxType.click);
            setState(() => widget.settings.setLanguage(widget.settings.language == 'id' ? 'en' : 'id'));
            return KeyEventResult.handled;
          }
          if (DesktopNav.isConfirm(event)) {
            _captureKey(actions[_keyCursor]);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: TempleHallPainter(animTime: 1.0)),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.settingsTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const Spacer(),
                        if (isDesktop)
                          const Text(
                            'W/S : Pilih Aksi   •   A/D : Bahasa   •   ENTER : Ubah Tombol   •   ESC : Kembali',
                            style: TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.language, color: Colors.amber, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.languageLabel,
                                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _LangTile(
                                          title: 'Indonesia',
                                          selected: widget.settings.language == 'id',
                                          onTap: () {
                                            AudioService.instance.playSfx(SfxType.click);
                                            setState(() => widget.settings.setLanguage('id'));
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _LangTile(
                                          title: 'English',
                                          selected: widget.settings.language == 'en',
                                          onTap: () {
                                            AudioService.instance.playSfx(SfxType.click);
                                            setState(() => widget.settings.setLanguage('en'));
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: Colors.white24, height: 22),

                                  if (isDesktop) ...[
                                    Row(
                                      children: [
                                        const Icon(Icons.keyboard, color: Colors.cyanAccent, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            s.keybindingsTitle,
                                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            AudioService.instance.playSfx(SfxType.click);
                                            setState(() => widget.settings.resetDesktopKeys());
                                          },
                                          child: Text(s.resetDefault, style: const TextStyle(color: Colors.amber, fontSize: 11.5)),
                                        ),
                                      ],
                                    ),
                                    Expanded(
                                      child: ListView.builder(
                                        itemCount: actions.length,
                                        itemBuilder: (_, idx) {
                                          final action = actions[idx];
                                          final keyLabel = widget.settings.keyBindings.labelOf(action);
                                          final isRowSelected = _keyCursor == idx;
                                          return Container(
                                            margin: const EdgeInsets.symmetric(vertical: 2),
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isRowSelected ? Colors.amber.withValues(alpha: 0.14) : Colors.transparent,
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    _actionName(action, s),
                                                    style: TextStyle(
                                                      color: isRowSelected ? Colors.amberAccent : Colors.white70,
                                                      fontWeight: isRowSelected ? FontWeight.bold : FontWeight.normal,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: () {
                                                    setState(() => _keyCursor = idx);
                                                    _captureKey(action);
                                                  },
                                                  borderRadius: BorderRadius.circular(6),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white10,
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: isRowSelected
                                                            ? Colors.amberAccent
                                                            : Colors.cyanAccent.withValues(alpha: 0.7),
                                                      ),
                                                    ),
                                                    child: Text(
                                                      keyLabel,
                                                      style: const TextStyle(
                                                        color: Colors.cyanAccent,
                                                        fontWeight: FontWeight.w900,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ] else ...[
                                    Row(
                                      children: [
                                        const Icon(Icons.touch_app, color: Colors.cyanAccent, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          s.mobileLayoutTitle,
                                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      s.layoutEditorHint,
                                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                                    ),
                                    const Spacer(),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF0284C7),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                        onPressed: () {
                                          AudioService.instance.playSfx(SfxType.click);
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => MobileLayoutEditorScreen(settings: widget.settings),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.tune),
                                        label: Text(s.openLayoutEditor, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 5,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.volume_up, color: Colors.amber),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.audioControls,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(child: Text(s.music, style: const TextStyle(color: Colors.white, fontSize: 14))),
                                      Switch(
                                        value: widget.settings.musicEnabled,
                                        activeThumbColor: Colors.amber,
                                        onChanged: (v) {
                                          AudioService.instance.playSfx(SfxType.click);
                                          setState(() => widget.settings.setMusicEnabled(v));
                                        },
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: widget.settings.musicVolume,
                                    activeColor: Colors.amber,
                                    onChanged: widget.settings.musicEnabled
                                        ? (v) => setState(() => widget.settings.setMusicVolume(v))
                                        : null,
                                  ),
                                  Row(
                                    children: [
                                      Expanded(child: Text(s.sfx, style: const TextStyle(color: Colors.white, fontSize: 14))),
                                      Switch(
                                        value: widget.settings.sfxEnabled,
                                        activeThumbColor: Colors.amber,
                                        onChanged: (v) {
                                          setState(() => widget.settings.setSfxEnabled(v));
                                          AudioService.instance.playSfx(SfxType.click);
                                        },
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: widget.settings.sfxVolume,
                                    activeColor: Colors.amber,
                                    onChangeEnd: (_) => AudioService.instance.playSfx(SfxType.select),
                                    onChanged: widget.settings.sfxEnabled
                                        ? (v) => setState(() => widget.settings.setSfxVolume(v))
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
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

class _LangTile extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _LangTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.amber.withValues(alpha: 0.2) : Colors.white10,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? Colors.amber : Colors.white24),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? Colors.amber : Colors.white54,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color: selected ? Colors.amber : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
