import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/check_in_provider.dart';
import 'providers/friend_provider.dart';
import 'providers/habit_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/check_in_repository.dart';
import 'repositories/friend_repository.dart';
import 'repositories/habit_repository.dart';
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
        // Friends: restarts its streams when the signed-in user changes and
        // clears everything on logout.
        ChangeNotifierProxyProvider<AuthProvider, FriendProvider>(
          create: (_) => FriendProvider(FriendRepository()),
          update: (_, auth, friends) =>
              friends!..updateSession(auth.uid, auth.profile),
        ),

        // Feature providers depend on the signed-in uid. When auth.uid
        // changes or becomes null (logout), they cancel their
        // StreamSubscriptions and clear their state.
        ChangeNotifierProxyProvider<AuthProvider, HabitProvider>(
          create: (_) => HabitProvider(HabitRepository()),
          update: (_, auth, habits) => habits!..updateUser(auth.uid),
        ),
        // Also needs HabitProvider: it listens to today's log of every
        // habit due today, so it must know which habits those are.
        ChangeNotifierProxyProvider2<AuthProvider, HabitProvider,
            CheckInProvider>(
          create: (_) => CheckInProvider(CheckInRepository()),
          update: (_, auth, habits, checkIns) =>
              checkIns!..update(auth.uid, habits.activeHabits),
        ),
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