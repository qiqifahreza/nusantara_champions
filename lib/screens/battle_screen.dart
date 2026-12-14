import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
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

class _ActiveVisualFx {
  final String path;
  final double x;
  final double y;
  final double size;
  double life;
  _ActiveVisualFx({
    required this.path,
    required this.x,
    required this.y,
    required this.size,
    required this.life,
  });
}

class BattleScreen extends StatefulWidget {
  final SettingsService settings;
  final GameMode mode;
  final BotDifficulty botDifficulty;
  final ElementType p1Element;
  final ElementType p2Element;
  final LanMultiplayerService? lanService;

  const BattleScreen({
    super.key,
    required this.settings,
    required this.mode,
    required this.botDifficulty,
    required this.p1Element,
    required this.p2Element,
    this.lanService,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin {
  static const double arenaWidth = 1000.0;
  static const double arenaHeight = 500.0;
  static const double groundRatio = 0.80;

  late final Ticker _ticker;
  final FocusNode _battleFocusNode = FocusNode();
  Duration _lastElapsed = Duration.zero;
  double _animTime = 0.0;

  late FighterState _p1;
  late FighterState _p2;
  List<Projectile> _projectiles = [];
  final List<ParticleEffect> _particles = [];
  final List<FloatingText> _floatingTexts = [];
  final List<_ActiveVisualFx> _visualFxList = [];
  int _nextProjId = 1;

  double _remainingSeconds = 99.0;
  int _winnerIndex = -1;
  bool _isPaused = false;
  bool _disconnected = false;
  int _overlayBtnIdx = 0;

  double _analogMoveX = 0.0;
  bool _keyLeftHeld = false;
  bool _keyRightHeld = false;
  bool _queuedBasic = false;
  bool _queuedSkill1 = false;
  bool _queuedSkill2 = false;
  bool _queuedSkill3 = false;

  PlayerInput _remoteInput = PlayerInput();
  double _networkSyncTimer = 0.0;

  double _botThinkTimer = 0.0;
  PlayerInput _botInput = PlayerInput();
  final Random _rng = Random();

  bool get _isMultiplayer => widget.mode == GameMode.multiplayer;
  bool get _isHost => !_isMultiplayer || (widget.lanService?.isHost ?? true);
  int get _localIndex => _isHost ? 0 : 1;

  double get _effectiveMoveX {
    if (_analogMoveX.abs() > 0.05) return _analogMoveX;
    if (_keyLeftHeld && !_keyRightHeld) return -1.0;
    if (_keyRightHeld && !_keyLeftHeld) return 1.0;
    return 0.0;
  }

  @override
  void initState() {
    super.initState();
    _resetMatch();

    if (_isMultiplayer) {
      final lan = widget.lanService!;
      lan.onRemoteInput = (input) {
        if (!_isHost) return;
        _remoteInput.moveX = input.moveX;
        if (input.basicAttack) _remoteInput.basicAttack = true;
        if (input.skill1) _remoteInput.skill1 = true;
        if (input.skill2) _remoteInput.skill2 = true;
        if (input.skill3) _remoteInput.skill3 = true;
      };
      lan.onRemoteSnapshot = (snap) {
        if (_isHost || !mounted) return;
        setState(() {
          _p1 = snap.p1;
          _p2 = snap.p2;
          _projectiles = snap.projectiles;
          _remainingSeconds = snap.remainingSeconds;
          _winnerIndex = snap.winnerIndex;
          for (final ev in snap.events) {
            _handleEventVisual(ev);
          }
        });
      };
      lan.onPeerRematch = () {
        if (!mounted) return;
        setState(() => _resetMatch());
      };
      lan.onPeerDisconnected = () {
        if (!mounted) return;
        setState(() => _disconnected = true);
      };
    }

    _ticker = createTicker(_onTick)..start();
  }

  void _resetMatch() {
    _p1 = FighterState(element: widget.p1Element, x: 240.0, facing: 1);
    _p2 = FighterState(element: widget.p2Element, x: 760.0, facing: -1);
    _projectiles = [];
    _particles.clear();
    _floatingTexts.clear();
    _visualFxList.clear();
    _remainingSeconds = 99.0;
    _winnerIndex = -1;
    _isPaused = false;
    _overlayBtnIdx = 0;
    _analogMoveX = 0.0;
    _keyLeftHeld = false;
    _keyRightHeld = false;
    _queuedBasic = false;
    _queuedSkill1 = false;
    _queuedSkill2 = false;
    _queuedSkill3 = false;
    _remoteInput = PlayerInput();
    _botInput = PlayerInput();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _battleFocusNode.dispose();
    if (_isMultiplayer) {
      widget.lanService?.close();
    }
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final kb = widget.settings.keyBindings;
    final keyId = event.logicalKey.keyId;

    // Overlay navigation (Pause or Victory/KO)
    if (_isPaused || _winnerIndex != -1 || _disconnected) {
      if (DesktopNav.isUp(event) || DesktopNav.isLeft(event) || DesktopNav.isDown(event) || DesktopNav.isRight(event)) {
        AudioService.instance.playSfx(SfxType.click);
        setState(() => _overlayBtnIdx = _overlayBtnIdx == 0 ? 1 : 0);
        return KeyEventResult.handled;
      }
      if (DesktopNav.isConfirm(event)) {
        if (_isPaused && _winnerIndex == -1) {
          if (_overlayBtnIdx == 0) {
            setState(() => _isPaused = false);
          } else {
            Navigator.of(context).popUntil((r) => r.isFirst);
          }
        } else {
          if (_overlayBtnIdx == 0 && !_disconnected) {
            if (_isMultiplayer) widget.lanService?.sendRematch();
            setState(() => _resetMatch());
          } else {
            Navigator.of(context).popUntil((r) => r.isFirst);
          }
        }
        return KeyEventResult.handled;
      }
      if (DesktopNav.isBack(event) && _isPaused && _winnerIndex == -1) {
        setState(() => _isPaused = false);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event is KeyDownEvent) {
      if (keyId == kb.keyIdOf(DesktopAction.moveLeft) ||
          event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _keyLeftHeld = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.moveRight) ||
          event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _keyRightHeld = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.basicAttack)) {
        _queuedBasic = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.skill1)) {
        _queuedSkill1 = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.skill2)) {
        _queuedSkill2 = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.skill3)) {
        _queuedSkill3 = true;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.pause)) {
        setState(() {
          _isPaused = !_isPaused;
          _overlayBtnIdx = 0;
        });
        return KeyEventResult.handled;
      }
    } else if (event is KeyUpEvent) {
      if (keyId == kb.keyIdOf(DesktopAction.moveLeft) ||
          event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _keyLeftHeld = false;
        return KeyEventResult.handled;
      }
      if (keyId == kb.keyIdOf(DesktopAction.moveRight) ||
          event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _keyRightHeld = false;
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    if (_isPaused || _disconnected) return;

    setState(() {
      _animTime += dt;
      _updateParticlesAndTexts(dt);

      if (_isHost) {
        if (_winnerIndex == -1) {
          _remainingSeconds = max(0.0, _remainingSeconds - dt);

          final p1In = PlayerInput(
            moveX: _effectiveMoveX,
            basicAttack: _queuedBasic,
            skill1: _queuedSkill1,
            skill2: _queuedSkill2,
            skill3: _queuedSkill3,
          );
          _queuedBasic = false;
          _queuedSkill1 = false;
          _queuedSkill2 = false;
          _queuedSkill3 = false;

          late final PlayerInput p2In;
          if (_isMultiplayer) {
            p2In = PlayerInput(
              moveX: _remoteInput.moveX,
              basicAttack: _remoteInput.basicAttack,
              skill1: _remoteInput.skill1,
              skill2: _remoteInput.skill2,
              skill3: _remoteInput.skill3,
            );
            _remoteInput.basicAttack = false;
            _remoteInput.skill1 = false;
            _remoteInput.skill2 = false;
            _remoteInput.skill3 = false;
          } else {
            p2In = _computeBotInput(dt);
          }

          final events = <Map<String, dynamic>>[];
          _stepFighter(0, _p1, _p2, p1In, dt, events);
          _stepFighter(1, _p2, _p1, p2In, dt, events);
          _stepProjectiles(dt, events);
          _checkWinner(events);

          if (_isMultiplayer) {
            _networkSyncTimer += dt;
            if (_networkSyncTimer >= 0.032 || events.isNotEmpty) {
              _networkSyncTimer = 0.0;
              widget.lanService?.sendSnapshot(BattleSnapshot(
                p1: _p1,
                p2: _p2,
                projectiles: _projectiles,
                remainingSeconds: _remainingSeconds,
                winnerIndex: _winnerIndex,
                events: events,
              ));
            }
          }
        }
      } else {
        _networkSyncTimer += dt;
        if (_networkSyncTimer >= 0.04 ||
            _queuedBasic ||
            _queuedSkill1 ||
            _queuedSkill2 ||
            _queuedSkill3) {
          _networkSyncTimer = 0.0;
          widget.lanService?.sendInput(PlayerInput(
            moveX: _effectiveMoveX,
            basicAttack: _queuedBasic,
            skill1: _queuedSkill1,
            skill2: _queuedSkill2,
            skill3: _queuedSkill3,
          ));
          _queuedBasic = false;
          _queuedSkill1 = false;
          _queuedSkill2 = false;
          _queuedSkill3 = false;
        }
      }
    });
  }

  void _stepFighter(
    int idx,
    FighterState self,
    FighterState foe,
    PlayerInput input,
    double dt,
    List<Map<String, dynamic>> events,
  ) {
    self.skill1Cooldown = max(0.0, self.skill1Cooldown - dt);
    self.skill2Cooldown = max(0.0, self.skill2Cooldown - dt);
    self.skill3Cooldown = max(0.0, self.skill3Cooldown - dt);
    self.dashTimer = max(0.0, self.dashTimer - dt);
    self.rageTimer = max(0.0, self.rageTimer - dt);
    self.slowTimer = max(0.0, self.slowTimer - dt);
    self.rootTimer = max(0.0, self.rootTimer - dt);
    self.shieldTimer = max(0.0, self.shieldTimer - dt);
    self.weakenTimer = max(0.0, self.weakenTimer - dt);
    self.hitStunTimer = max(0.0, self.hitStunTimer - dt);
    self.comboWindowTimer = max(0.0, self.comboWindowTimer - dt);

    if (self.comboWindowTimer <= 0 && !self.isAttacking) {
      self.comboStep = 0;
    }

    if (self.action == ActionType.idle || self.action == ActionType.walk) {
      if ((foe.x - self.x).abs() > 4) {
        self.facing = foe.x >= self.x ? 1 : -1;
      }
    }

    if (self.dashTimer > 0) {
      self.x = (self.x + self.dashDir * 1150.0 * dt).clamp(55.0, arenaWidth - 55.0);
      self.actionTimer += dt;
      if (self.dashTimer <= 0) {
        self.action = ActionType.idle;
      }
      return;
    }

    if (self.hitStunTimer > 0) {
      self.action = ActionType.hit;
      return;
    }

    final elColor = ModConfigService.instance.primaryColorOf(self.element).toARGB32();

    if (input.skill1 && self.skill1Cooldown <= 0) {
      self.skill1Cooldown = 2.4;
      self.dashTimer = 0.24;
      self.dashDir = input.moveX.abs() > 0.15 ? input.moveX.sign : self.facing.toDouble();
      self.action = ActionType.dash;
      self.actionTimer = 0.0;
      self.actionDuration = 0.24;
      _emitEvent(events, {'t': 'dash', 'x': self.x, 'c': elColor});
      return;
    }

    if (input.skill3 && self.skill3Cooldown <= 0 && !self.isAttacking) {
      self.skill3Cooldown = 14.0;
      self.rageTimer = 6.0;
      self.action = ActionType.rage;
      self.actionTimer = 0.0;
      self.actionDuration = 0.28;
      _emitEvent(events, {'t': 'rage', 'x': self.x, 'txt': AppStrings(widget.settings.language).rageActiveText});
      return;
    }

    if (input.skill2 && self.skill2Cooldown <= 0 && !self.isAttacking) {
      self.skill2Cooldown = 5.5;
      self.action = ActionType.skill2;
      self.actionTimer = 0.0;
      self.actionDuration = 0.32;
      _triggerElementSkill2(idx, self, foe, events);
      return;
    }

    if (input.basicAttack && (!self.isAttacking || self.actionTimer > self.actionDuration * 0.65)) {
      final step = self.comboStep % 3;
      self.action = step == 0
          ? ActionType.attack1
          : (step == 1 ? ActionType.attack2 : ActionType.attack3);
      self.actionTimer = 0.0;
      self.actionDuration = step == 0 ? 0.26 : (step == 1 ? 0.32 : 0.42);
      self.attackHitRegistered = false;
      self.comboStep = (step + 1) % 3;
      self.comboWindowTimer = 0.85;
      self.facing = foe.x >= self.x ? 1 : -1;
      self.x = (self.x + self.facing * (step == 2 ? 26.0 : 14.0)).clamp(55.0, arenaWidth - 55.0);
      _emitEvent(events, {'t': 'swing', 'step': step, 'x': self.x + self.facing * 45});
      return;
    }

    if (self.action != ActionType.idle && self.action != ActionType.walk) {
      self.actionTimer += dt;
      if (self.isAttacking &&
          !self.attackHitRegistered &&
          self.actionTimer >= self.actionDuration * 0.32) {
        self.attackHitRegistered = true;
        _resolveMeleeHit(self, foe, events);
      }
      if (self.actionTimer >= self.actionDuration) {
        self.action = ActionType.idle;
        self.actionTimer = 0.0;
      }
      return;
    }

    if (input.moveX.abs() > 0.08 && self.rootTimer <= 0) {
      double speed = 300.0;
      if (self.isRage) speed *= 1.35;
      if (self.slowTimer > 0) speed *= 0.55;
      self.x = (self.x + input.moveX * speed * dt).clamp(55.0, arenaWidth - 55.0);
      self.action = ActionType.walk;
    } else {
      self.action = ActionType.idle;
    }
  }

  void _resolveMeleeHit(
    FighterState attacker,
    FighterState defender,
    List<Map<String, dynamic>> events,
  ) {
    final step = attacker.action == ActionType.attack1
        ? 0
        : (attacker.action == ActionType.attack2 ? 1 : 2);
    final reach = step == 2 ? 115.0 : 94.0;
    final dx = (defender.x - attacker.x) * attacker.facing;
    if (dx < -20 || dx > reach) return;

    if (defender.isInvulnerable) {
      _emitEvent(events, {
        't': 'dodge',
        'x': defender.x,
        'txt': AppStrings(widget.settings.language).dodgeText,
      });
      return;
    }

    double baseDmg = step == 0 ? 8.5 : (step == 1 ? 11.5 : 17.0);
    if (attacker.isRage) baseDmg *= 1.40;
    if (defender.isRage) baseDmg *= 0.65;
    if (defender.shieldTimer > 0) baseDmg *= 0.70;
    if (defender.weakenTimer > 0) baseDmg *= 1.25;

    final dmg = baseDmg.roundToDouble();
    defender.hp = max(0.0, defender.hp - dmg);
    defender.hitStunTimer = step == 2 ? 0.28 : 0.16;
    defender.x = (defender.x + attacker.facing * (step == 2 ? 55.0 : 22.0))
        .clamp(55.0, arenaWidth - 55.0);

    if (step == 2) {
      if (attacker.element == ElementType.es) defender.slowTimer = 1.4;
      if (attacker.element == ElementType.tumbuhan) {
        attacker.hp = min(FighterState.maxHealth, attacker.hp + 4.0);
      }
    }

    _emitEvent(events, {
      't': 'hit',
      'x': defender.x,
      'dmg': dmg.toInt(),
      'c': ModConfigService.instance.primaryColorOf(attacker.element).toARGB32(),
      'step': step,
    });
  }

  void _triggerElementSkill2(
    int ownerIdx,
    FighterState self,
    FighterState foe,
    List<Map<String, dynamic>> events,
  ) {
    final dir = self.facing.toDouble();
    final mult = self.isRage ? 1.40 : 1.0;

    switch (self.element) {
      case ElementType.api:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 36,
          vx: dir * 630,
          radius: 26,
          damage: 22 * mult,
          knockback: 95,
          life: 1.5,
        ));
        break;
      case ElementType.air:
        self.hp = min(FighterState.maxHealth, self.hp + 8.0);
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 40,
          vx: dir * 460,
          radius: 34,
          damage: 18 * mult,
          knockback: 165,
          life: 1.4,
        ));
        break;
      case ElementType.es:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 35,
          y: 26,
          vx: dir * 520,
          radius: 28,
          damage: 18 * mult,
          knockback: 65,
          life: 1.4,
        ));
        break;
      case ElementType.tanah:
        self.shieldTimer = 3.2;
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 85,
          y: 22,
          vx: dir * 160,
          radius: 65,
          damage: 22 * mult,
          knockback: 130,
          life: 0.35,
        ));
        break;
      case ElementType.tumbuhan:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 35,
          y: 28,
          vx: dir * 560,
          radius: 26,
          damage: 16 * mult,
          knockback: 30,
          life: 1.3,
        ));
        break;
      case ElementType.petir:
        self.x = (self.x + dir * 140).clamp(55.0, arenaWidth - 55.0);
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: foe.x,
          y: 120,
          vx: 0,
          radius: 42,
          damage: 24 * mult,
          knockback: 90,
          life: 0.38,
          isLightningTelegraph: true,
          telegraphTimer: 0.18,
        ));
        break;
      case ElementType.kegelapan:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 38,
          vx: dir * 690,
          radius: 24,
          damage: 20 * mult,
          knockback: 80,
          life: 1.3,
        ));
        break;
      case ElementType.cahaya:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 240,
          vx: dir * 20,
          radius: 230,
          damage: 21 * mult,
          knockback: 110,
          life: 0.25,
          isBeam: true,
        ));
        break;
      case ElementType.angin:
        _projectiles.add(Projectile(
          id: _nextProjId++,
          ownerIndex: ownerIdx,
          element: self.element,
          x: self.x + dir * 38,
          vx: dir * 390,
          radius: 36,
          damage: 20 * mult,
          knockback: 210,
          life: 1.6,
        ));
        break;
    }

    _emitEvent(events, {
      't': 'skill',
      'x': self.x + dir * 60,
      'c': ModConfigService.instance.primaryColorOf(self.element).toARGB32(),
    });
  }

  void _stepProjectiles(double dt, List<Map<String, dynamic>> events) {
    final toRemove = <Projectile>[];
    for (final p in _projectiles) {
      p.life -= dt;
      if (p.life <= 0) {
        toRemove.add(p);
        continue;
      }
      if (p.isLightningTelegraph && p.telegraphTimer > 0) {
        p.telegraphTimer -= dt;
        continue;
      }

      p.x += p.vx * dt;
      if (p.x < 0 || p.x > arenaWidth) {
        toRemove.add(p);
        continue;
      }

      final target = p.ownerIndex == 0 ? _p2 : _p1;
      final caster = p.ownerIndex == 0 ? _p1 : _p2;
      if (p.hitOnce) continue;

      final dist = (target.x - p.x).abs();
      if (dist <= p.radius + 18.0) {
        p.hitOnce = true;
        if (!p.isBeam && !p.isLightningTelegraph) {
          toRemove.add(p);
        }

        if (target.isInvulnerable) {
          _emitEvent(events, {
            't': 'dodge',
            'x': target.x,
            'txt': AppStrings(widget.settings.language).dodgeText,
          });
          continue;
        }

        double dmg = p.damage;
        if (target.isRage) dmg *= 0.65;
        if (target.shieldTimer > 0) dmg *= 0.70;
        if (target.weakenTimer > 0) dmg *= 1.25;

        final finalDmg = dmg.roundToDouble();
        target.hp = max(0.0, target.hp - finalDmg);
        target.hitStunTimer = 0.24;

        final pushDir = target.x >= p.x ? 1.0 : -1.0;
        target.x = (target.x + pushDir * p.knockback).clamp(55.0, arenaWidth - 55.0);

        if (p.element == ElementType.es) target.slowTimer = 2.6;
        if (p.element == ElementType.tumbuhan) {
          target.rootTimer = 1.6;
          caster.hp = min(FighterState.maxHealth, caster.hp + 10.0);
        }
        if (p.element == ElementType.kegelapan) target.weakenTimer = 3.2;

        _emitEvent(events, {
          't': 'hit',
          'x': target.x,
          'dmg': finalDmg.toInt(),
          'c': ModConfigService.instance.primaryColorOf(p.element).toARGB32(),
          'step': 2,
        });
      }
    }
    _projectiles.removeWhere((p) => toRemove.contains(p));
  }

  void _checkWinner(List<Map<String, dynamic>> events) {
    if (_p1.hp <= 0 && _p2.hp <= 0) {
      _winnerIndex = 2;
      _p1.action = ActionType.ko;
      _p2.action = ActionType.ko;
      _emitEvent(events, {'t': 'ko'});
    } else if (_p2.hp <= 0) {
      _winnerIndex = 0;
      _p2.action = ActionType.ko;
      _emitEvent(events, {'t': 'ko'});
    } else if (_p1.hp <= 0) {
      _winnerIndex = 1;
      _p1.action = ActionType.ko;
      _emitEvent(events, {'t': 'ko'});
    } else if (_remainingSeconds <= 0) {
      if ((_p1.hp - _p2.hp).abs() < 0.5) {
        _winnerIndex = 2;
      } else {
        _winnerIndex = _p1.hp > _p2.hp ? 0 : 1;
      }
      _emitEvent(events, {'t': 'ko'});
    }
  }

  PlayerInput _computeBotInput(double dt) {
    _botThinkTimer -= dt;
    if (_botThinkTimer > 0) {
      return PlayerInput(moveX: _botInput.moveX);
    }

    switch (widget.botDifficulty) {
      case BotDifficulty.easy:
        _botThinkTimer = 0.42;
        break;
      case BotDifficulty.medium:
        _botThinkTimer = 0.22;
        break;
      case BotDifficulty.hard:
        _botThinkTimer = 0.09;
        break;
    }

    final dist = (_p1.x - _p2.x).abs();
    final dirToPlayer = _p1.x < _p2.x ? -1.0 : 1.0;

    final out = PlayerInput();

    final projectileNear = _projectiles.any(
      (p) => p.ownerIndex == 0 && (p.x - _p2.x).abs() < 140,
    );
    final playerAttackingClose = _p1.isAttacking && dist < 120;

    final dodgeChance = widget.botDifficulty == BotDifficulty.easy
        ? 0.06
        : (widget.botDifficulty == BotDifficulty.medium ? 0.28 : 0.62);

    if ((projectileNear || playerAttackingClose) &&
        _p2.skill1Cooldown <= 0 &&
        _rng.nextDouble() < dodgeChance) {
      out.moveX = -dirToPlayer;
      out.skill1 = true;
      _botInput = out;
      return out;
    }

    final rageChance = widget.botDifficulty == BotDifficulty.easy
        ? 0.10
        : (widget.botDifficulty == BotDifficulty.medium ? 0.40 : 0.85);
    if (_p2.skill3Cooldown <= 0 && _p2.hp < 130 && _rng.nextDouble() < rageChance) {
      out.skill3 = true;
    }

    final skillChance = widget.botDifficulty == BotDifficulty.easy
        ? 0.15
        : (widget.botDifficulty == BotDifficulty.medium ? 0.45 : 0.80);
    if (_p2.skill2Cooldown <= 0 && dist < 480 && _rng.nextDouble() < skillChance) {
      out.skill2 = true;
    }

    if (dist > 82) {
      final approachRate = widget.botDifficulty == BotDifficulty.easy ? 0.65 : 0.95;
      out.moveX = _rng.nextDouble() < approachRate ? dirToPlayer : 0.0;
    } else {
      final atkRate = widget.botDifficulty == BotDifficulty.easy
          ? 0.42
          : (widget.botDifficulty == BotDifficulty.medium ? 0.72 : 0.92);
      if (_rng.nextDouble() < atkRate) {
        out.basicAttack = true;
      } else if (widget.botDifficulty == BotDifficulty.hard) {
        out.moveX = -dirToPlayer * 0.6;
      }
    }

    _botInput = out;
    return out;
  }

  void _emitEvent(List<Map<String, dynamic>> events, Map<String, dynamic> ev) {
    events.add(ev);
    _handleEventVisual(ev);
  }

  void _handleEventVisual(Map<String, dynamic> ev) {
    final t = ev['t'] as String?;
    final x = (ev['x'] as num?)?.toDouble() ?? 500.0;
    final mod = ModConfigService.instance;
    final burstCount = mod.stickman.hitBurstCount;
    final fx = mod.effects;

    switch (t) {
      case 'swing':
        final step = ev['step'] as int? ?? 0;
        AudioService.instance.playSfx(
          step == 0 ? SfxType.punch1 : (step == 1 ? SfxType.punch2 : SfxType.punch3),
        );
        if (fx.attackEffect.isNotEmpty) {
          _visualFxList.add(_ActiveVisualFx(path: fx.attackEffect, x: x, y: 55, size: 110 * fx.effectScale, life: 0.35));
        }
        break;
      case 'dash':
        AudioService.instance.playSfx(SfxType.dash);
        _spawnBurst(x, 45, ev['c'] as int? ?? Colors.white.toARGB32(), max(4, burstCount ~/ 2));
        break;
      case 'skill':
        AudioService.instance.playSfx(SfxType.skill);
        _spawnBurst(x, 55, ev['c'] as int? ?? Colors.amber.toARGB32(), burstCount);
        if (fx.skill2Effect.isNotEmpty) {
          _visualFxList.add(_ActiveVisualFx(path: fx.skill2Effect, x: x, y: 65, size: 150 * fx.effectScale, life: 0.55));
        }
        break;
      case 'rage':
        AudioService.instance.playSfx(SfxType.rage);
        _spawnBurst(x, 50, mod.stickman.rageAuraColor.toARGB32(), burstCount + 6);
        _floatingTexts.add(FloatingText(
          text: ev['txt'] as String? ?? 'RAGE!',
          x: x,
          y: 120,
          colorValue: Colors.amberAccent.toARGB32(),
          big: true,
        ));
        break;
      case 'dodge':
        AudioService.instance.playSfx(SfxType.dodge);
        _floatingTexts.add(FloatingText(
          text: ev['txt'] as String? ?? 'DODGE!',
          x: x,
          y: 110,
          colorValue: Colors.cyanAccent.toARGB32(),
          big: true,
        ));
        break;
      case 'hit':
        final dmg = ev['dmg'] as int? ?? 10;
        final c = ev['c'] as int? ?? Colors.orange.toARGB32();
        _spawnBurst(x, 56, c, burstCount);
        if (fx.hitEffect.isNotEmpty) {
          _visualFxList.add(_ActiveVisualFx(path: fx.hitEffect, x: x, y: 58, size: 125 * fx.effectScale, life: 0.38));
        }
        _floatingTexts.add(FloatingText(
          text: '-$dmg',
          x: x + (_rng.nextDouble() * 20 - 10),
          y: 105,
          colorValue: Colors.white.toARGB32(),
          big: (ev['step'] as int? ?? 0) == 2,
        ));
        break;
      case 'ko':
        AudioService.instance.playSfx(SfxType.ko);
        break;
    }
  }

  void _spawnBurst(double x, double y, int colorValue, int count) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final spd = 60 + _rng.nextDouble() * 190;
      _particles.add(ParticleEffect(
        x: x,
        y: y,
        vx: cos(angle) * spd,
        vy: sin(angle) * spd,
        size: 3 + _rng.nextDouble() * 4,
        life: 0.38,
        colorValue: colorValue,
      ));
    }
  }

  void _updateParticlesAndTexts(double dt) {
    for (final p in _particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt;
    }
    _particles.removeWhere((p) => p.life <= 0);

    for (final ft in _floatingTexts) {
      ft.y += 38 * dt;
      ft.life -= dt;
    }
    _floatingTexts.removeWhere((ft) => ft.life <= 0);

    for (final v in _visualFxList) {
      v.life -= dt;
    }
    _visualFxList.removeWhere((v) => v.life <= 0);
  }

  Widget _positionedControl(
    double screenW,
    double screenH,
    ButtonPlacement placement,
    double baseSize,
    double opacity,
    Widget child,
  ) {
    final size = baseSize * placement.scale;
    final left = (placement.nx * screenW - size / 2).clamp(6.0, screenW - size - 6.0);
    final top = (placement.ny * screenH - size / 2).clamp(64.0, screenH - size - 6.0);
    return Positioned(
      left: left,
      top: top,
      child: Opacity(opacity: opacity, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(widget.settings.language);
    final mod = ModConfigService.instance;
    final fx = mod.effects;
    final mapConfig = mod.mapById(widget.settings.selectedMapId);
    final localFighter = _localIndex == 0 ? _p1 : _p2;
    final localEl = localFighter.element;
    final localElColor = mod.primaryColorOf(localEl);
    final layout = widget.settings.mobileLayout;
    final kb = widget.settings.keyBindings;
    final isDesktop = isDesktopPlatform;
    final blendMode = fx.effectBlendMode == 'screen' ? BlendMode.screen : BlendMode.srcOver;

    return Focus(
      focusNode: _battleFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final sw = constraints.maxWidth;
            final sh = constraints.maxHeight;
            final scaleX = sw / arenaWidth;
            final groundY = sh * groundRatio;
            final fScale = (sh / 370.0).clamp(0.75, 1.45);

            final analogSlot = layout.slots[ControlSlot.analog]!;
            final basicSlot = layout.slots[ControlSlot.basic]!;
            final sk1Slot = layout.slots[ControlSlot.skill1]!;
            final sk2Slot = layout.slots[ControlSlot.skill2]!;
            final sk3Slot = layout.slots[ControlSlot.skill3]!;

            return Stack(
              children: [
                if (mapConfig.type == 'image' && mapConfig.imagePath.isNotEmpty)
                  Positioned.fill(
                    child: ModImageView(path: mapConfig.imagePath, fit: BoxFit.cover),
                  ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: BattleStagePainter(mapConfig: mapConfig, animTime: _animTime),
                  ),
                ),

                // Persistent Custom Aura / Rage Effect (JPG/GIF/MP4-converted GIF)
                for (final fighter in [_p1, _p2])
                  if ((fighter.isRage && fx.rageEffect.isNotEmpty) || fx.auraEffect.isNotEmpty)
                    Positioned(
                      left: fighter.x * scaleX - (65 * fx.effectScale * fScale),
                      top: groundY - (125 * fx.effectScale * fScale),
                      width: 130 * fx.effectScale * fScale,
                      height: 130 * fx.effectScale * fScale,
                      child: IgnorePointer(
                        child: _EffectBlendLayer(
                          blendMode: blendMode,
                          child: ModImageView(
                            path: (fighter.isRage && fx.rageEffect.isNotEmpty)
                                ? fx.rageEffect
                                : fx.auraEffect,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),

                Positioned.fill(
                  child: CustomPaint(
                    painter: _ArenaEntitiesPainter(
                      p1: _p1,
                      p2: _p2,
                      projectiles: _projectiles,
                      particles: _particles,
                      floatingTexts: _floatingTexts,
                      animTime: _animTime,
                      arenaWidth: arenaWidth,
                      arenaHeight: arenaHeight,
                      groundRatio: groundRatio,
                    ),
                  ),
                ),

                // Transient Custom Attack / Skill2 / Hit Effects (JPG/GIF/MP4-converted GIF)
                for (final vfx in _visualFxList)
                  Positioned(
                    left: vfx.x * scaleX - (vfx.size * fScale / 2),
                    top: groundY - (vfx.y * fScale) - (vfx.size * fScale / 2),
                    width: vfx.size * fScale,
                    height: vfx.size * fScale,
                    child: IgnorePointer(
                      child: _EffectBlendLayer(
                        blendMode: blendMode,
                        child: ModImageView(path: vfx.path, fit: BoxFit.contain),
                      ),
                    ),
                  ),

                // Top HUD
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _HealthHud(
                                label: 'Player 1',
                                fighter: _p1,
                                alignRight: false,
                                hud: mod.hud,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.white30),
                                    ),
                                    child: Text(
                                      _remainingSeconds.ceil().toString().padLeft(2, '0'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      AudioService.instance.playSfx(SfxType.click);
                                      setState(() {
                                        _isPaused = !_isPaused;
                                        _overlayBtnIdx = 0;
                                      });
                                    },
                                    icon: const Icon(Icons.pause_circle_filled, color: Colors.white70, size: 24),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: _HealthHud(
                                label: _isMultiplayer
                                    ? 'Player 2'
                                    : 'Bot (${widget.botDifficulty.name.toUpperCase()})',
                                fighter: _p2,
                                alignRight: true,
                                hud: mod.hud,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Analog Stick
                _positionedControl(
                  sw,
                  sh,
                  analogSlot,
                  128.0,
                  layout.opacity,
                  _HorizontalAnalogStick(
                    size: 128.0 * analogSlot.scale,
                    leftHint: isDesktop ? kb.labelOf(DesktopAction.moveLeft) : null,
                    rightHint: isDesktop ? kb.labelOf(DesktopAction.moveRight) : null,
                    onChanged: (dx) => _analogMoveX = dx,
                  ),
                ),

                // Skill 3 (Rage Mode)
                _positionedControl(
                  sw,
                  sh,
                  sk3Slot,
                  56.0,
                  layout.opacity,
                  _SkillButton(
                    size: 56.0 * sk3Slot.scale,
                    icon: Icons.whatshot,
                    label: s.rageLabel,
                    keyHint: isDesktop ? kb.labelOf(DesktopAction.skill3) : null,
                    color: mod.stickman.rageAuraColor,
                    cooldown: localFighter.skill3Cooldown,
                    maxCooldown: 14.0,
                    isActive: localFighter.isRage,
                    onPressed: () => _queuedSkill3 = true,
                  ),
                ),

                // Skill 2 (Element Skill)
                _positionedControl(
                  sw,
                  sh,
                  sk2Slot,
                  56.0,
                  layout.opacity,
                  _SkillButton(
                    size: 56.0 * sk2Slot.scale,
                    icon: localEl.icon,
                    label: 'SK2',
                    keyHint: isDesktop ? kb.labelOf(DesktopAction.skill2) : null,
                    color: localElColor,
                    cooldown: localFighter.skill2Cooldown,
                    maxCooldown: 5.5,
                    onPressed: () => _queuedSkill2 = true,
                  ),
                ),

                // Skill 1 (Dash)
                _positionedControl(
                  sw,
                  sh,
                  sk1Slot,
                  56.0,
                  layout.opacity,
                  _SkillButton(
                    size: 56.0 * sk1Slot.scale,
                    icon: Icons.directions_run,
                    label: s.dashLabel,
                    keyHint: isDesktop ? kb.labelOf(DesktopAction.skill1) : null,
                    color: Colors.cyanAccent,
                    cooldown: localFighter.skill1Cooldown,
                    maxCooldown: 2.4,
                    isActive: localFighter.isInvulnerable,
                    onPressed: () => _queuedSkill1 = true,
                  ),
                ),

                // Basic Attack
                _positionedControl(
                  sw,
                  sh,
                  basicSlot,
                  82.0,
                  layout.opacity,
                  _BasicAttackButton(
                    size: 82.0 * basicSlot.scale,
                    elementColor: localElColor,
                    comboStep: localFighter.comboStep,
                    keyHint: isDesktop ? kb.labelOf(DesktopAction.basicAttack) : null,
                    onPressed: () => _queuedBasic = true,
                  ),
                ),

                // Pause Overlay
                if (_isPaused && _winnerIndex == -1)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.72),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.paused,
                              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _overlayBtnIdx == 0 ? Colors.amber.shade700 : Colors.grey.shade800,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => setState(() => _isPaused = false),
                              child: Text(s.resume),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _overlayBtnIdx == 1 ? Colors.amberAccent : Colors.white,
                                side: BorderSide(color: _overlayBtnIdx == 1 ? Colors.amberAccent : Colors.white54),
                              ),
                              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                              child: Text(s.backToMenu),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Victory / Defeat / Disconnect Overlay
                if (_winnerIndex != -1 || _disconnected)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.76),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _disconnected
                                  ? s.disconnected
                                  : (_winnerIndex == 0
                                      ? s.p1Wins
                                      : (_winnerIndex == 1
                                          ? (_isMultiplayer ? s.p2Wins : s.botWins)
                                          : s.drawText)),
                              style: const TextStyle(
                                color: Colors.amber,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!_disconnected)
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _overlayBtnIdx == 0 ? Colors.amber.shade700 : Colors.grey.shade800,
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: () {
                                      AudioService.instance.playSfx(SfxType.select);
                                      if (_isMultiplayer) {
                                        widget.lanService?.sendRematch();
                                      }
                                      setState(() => _resetMatch());
                                    },
                                    icon: const Icon(Icons.replay),
                                    label: Text(s.rematch),
                                  ),
                                const SizedBox(width: 14),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _overlayBtnIdx == 1 ? Colors.amberAccent : Colors.white,
                                    side: BorderSide(color: _overlayBtnIdx == 1 ? Colors.amberAccent : Colors.white54),
                                  ),
                                  onPressed: () {
                                    AudioService.instance.playSfx(SfxType.click);
                                    Navigator.of(context).popUntil((r) => r.isFirst);
                                  },
                                  icon: const Icon(Icons.home),
                                  label: Text(s.backToMenu),
                                ),
                              ],
                            ),
                          ],
                        ),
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

