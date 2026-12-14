import 'package:material_ui/material_ui.dart';

enum ElementType {
  api,       // 0 - Fire
  air,       // 1 - Water
  es,        // 2 - Ice
  tanah,     // 3 - Earth
  tumbuhan,  // 4 - Plant/Nature
  petir,     // 5 - Lightning
  kegelapan, // 6 - Darkness
  cahaya,    // 7 - Light
  angin,     // 8 - Wind
}

extension ElementTypeX on ElementType {
  String displayName(String lang) {
    final isId = lang == 'id';
    switch (this) {
      case ElementType.api:
        return isId ? 'Api' : 'Fire';
      case ElementType.air:
        return isId ? 'Air' : 'Water';
      case ElementType.es:
        return isId ? 'Es' : 'Ice';
      case ElementType.tanah:
        return isId ? 'Tanah' : 'Earth';
      case ElementType.tumbuhan:
        return isId ? 'Tumbuhan' : 'Nature';
      case ElementType.petir:
        return isId ? 'Petir' : 'Lightning';
      case ElementType.kegelapan:
        return isId ? 'Kegelapan' : 'Darkness';
      case ElementType.cahaya:
        return isId ? 'Cahaya' : 'Light';
      case ElementType.angin:
        return isId ? 'Angin' : 'Wind';
    }
  }

  Color get primaryColor {
    switch (this) {
      case ElementType.api:
        return const Color(0xFFFF4520);
      case ElementType.air:
        return const Color(0xFF1E90FF);
      case ElementType.es:
        return const Color(0xFF5CE1E6);
      case ElementType.tanah:
        return const Color(0xFFB87333);
      case ElementType.tumbuhan:
        return const Color(0xFF32CD32);
      case ElementType.petir:
        return const Color(0xFFFFD700);
      case ElementType.kegelapan:
        return const Color(0xFF9B51E0);
      case ElementType.cahaya:
        return const Color(0xFFFFEE93);
      case ElementType.angin:
        return const Color(0xFF7FFFD4);
    }
  }

  Color get secondaryColor {
    switch (this) {
      case ElementType.api:
        return const Color(0xFFFFAE00);
      case ElementType.air:
        return const Color(0xFF00D4FF);
      case ElementType.es:
        return const Color(0xFFE0FFFF);
      case ElementType.tanah:
        return const Color(0xFF6B4423);
      case ElementType.tumbuhan:
        return const Color(0xFF98FB98);
      case ElementType.petir:
        return const Color(0xFFFFF8A6);
      case ElementType.kegelapan:
        return const Color(0xFF3C1053);
      case ElementType.cahaya:
        return const Color(0xFFFFB703);
      case ElementType.angin:
        return const Color(0xFFFFFFFF);
    }
  }

  IconData get icon {
    switch (this) {
      case ElementType.api:
        return Icons.local_fire_department;
      case ElementType.air:
        return Icons.water_drop;
      case ElementType.es:
        return Icons.ac_unit;
      case ElementType.tanah:
        return Icons.landscape;
      case ElementType.tumbuhan:
        return Icons.eco;
      case ElementType.petir:
        return Icons.bolt;
      case ElementType.kegelapan:
        return Icons.nightlight_round;
      case ElementType.cahaya:
        return Icons.wb_sunny;
      case ElementType.angin:
        return Icons.air;
    }
  }

  String skill2Name(String lang) {
    final isId = lang == 'id';
    switch (this) {
      case ElementType.api:
        return isId ? 'Bola Api Meteor' : 'Meteor Fireball';
      case ElementType.air:
        return isId ? 'Gelombang Pasang' : 'Tidal Surge';
      case ElementType.es:
        return isId ? 'Duri Kristal Es' : 'Frost Spike';
      case ElementType.tanah:
        return isId ? 'Hantaman Bumi' : 'Earth Shatter';
      case ElementType.tumbuhan:
        return isId ? 'Jerat Akar Berduri' : 'Thorn Snare';
      case ElementType.petir:
        return isId ? 'Sambaran Halilintar' : 'Thunder Strike';
      case ElementType.kegelapan:
        return isId ? 'Tombak Bayangan' : 'Shadow Spear';
      case ElementType.cahaya:
        return isId ? 'Sinar Surya' : 'Solar Beam';
      case ElementType.angin:
        return isId ? 'Angin Puyuh' : 'Cyclone Gale';
    }
  }

