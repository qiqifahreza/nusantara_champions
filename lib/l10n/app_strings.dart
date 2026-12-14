class AppStrings {
  final String lang;
  const AppStrings(this.lang);

  bool get isId => lang == 'id';

  String get playGame => 'Play Game';
  String get settings => isId ? 'Pengaturan' : 'Settings';
  String get about => isId ? 'Tentang' : 'About';
  String get back => isId ? 'Kembali' : 'Back';

  // Mode Select
  String get selectMode => isId ? 'PILIH MODE PERTARUNGAN' : 'SELECT BATTLE MODE';
  String get singlePlayer => 'SINGLE PLAYER';
  String get singlePlayerDesc => isId
      ? 'Pertempuran 1 vs Komputer (Mode Offline).\nCocok untuk latihan dan menguji keahlian elemen.'
      : '1 vs Computer battle (Offline Mode).\nGreat for practice and mastering elemental skills.';
  String get multiplayer => 'MULTIPLAYER';
  String get multiplayerDesc => isId
      ? 'Pertempuran 1 vs 1 Player (WiFi yang sama).\nCukup masukkan Room Code 4 digit angka untuk bermain.'
      : '1 vs 1 Player vs Player battle (Same WiFi).\nSimply enter the 4-digit Room Code to play.';

  String get botDifficulty => isId ? 'Tingkat Kesulitan Bot' : 'Bot Difficulty';
  String get easy => isId ? 'Mudah' : 'Easy';
  String get medium => isId ? 'Sedang' : 'Medium';
  String get hard => isId ? 'Sulit' : 'Hard';
  String get startSingle => isId ? 'Mulai Latihan' : 'Start Practice';

  String get stageLabel => isId ? 'Arena Nusantara' : 'Nusantara Arena';

  // Multiplayer Room (No IP Needed!)
  String get createRoom => isId ? 'Buat Room' : 'Create Room';
  String get joinRoom => isId ? 'Gabung Room' : 'Join Room';
  String get roomCode => isId ? 'Kode Room (4 Digit)' : 'Room Code (4 Digits)';
  String get waitingOpponent => isId
      ? 'Menunggu pemain lain memasukkan kode di WiFi yang sama...'
      : 'Waiting for another player on the same WiFi to enter the code...';
  String get sameWifiHint => isId
      ? 'Pastikan kedua perangkat terhubung pada WiFi / Hotspot yang sama. Tanpa perlu IP!'
      : 'Make sure both devices are on the same WiFi / Hotspot. No IP address needed!';
  String get enterCode => isId ? 'Masukkan 4 digit kode' : 'Enter 4-digit code';
  String get searchingRoom => isId ? 'Mencari room otomatis di WiFi...' : 'Auto-discovering room on WiFi...';
  String get cancel => isId ? 'Batal' : 'Cancel';
  String get connect => isId ? 'Masuk Room' : 'Join Room';
  String get roomNotFound => isId
      ? 'Room tidak ditemukan. Pastikan kode benar & kedua perangkat di WiFi yang sama.'
      : 'Room not found. Verify the 4-digit code & ensure both devices share the same WiFi.';

  // Settings
  String get settingsTitle => isId ? 'PENGATURAN' : 'SETTINGS';
  String get languageLabel => isId ? 'Bahasa / Language' : 'Language / Bahasa';
  String get audioControls => isId ? 'Kontrol Suara' : 'Audio Controls';
  String get music => isId ? 'Musik Latar' : 'Background Music';
  String get sfx => isId ? 'Efek Suara (SFX)' : 'Sound Effects (SFX)';

  // Desktop Keybindings
  String get keybindingsTitle => isId ? 'Tombol Kustom (Keyboard)' : 'Custom Keybindings';
  String get pressAnyKey => isId ? 'Tekan tombol keyboard baru...' : 'Press any keyboard key...';
  String get resetDefault => isId ? 'Reset Default' : 'Reset Default';
  String get actionMoveLeft => isId ? 'Gerak Kiri' : 'Move Left';
  String get actionMoveRight => isId ? 'Gerak Kanan' : 'Move Right';
  String get actionBasic => 'Basic Attack';
  String get actionSkill1 => 'Skill 1 (Dash)';
  String get actionSkill2 => 'Skill 2 (Element)';
  String get actionSkill3 => 'Skill 3 (Rage)';
  String get actionPause => 'Pause';

  // Mobile Layout Editor
  String get mobileLayoutTitle => isId ? 'Tata Letak Tombol (Mobile)' : 'Button Layout (Mobile)';
  String get openLayoutEditor => isId ? 'Atur Tata Letak Tombol' : 'Customize Button Layout';
  String get layoutEditorHint => isId
      ? 'Geser tombol ke posisi favoritmu, lalu atur ukuran atau simpan.'
      : 'Drag buttons to your preferred position, adjust size, then save.';
  String get buttonScale => isId ? 'Ukuran Tombol' : 'Button Size';
  String get buttonOpacity => isId ? 'Transparansi' : 'Opacity';
  String get leftHandedPreset => isId ? 'Mode Kidal' : 'Left-Handed';
  String get saveLayout => isId ? 'Simpan Tata Letak' : 'Save Layout';

  // About
  String get aboutTitle => isId ? 'TENTANG APLIKASI' : 'ABOUT APPLICATION';
  String get aboutConceptTitle => isId ? 'Konsep Game' : 'Game Concept';
  String get aboutConceptBody => isId
      ? 'Nusantara Champions adalah game Mobile & Desktop Fighting 1v1 kasual dengan karakter siluet stickman dinamis, 9 sistem elemen, dan latar visual bernuansa Nusantara.'
      : 'Nusantara Champions is a casual 1v1 fighting game for Mobile & Desktop featuring dynamic silhouette stickman fighters, 9 elemental systems, and Indonesian-inspired stages.';
  String get teamTitle => 'TEAM ANAK JAHAT';

  // Element Selection
  String get chooseElement => isId ? 'Pilih Elemen Anda' : 'Choose your element';
  String get selectBtn => isId ? 'Pilih' : 'Select';
  String get readyBtn => isId ? 'Siap' : 'Ready';
  String get waitingP1 => 'Waiting Player 1...';
  String get waitingP2 => 'Waiting Player 2...';
  String get waitingReady => isId ? 'Menunggu lawan siap...' : 'Waiting opponent ready...';
  String get clickSelectHint => isId ? 'Klik Pilih untuk mengunci elemen' : 'Click Select to confirm element';
  String get clickReadyHint => isId ? 'Klik Siap untuk memulai pertarungan' : 'Click Ready for battle';
  String get botElementLabel => isId ? 'Elemen Bot' : 'Bot Element';
  String get randomBot => isId ? 'Acak' : 'Random';

  // Battle
  String get dashLabel => 'DASH';
  String get rageLabel => 'RAGE';
  String get dodgeText => isId ? 'KEBAL!' : 'DODGE!';
  String get rageActiveText => 'RAGE MODE!';
  String get p1Wins => isId ? 'PLAYER 1 MENANG!' : 'PLAYER 1 WINS!';
  String get p2Wins => isId ? 'PLAYER 2 MENANG!' : 'PLAYER 2 WINS!';
  String get botWins => isId ? 'BOT MENANG!' : 'BOT WINS!';
  String get drawText => isId ? 'SERI!' : 'DRAW!';
  String get rematch => isId ? 'Main Lagi' : 'Rematch';
  String get backToMenu => isId ? 'Kembali ke Beranda' : 'Main Menu';
  String get paused => isId ? 'JEDA' : 'PAUSED';
  String get resume => isId ? 'Lanjutkan' : 'Resume';
  String get disconnected => isId ? 'Koneksi terputus dari lawan.' : 'Disconnected from opponent.';
}