class _EffectBlendLayer extends SingleChildRenderObjectWidget {
  final BlendMode blendMode;
  const _EffectBlendLayer({required this.blendMode, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBlendLayer(blendMode);

  @override
  void updateRenderObject(BuildContext context, _RenderBlendLayer renderObject) {
    renderObject.blendMode = blendMode;
  }
}

class _RenderBlendLayer extends RenderProxyBox {
  BlendMode _blendMode;
  _RenderBlendLayer(this._blendMode);

  set blendMode(BlendMode v) {
    if (_blendMode == v) return;
    _blendMode = v;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (_blendMode == BlendMode.srcOver) {
      super.paint(context, offset);
      return;
    }
    context.canvas.saveLayer(offset & size, Paint()..blendMode = _blendMode);
    super.paint(context, offset);
    context.canvas.restore();
  }
}

class _HealthHud extends StatelessWidget {
  final String label;
  final FighterState fighter;
  final bool alignRight;
  final HudModConfig hud;

  const _HealthHud({
    required this.label,
    required this.fighter,
    required this.alignRight,
    required this.hud,
  });

  @override
  Widget build(BuildContext context) {
    final mod = ModConfigService.instance;
    final elOv = mod.getElementOverride(fighter.element);
    final ratio = (fighter.hp / FighterState.maxHealth).clamp(0.0, 1.0);

    final Widget avatarContent = elOv.customLogo.isNotEmpty
        ? Padding(
            padding: const EdgeInsets.all(4),
            child: ModImageView(
              path: elOv.customLogo,
              fit: BoxFit.contain,
              fallback: Icon(fighter.element.icon, color: elOv.primaryColor, size: hud.profileSize * 0.55),
            ),
          )
        : Icon(fighter.element.icon, color: elOv.primaryColor, size: hud.profileSize * 0.55);

    Widget iconWidget;
    if (hud.profileShape == 'diamond') {
      iconWidget = Transform.rotate(
        angle: pi / 4,
        child: Container(
          width: hud.profileSize,
          height: hud.profileSize,
          decoration: BoxDecoration(
            color: hud.profileBgColor.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: elOv.primaryColor, width: hud.profileBorderWidth),
          ),
          child: Transform.rotate(angle: -pi / 4, child: avatarContent),
        ),
      );
    } else {
      iconWidget = Container(
        width: hud.profileSize,
        height: hud.profileSize,
        decoration: BoxDecoration(
          color: hud.profileBgColor.withValues(alpha: 0.85),
          shape: hud.profileShape == 'circle' ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: hud.profileShape == 'circle' ? null : BorderRadius.circular(8),
          border: Border.all(color: elOv.primaryColor, width: hud.profileBorderWidth),
        ),
        child: avatarContent,
      );
    }

    Widget barFill;
    if (hud.healthBarStyle == 'segmented') {
      const segments = 10;
      barFill = Row(
        children: List.generate(segments, (i) {
          final segIndex = alignRight ? (segments - 1 - i) : i;
          final filled = ratio >= (segIndex + 0.5) / segments;
          return Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: filled
                    ? (ratio > 0.5 ? hud.healthColorHigh : (ratio > 0.25 ? hud.healthColorMid : hud.healthColorLow))
                    : Colors.transparent,
              ),
            ),
          );
        }),
      );
    } else {
      barFill = Align(
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: ratio,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(max(0, hud.healthBarRadius - 2)),
              color: hud.healthBarStyle == 'solid'
                  ? (ratio > 0.5 ? hud.healthColorHigh : (ratio > 0.25 ? hud.healthColorMid : hud.healthColorLow))
                  : null,
              gradient: hud.healthBarStyle == 'solid'
                  ? null
                  : LinearGradient(
                      begin: alignRight ? Alignment.centerRight : Alignment.centerLeft,
                      end: alignRight ? Alignment.centerLeft : Alignment.centerRight,
                      colors: [hud.healthColorLow, hud.healthColorMid, hud.healthColorHigh],
                    ),
              boxShadow: hud.healthBarStyle == 'neon'
                  ? [BoxShadow(color: hud.healthColorHigh.withValues(alpha: 0.7), blurRadius: 8)]
                  : null,
            ),
          ),
        ),
      );
    }

    final barWidget = Expanded(
      child: Container(
        height: hud.healthBarHeight,
        decoration: BoxDecoration(
          color: hud.healthBarBgColor,
          borderRadius: BorderRadius.circular(hud.healthBarRadius),
          border: Border.all(color: hud.healthBarBorderColor, width: hud.healthBarBorderWidth),
        ),
        child: barFill,
      ),
    );

    return Column(
      crossAxisAlignment: alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          children: alignRight
              ? [barWidget, const SizedBox(width: 8), iconWidget]
              : [iconWidget, const SizedBox(width: 8), barWidget],
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisAlignment: alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Text(
              hud.showHpNumber ? '$label (${fighter.hp.ceil()})' : label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                shadows: [Shadow(color: Colors.black, blurRadius: 4)],
              ),
            ),
            if (fighter.isRage) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'RAGE',
                  style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _HorizontalAnalogStick extends StatefulWidget {
  final double size;
  final String? leftHint;
  final String? rightHint;
  final ValueChanged<double> onChanged;

  const _HorizontalAnalogStick({
    required this.size,
    this.leftHint,
    this.rightHint,
    required this.onChanged,
  });

  @override
  State<_HorizontalAnalogStick> createState() => _HorizontalAnalogStickState();
}