  String skill2Desc(String lang) {
    final isId = lang == 'id';
    switch (this) {
      case ElementType.api:
        return isId ? 'Melontarkan bola api berdaya ledak tinggi.' : 'Launches an explosive fireball.';
      case ElementType.air:
        return isId ? 'Gelombang air mendorong lawan & memulihkan HP.' : 'Water wave knocks back & heals HP.';
      case ElementType.es:
        return isId ? 'Membekukan & memperlambat gerak lawan.' : 'Chills and slows enemy movement.';
      case ElementType.tanah:
        return isId ? 'Gelombang batu + perisai pertahanan sementara.' : 'Rock shockwave + temporary armor.';
      case ElementType.tumbuhan:
        return isId ? 'Akar mengikat lawan & menyerap HP.' : 'Roots enemy in place & drains HP.';
      case ElementType.petir:
        return isId ? 'Meluncur cepat & memanggil petir dari langit.' : 'Blinks forward & drops a sky bolt.';
      case ElementType.kegelapan:
        return isId ? 'Tombak gelap yang melemahkan pertahanan lawan.' : 'Dark spear that weakens enemy defense.';
      case ElementType.cahaya:
        return isId ? 'Tembakan sinar cahaya jarak jauh super cepat.' : 'Instant long-range light beam.';
      case ElementType.angin:
        return isId ? 'Topan berputar yang menghempaskan lawan.' : 'Spinning tornado that blasts foe away.';
    }
  }

  List<String> comboNames(String lang) {
    final isId = lang == 'id';
    switch (this) {
      case ElementType.api:
        return isId
            ? ['Pukulan Bara', 'Tendangan Api', 'Uppercut Ledakan']
            : ['Ember Jab', 'Blaze Kick', 'Eruption Uppercut'];
      case ElementType.air:
        return isId
            ? ['Cambuk Air', 'Sapuan Ombak', 'Hantaman Tsunami']
            : ['Aqua Whip', 'Wave Sweep', 'Hydro Slam'];
      case ElementType.es:
        return isId
            ? ['Tinju Beku', 'Tendangan Gletser', 'Pecahan Kristal']
            : ['Frost Jab', 'Glacier Kick', 'Crystal Smash'];
      case ElementType.tanah:
        return isId
            ? ['Kepalan Batu', 'Tabrakan Cadas', 'Hentakan Gempa']
            : ['Stone Fist', 'Boulder Ram', 'Quake Stomp'];
      case ElementType.tumbuhan:
        return isId
            ? ['Tebasan Sulur', 'Tendangan Duri', 'Ledakan Akar']
            : ['Vine Lash', 'Thorn Kick', 'Root Burst'];
      case ElementType.petir:
        return isId
            ? ['Sentakan Percik', 'Sabetan Volt', 'Guntur Menggelegar']
            : ['Spark Strike', 'Volt Slash', 'Thunder Impact'];
      case ElementType.kegelapan:
        return isId
            ? ['Cakar Bayangan', 'Serangan Kelam', 'Sayatan Hampa']
            : ['Shadow Claw', 'Umbral Cross', 'Void Rend'];
      case ElementType.cahaya:
        return isId
            ? ['Telapak Cahaya', 'Putaran Surya', 'Kilatan Nova']
            : ['Radiant Palm', 'Solar Spin', 'Nova Flash'];
      case ElementType.angin:
        return isId
            ? ['Tusukan Angin', 'Tendangan Badai', 'Hembusan Topan']
            : ['Gale Jab', 'Cyclone Kick', 'Tempest Thrust'];
    }
  }
}
