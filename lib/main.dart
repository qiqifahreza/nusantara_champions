import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';
import 'services/mod_config_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  await ModConfigService.instance.load();
  final settings = SettingsService();
  await settings.load();
  runApp(NusantaraChampionsApp(settings: settings));
}

class NusantaraChampionsApp extends StatelessWidget {
  final SettingsService? settings;
  const NusantaraChampionsApp({super.key, this.settings});

  @override
  Widget build(BuildContext context) {
    final activeSettings = settings ?? SettingsService();
    return AnimatedBuilder(
      animation: Listenable.merge([activeSettings, ModConfigService.instance]),
      builder: (_, _) {
        return MaterialApp(
          title: 'Nusantara Champions',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: const Color(0xFF141210),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE04848),
              secondary: Color(0xFFFFB74D),
            ),
          ),
          home: HomeScreen(settings: activeSettings),
        );
      },
    );
  }
}
