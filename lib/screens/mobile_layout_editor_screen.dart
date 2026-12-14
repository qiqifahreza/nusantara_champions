import 'package:material_ui/material_ui.dart';
import '../l10n/app_strings.dart';
import '../painters/background_painter.dart';
import '../services/audio_service.dart';
import '../services/mod_config_service.dart';
import '../services/settings_service.dart';

class MobileLayoutEditorScreen extends StatefulWidget {
  final SettingsService settings;
  const MobileLayoutEditorScreen({super.key, required this.settings});

  @override
  State<MobileLayoutEditorScreen> createState() => _MobileLayoutEditorScreenState();
}

class _MobileLayoutEditorScreenState extends State<MobileLayoutEditorScreen> {
  late MobileControlLayout _draft;
  ControlSlot _selectedSlot = ControlSlot.analog;

  @override
  void initState() {
    super.initState();
    _draft = widget.settings.mobileLayout.copy();
  }

  double _baseSizeOf(ControlSlot slot) {
    switch (slot) {
      case ControlSlot.analog:
        return 128.0;
      case ControlSlot.basic:
        return 82.0;
      case ControlSlot.skill1:
      case ControlSlot.skill2:
      case ControlSlot.skill3:
        return 56.0;
    }
  }

  String _nameOf(ControlSlot slot) {
    switch (slot) {
      case ControlSlot.analog:
        return 'ANALOG';
      case ControlSlot.basic:
        return 'ATK';
      case ControlSlot.skill1:
        return 'DASH';
      case ControlSlot.skill2:
        return 'SKILL 2';
      case ControlSlot.skill3:
        return 'RAGE';
    }
  }

  Color _colorOf(ControlSlot slot) {
    switch (slot) {
      case ControlSlot.analog:
        return Colors.white;
      case ControlSlot.basic:
        return Colors.orangeAccent;
      case ControlSlot.skill1:
        return Colors.cyanAccent;
      case ControlSlot.skill2:
        return Colors.lightGreenAccent;
      case ControlSlot.skill3:
        return Colors.redAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final mapCfg = ModConfigService.instance.mapById(widget.settings.selectedMapId);
    final selectedPlacement = _draft.slots[_selectedSlot]!;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: BattleStagePainter(mapConfig: mapCfg, animTime: 1.0),
                ),
              ),
              Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.45)),
              ),

              // Top Editor Controls Bar
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${s.mobileLayoutTitle} — ${_nameOf(_selectedSlot)}',
                                style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                s.layoutEditorHint,
                                style: const TextStyle(color: Colors.white60, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${s.buttonScale}: ${selectedPlacement.scale.toStringAsFixed(2)}x',
                                style: const TextStyle(color: Colors.white, fontSize: 10.5),
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
                                child: Slider(
                                  value: selectedPlacement.scale,
                                  min: 0.70,
                                  max: 1.45,
                                  activeColor: Colors.amber,
                                  onChanged: (v) => setState(() => selectedPlacement.scale = v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 130,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${s.buttonOpacity}: ${(_draft.opacity * 100).round()}%',
                                style: const TextStyle(color: Colors.white, fontSize: 10.5),
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6)),
                                child: Slider(
                                  value: _draft.opacity,
                                  min: 0.35,
                                  max: 1.0,
                                  activeColor: Colors.cyanAccent,
                                  onChanged: (v) => setState(() => _draft.opacity = v),
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            setState(() => _draft = MobileControlLayout.leftHanded());
                          },
                          child: Text(s.leftHandedPreset, style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 11.5)),
                        ),
                        TextButton(
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.click);
                            setState(() => _draft = MobileControlLayout.defaults());
                          },
                          child: Text(s.resetDefault, style: const TextStyle(color: Colors.redAccent, fontSize: 11.5)),
                        ),
                        const SizedBox(width: 6),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            AudioService.instance.playSfx(SfxType.select);
                            widget.settings.setMobileLayout(_draft);
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.check, size: 16),
                          label: Text(s.saveLayout, style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Draggable Control Slots
              ...ControlSlot.values.map((slot) {
                final p = _draft.slots[slot]!;
                final size = _baseSizeOf(slot) * p.scale;
                final left = (p.nx * w - size / 2).clamp(8.0, w - size - 8.0);
                final top = (p.ny * h - size / 2).clamp(85.0, h - size - 8.0);
                final isSelected = _selectedSlot == slot;
                final color = _colorOf(slot);

                return Positioned(
                  left: left,
                  top: top,
                  child: GestureDetector(
                    onTapDown: (_) => setState(() => _selectedSlot = slot),
                    onPanStart: (_) => setState(() => _selectedSlot = slot),
                    onPanUpdate: (details) {
                      setState(() {
                        final newLeft = (left + details.delta.dx).clamp(8.0, w - size - 8.0);
                        final newTop = (top + details.delta.dy).clamp(85.0, h - size - 8.0);
                        p.nx = ((newLeft + size / 2) / w).clamp(0.05, 0.95);
                        p.ny = ((newTop + size / 2) / h).clamp(0.18, 0.93);
                      });
                    },
                    child: Opacity(
                      opacity: _draft.opacity,
                      child: Container(
                        width: size,
                        height: size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.72),
                          border: Border.all(
                            color: isSelected ? Colors.amber : color,
                            width: isSelected ? 3.5 : 2.0,
                          ),
                          boxShadow: [
                            if (isSelected)
                              BoxShadow(color: Colors.amber.withValues(alpha: 0.55), blurRadius: 12),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _nameOf(slot),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w900,
                            fontSize: slot == ControlSlot.analog ? 13 : 10.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
