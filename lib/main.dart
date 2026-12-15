import 'package:material_ui/material_ui.dart';
import 'screens.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EkdConnectApp());
}

class EkdConnectApp extends StatelessWidget {
  const EkdConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EKD Connect',
      debugShowCheckedModeBanner: false,
      theme: buildEkdTheme(),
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
      },
    );
  }
}