class _HorizontalAnalogStickState extends State<_HorizontalAnalogStick> {
  double _knobDx = 0.0;

  double get _maxRadius => widget.size * 0.33;

  void _updateDx(Offset localPos) {
    final center = widget.size / 2;
    final dx = (localPos.dx - center).clamp(-_maxRadius, _maxRadius);
    setState(() => _knobDx = dx);
    widget.onChanged(dx / _maxRadius);
  }

  void _reset() {
    setState(() => _knobDx = 0.0);
    widget.onChanged(0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (d) => _updateDx(d.localPosition),
      onPanUpdate: (d) => _updateDx(d.localPosition),
      onPanEnd: (_) => _reset(),
      onPanCancel: _reset,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.78), width: 2.0),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: widget.size * 0.72,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Positioned(
              left: 8,
              child: widget.leftHint != null
                  ? Text(widget.leftHint!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))
                  : const Icon(Icons.chevron_left, color: Colors.white70, size: 22),
            ),
            Positioned(
              right: 8,
              child: widget.rightHint != null
                  ? Text(widget.rightHint!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))
                  : const Icon(Icons.chevron_right, color: Colors.white70, size: 22),
            ),
            Transform.translate(
              offset: Offset(_knobDx, 0),
              child: Container(
                width: widget.size * 0.38,
                height: widget.size * 0.38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.32),
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillButton extends StatelessWidget {
  final double size;
  final IconData icon;
  final String label;
  final String? keyHint;
  final Color color;
  final double cooldown;
  final double maxCooldown;
  final bool isActive;
  final VoidCallback onPressed;

  const _SkillButton({
    required this.size,
    required this.icon,
    required this.label,
    this.keyHint,
    required this.color,
    required this.cooldown,
    required this.maxCooldown,
    this.isActive = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final ready = cooldown <= 0.05;
    return GestureDetector(
      onTapDown: ready ? (_) => onPressed() : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? color.withValues(alpha: 0.85) : Colors.black.withValues(alpha: 0.78),
              border: Border.all(
                color: ready ? color : Colors.white30,
                width: isActive ? 3.0 : 2.0,
              ),
              boxShadow: [
                if (isActive || ready)
                  BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 10),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: ready ? color : Colors.white38, size: size * 0.39),
                    Text(
                      label,
                      style: TextStyle(
                        color: ready ? Colors.white : Colors.white38,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                if (!ready)
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.65),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cooldown.toStringAsFixed(1),
                      style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
          if (keyHint != null)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white54),
                ),
                child: Text(
                  keyHint!,
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BasicAttackButton extends StatelessWidget {
  final double size;
  final Color elementColor;
  final int comboStep;
  final String? keyHint;
  final VoidCallback onPressed;

  const _BasicAttackButton({
    required this.size,
    required this.elementColor,
    required this.comboStep,
    this.keyHint,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final stepNum = (comboStep % 3) + 1;
    return GestureDetector(
      onTapDown: (_) => onPressed(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.85),
              border: Border.all(color: elementColor, width: 3.0),
              boxShadow: [BoxShadow(color: elementColor.withValues(alpha: 0.5), blurRadius: 12)],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sports_mma, color: elementColor, size: size * 0.39),
                Text(
                  'ATK $stepNum/3',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          if (keyHint != null)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.white54),
                ),
                child: Text(
                  keyHint!,
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ArenaEntitiesPainter extends CustomPainter {
  final FighterState p1;
  final FighterState p2;
  final List<Projectile> projectiles;
  final List<ParticleEffect> particles;
  final List<FloatingText> floatingTexts;
  final double animTime;
  final double arenaWidth;
  final double arenaHeight;
  final double groundRatio;

  const _ArenaEntitiesPainter({
    required this.p1,
    required this.p2,
    required this.projectiles,
    required this.particles,
    required this.floatingTexts,
    required this.animTime,
    required this.arenaWidth,
    required this.arenaHeight,
    required this.groundRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final mod = ModConfigService.instance;
    final scaleX = size.width / arenaWidth;
    final groundY = size.height * groundRatio;
    final fighterScale = (size.height / 370.0).clamp(0.75, 1.45);

    _drawFighter(canvas, p1, scaleX, groundY, fighterScale);
    _drawFighter(canvas, p2, scaleX, groundY, fighterScale);

    for (final pr in projectiles) {
      final px = pr.x * scaleX;
      final py = groundY - pr.y * fighterScale;
      final color = mod.primaryColorOf(pr.element);
      final sec = mod.secondaryColorOf(pr.element);

      if (pr.isBeam) {
        final beamW = pr.radius * 2 * scaleX;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(px, py), width: beamW, height: 28 * fighterScale),
          Paint()
            ..color = color.withValues(alpha: 0.85)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(px, py), width: beamW, height: 12 * fighterScale),
          Paint()..color = Colors.white,
        );
      } else if (pr.isLightningTelegraph) {
        if (pr.telegraphTimer > 0) {
          canvas.drawLine(
            Offset(px, 0),
            Offset(px, groundY),
            Paint()
              ..color = color.withValues(alpha: 0.45)
              ..strokeWidth = 3,
          );
        } else {
          final bolt = Path()
            ..moveTo(px - 10, 0)
            ..lineTo(px + 14, groundY * 0.35)
            ..lineTo(px - 12, groundY * 0.65)
            ..lineTo(px + 8, groundY);
          canvas.drawPath(
            bolt,
            Paint()
              ..color = color
              ..strokeWidth = 10
              ..style = PaintingStyle.stroke
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
          );
          canvas.drawPath(
            bolt,
            Paint()
              ..color = Colors.white
              ..strokeWidth = 4
              ..style = PaintingStyle.stroke,
          );
        }
      } else {
        final r = pr.radius * 0.65 * fighterScale;
        canvas.drawCircle(
          Offset(px, py),
          r * 1.4,
          Paint()
            ..color = color.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawCircle(
          Offset(px, py),
          r,
          Paint()
            ..shader = RadialGradient(colors: [sec, color]).createShader(
              Rect.fromCircle(center: Offset(px, py), radius: r),
            ),
        );
      }
    }

    for (final pt in particles) {
      final alpha = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x * scaleX, groundY - pt.y * fighterScale),
        pt.size * fighterScale,
        Paint()..color = Color(pt.colorValue).withValues(alpha: alpha),
      );
    }

    for (final ft in floatingTexts) {
      final tp = TextPainter(
        text: TextSpan(
          text: ft.text,
          style: TextStyle(
            color: Color(ft.colorValue).withValues(alpha: ft.life.clamp(0.0, 1.0)),
            fontSize: ft.big ? 20 : 15,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(color: Colors.black, blurRadius: 5)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(ft.x * scaleX - tp.width / 2, groundY - ft.y * fighterScale),
      );
    }
  }

  void _drawFighter(
    Canvas canvas,
    FighterState f,
    double scaleX,
    double groundY,
    double fighterScale,
  ) {
    final progress = f.actionDuration > 0
        ? (f.actionTimer / f.actionDuration).clamp(0.0, 1.0)
        : 0.0;
    StickmanDrawHelper.drawStickman(
      canvas: canvas,
      footPos: Offset(f.x * scaleX, groundY),
      scale: fighterScale,
      element: f.element,
      facing: f.facing,
      action: f.action,
      actionProgress: progress,
      animTime: animTime,
      isInvulnerable: f.isInvulnerable,
      isRage: f.isRage,
      isSlowed: f.slowTimer > 0,
      isRooted: f.rootTimer > 0,
      isShielded: f.shieldTimer > 0,
      isWeakened: f.weakenTimer > 0,
    );
  }

  @override
  bool shouldRepaint(covariant _ArenaEntitiesPainter oldDelegate) => true;
}
