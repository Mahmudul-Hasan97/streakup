import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const StreakUpApp());
}

class StreakUpApp extends StatelessWidget {
  const StreakUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthRepository())),

        // TODO(teammates): register the other feature providers here.
        // Each one depends on the signed-in uid, so use
        // ChangeNotifierProxyProvider<AuthProvider, X> and, when auth.uid
        // changes or becomes null (logout), cancel its StreamSubscriptions
        // and clear its state.
        //
        // TODO: HabitProvider    (habits stream, create/edit/archive, today's list)
        // TODO: CheckInProvider  (log stream, check in / undo, streaks)
        // TODO: FriendProvider   (requests, friends, leaderboard, cheers)
      ],
      child: MaterialApp(
        title: 'StreakUp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const AuthGate(),
      ),
    );
  }
}

/// Shows the right screen for the current auth state.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    switch (context.watch<AuthProvider>().status) {
      case AuthStatus.unknown:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case AuthStatus.signedOut:
        return const LoginScreen();
      case AuthStatus.signedIn:
        return const HomeShell();
    }
  }
}
