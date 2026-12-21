import 'package:flutter_localizations/flutter_localizations.dart';
// material_ui re-exports GlobalMaterialLocalizations; keep Flutter's delegate.
import 'package:material_ui/material_ui.dart' hide GlobalMaterialLocalizations;
import 'l10n.dart';
import 'personal_room_settings_screen.dart';
import 'room/room_screen.dart';
import 'screens.dart';
import 'theme.dart';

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
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) {
            return Directionality(
              textDirection: locale.isRtl
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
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
