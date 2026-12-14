import 'element_type.dart';

enum GameMode { singlePlayer, multiplayer }

enum BotDifficulty { easy, medium, hard }

enum StageTheme { mountain, temple, volcano }

enum ActionType {
  idle,
  walk,
  attack1,
  attack2,
  attack3,
  dash,
  skill2,
  rage,
  hit,
  ko,
}

class PlayerInput {
  double moveX; // -1.0 .. 1.0 (Strictly horizontal left/right)
  bool basicAttack;
  bool skill1;
  bool skill2;
  bool skill3;

  PlayerInput({
    this.moveX = 0.0,
    this.basicAttack = false,
    this.skill1 = false,
    this.skill2 = false,
    this.skill3 = false,
  });

  Map<String, dynamic> toJson() => {
        'mx': moveX,
        'b': basicAttack,
        's1': skill1,
        's2': skill2,
        's3': skill3,
      };

  factory PlayerInput.fromJson(Map<String, dynamic> json) => PlayerInput(
        moveX: (json['mx'] as num?)?.toDouble() ?? 0.0,
        basicAttack: json['b'] as bool? ?? false,
        skill1: json['s1'] as bool? ?? false,
        skill2: json['s2'] as bool? ?? false,
        skill3: json['s3'] as bool? ?? false,
      );
}

class FighterState {
  static const double maxHealth = 160.0;

  ElementType element;
  double x;
  int facing; // 1 = right, -1 = left
  double hp;
  ActionType action;
  double actionTimer;
  double actionDuration;
  int comboStep; // 0, 1, 2
  double comboWindowTimer;
  bool attackHitRegistered;

  double skill1Cooldown;
  double skill2Cooldown;
  double skill3Cooldown;

  double dashTimer;
  double dashDir;
  double rageTimer;
  double slowTimer;
  double rootTimer;
  double shieldTimer;
  double weakenTimer;
  double hitStunTimer;

  FighterState({
    required this.element,
    required this.x,
    required this.facing,
    this.hp = maxHealth,
    this.action = ActionType.idle,
    this.actionTimer = 0.0,
    this.actionDuration = 0.0,
    this.comboStep = 0,
    this.comboWindowTimer = 0.0,
    this.attackHitRegistered = false,
    this.skill1Cooldown = 0.0,
    this.skill2Cooldown = 0.0,
    this.skill3Cooldown = 0.0,
    this.dashTimer = 0.0,
    this.dashDir = 1.0,
    this.rageTimer = 0.0,
    this.slowTimer = 0.0,
    this.rootTimer = 0.0,
    this.shieldTimer = 0.0,
    this.weakenTimer = 0.0,
    this.hitStunTimer = 0.0,
  });

  bool get isInvulnerable => dashTimer > 0.0;
  bool get isRage => rageTimer > 0.0;
  bool get isAttacking =>
      action == ActionType.attack1 ||
      action == ActionType.attack2 ||
      action == ActionType.attack3;

  Map<String, dynamic> toJson() => {
        'el': element.index,
        'x': double.parse(x.toStringAsFixed(2)),
        'f': facing,
        'hp': double.parse(hp.toStringAsFixed(2)),
        'ac': action.index,
        'at': double.parse(actionTimer.toStringAsFixed(3)),
        'ad': double.parse(actionDuration.toStringAsFixed(3)),
        'cs': comboStep,
        's1': double.parse(skill1Cooldown.toStringAsFixed(2)),
        's2': double.parse(skill2Cooldown.toStringAsFixed(2)),
        's3': double.parse(skill3Cooldown.toStringAsFixed(2)),
        'dt': double.parse(dashTimer.toStringAsFixed(2)),
        'dd': dashDir,
        'rt': double.parse(rageTimer.toStringAsFixed(2)),
        'sl': double.parse(slowTimer.toStringAsFixed(2)),
        'ro': double.parse(rootTimer.toStringAsFixed(2)),
        'sh': double.parse(shieldTimer.toStringAsFixed(2)),
        'wk': double.parse(weakenTimer.toStringAsFixed(2)),
        'hs': double.parse(hitStunTimer.toStringAsFixed(2)),
      };

