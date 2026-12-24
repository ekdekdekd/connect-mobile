import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'personal_room_settings_screen.dart';
import 'room/room_screen.dart';
import 'screens/after_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/join_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/prejoin_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';
import 'update_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await localeController.load();
  runApp(const EkdConnectApp());
}

class EkdConnectApp extends StatelessWidget {
  const EkdConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final locale = localeController.locale;
        return MaterialApp(
          title: 'EKD Connect',
          debugShowCheckedModeBanner: false,
          theme: buildEkdTheme(),
          locale: locale.flutterLocale,
          supportedLocales: AppLocale.values
              .map((e) => e.flutterLocale)
              .toList(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            return Directionality(
              textDirection: locale.isRtl
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: UpdateBannerHost(child: child ?? const SizedBox.shrink()),
            );
          },
          initialRoute: '/',
          routes: {
            '/': (_) => const HomeScreen(),
            '/auth': (_) => const AuthScreen(),
            '/join': (_) => const JoinScreen(),
            '/schedule': (_) => const ScheduleScreen(),
            '/prejoin': (_) => const PrejoinScreen(),
            '/lobby': (_) => const LobbyScreen(),
            '/room': (_) => const RoomScreen(),
            '/after': (_) => const AfterScreen(),
            '/settings': (_) => const SettingsScreen(),
            '/personal-room': (_) => const PersonalRoomSettingsScreen(),
          },
        );
      },
    );
  }
}