  factory FighterState.fromJson(Map<String, dynamic> json) => FighterState(
        element: ElementType.values[(json['el'] as int? ?? 0).clamp(0, 8)],
        x: (json['x'] as num?)?.toDouble() ?? 250.0,
        facing: json['f'] as int? ?? 1,
        hp: (json['hp'] as num?)?.toDouble() ?? maxHealth,
        action: ActionType.values[(json['ac'] as int? ?? 0).clamp(0, ActionType.values.length - 1)],
        actionTimer: (json['at'] as num?)?.toDouble() ?? 0.0,
        actionDuration: (json['ad'] as num?)?.toDouble() ?? 0.0,
        comboStep: json['cs'] as int? ?? 0,
        skill1Cooldown: (json['s1'] as num?)?.toDouble() ?? 0.0,
        skill2Cooldown: (json['s2'] as num?)?.toDouble() ?? 0.0,
        skill3Cooldown: (json['s3'] as num?)?.toDouble() ?? 0.0,
        dashTimer: (json['dt'] as num?)?.toDouble() ?? 0.0,
        dashDir: (json['dd'] as num?)?.toDouble() ?? 1.0,
        rageTimer: (json['rt'] as num?)?.toDouble() ?? 0.0,
        slowTimer: (json['sl'] as num?)?.toDouble() ?? 0.0,
        rootTimer: (json['ro'] as num?)?.toDouble() ?? 0.0,
        shieldTimer: (json['sh'] as num?)?.toDouble() ?? 0.0,
        weakenTimer: (json['wk'] as num?)?.toDouble() ?? 0.0,
        hitStunTimer: (json['hs'] as num?)?.toDouble() ?? 0.0,
      );
}

class Projectile {
  int id;
  int ownerIndex; // 0 or 1
  ElementType element;
  double x;
  double y; // vertical offset above ground (0 = ground level, 55 = chest height)
  double vx;
  double radius;
  double damage;
  double knockback;
  double life;
  bool isBeam;
  bool isLightningTelegraph;
  double telegraphTimer;
  bool hitOnce;

  Projectile({
    required this.id,
    required this.ownerIndex,
    required this.element,
    required this.x,
    this.y = 55.0,
    required this.vx,
    required this.radius,
    required this.damage,
    required this.knockback,
    required this.life,
    this.isBeam = false,
    this.isLightningTelegraph = false,
    this.telegraphTimer = 0.0,
    this.hitOnce = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'ow': ownerIndex,
        'el': element.index,
        'x': double.parse(x.toStringAsFixed(1)),
        'y': double.parse(y.toStringAsFixed(1)),
        'vx': vx,
        'r': radius,
        'dm': damage,
        'kb': knockback,
        'lf': double.parse(life.toStringAsFixed(2)),
        'bm': isBeam,
        'lt': isLightningTelegraph,
        'tt': double.parse(telegraphTimer.toStringAsFixed(2)),
      };

  factory Projectile.fromJson(Map<String, dynamic> json) => Projectile(
        id: json['id'] as int? ?? 0,
        ownerIndex: json['ow'] as int? ?? 0,
        element: ElementType.values[(json['el'] as int? ?? 0).clamp(0, 8)],
        x: (json['x'] as num?)?.toDouble() ?? 0.0,
        y: (json['y'] as num?)?.toDouble() ?? 55.0,
        vx: (json['vx'] as num?)?.toDouble() ?? 0.0,
        radius: (json['r'] as num?)?.toDouble() ?? 24.0,
        damage: (json['dm'] as num?)?.toDouble() ?? 18.0,
        knockback: (json['kb'] as num?)?.toDouble() ?? 80.0,
        life: (json['lf'] as num?)?.toDouble() ?? 1.0,
        isBeam: json['bm'] as bool? ?? false,
        isLightningTelegraph: json['lt'] as bool? ?? false,
        telegraphTimer: (json['tt'] as num?)?.toDouble() ?? 0.0,
      );
}

class ParticleEffect {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double life;
  double maxLife;
  int colorValue;

  ParticleEffect({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.life,
    required this.colorValue,
  }) : maxLife = life;
}

class FloatingText {
  String text;
  double x;
  double y;
  double life;
  int colorValue;
  bool big;

  FloatingText({
    required this.text,
    required this.x,
    required this.y,
    required this.colorValue,
    this.life = 0.85,
    this.big = false,
  });
}

class BattleSnapshot {
  FighterState p1;
  FighterState p2;
  List<Projectile> projectiles;
  double remainingSeconds;
  int winnerIndex; // -1 ongoing, 0 P1, 1 P2, 2 Draw
  List<Map<String, dynamic>> events;

  BattleSnapshot({
    required this.p1,
    required this.p2,
    required this.projectiles,
    required this.remainingSeconds,
    required this.winnerIndex,
    this.events = const [],
  });

  Map<String, dynamic> toJson() => {
        'p1': p1.toJson(),
        'p2': p2.toJson(),
        'pr': projectiles.map((p) => p.toJson()).toList(),
        'tm': double.parse(remainingSeconds.toStringAsFixed(1)),
        'wn': winnerIndex,
        'ev': events,
      };

  factory BattleSnapshot.fromJson(Map<String, dynamic> json) => BattleSnapshot(
        p1: FighterState.fromJson(json['p1'] as Map<String, dynamic>),
        p2: FighterState.fromJson(json['p2'] as Map<String, dynamic>),
        projectiles: ((json['pr'] as List?) ?? [])
            .map((e) => Projectile.fromJson(e as Map<String, dynamic>))
            .toList(),
        remainingSeconds: (json['tm'] as num?)?.toDouble() ?? 99.0,
        winnerIndex: json['wn'] as int? ?? -1,
        events: ((json['ev'] as List?) ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
      );
}
