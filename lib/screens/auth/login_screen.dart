import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/validators.dart';
import 'auth_widgets.dart';
import 'register_screen.dart';

/// Email + password login. Shown by AuthGate when signed out.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    // Don't show an old error (e.g. from logout) when this screen opens.
    // Runs after the first frame because it calls notifyListeners().
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isBusy) return; // double-tap guard
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    // On success AuthGate switches to HomeShell by itself.
    // On failure auth.errorMessage is shown in the banner.
    await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text, // passwords are never trimmed
    );
  }

  Future<void> _openRegister() async {
    final auth = context.read<AuthProvider>();
    auth.clearError();
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen()));
    // Back on login: drop any error left over from the register screen.
    if (mounted) auth.clearError();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;

    return AuthPage(
      title: 'Welcome back',
      subtitle: 'Log in to keep your streaks going.',
      // Illustration only: a goal to aim for, not the user's real data.
      scoreLabel: 'NEXT GOAL',
      scoreValue: 30,
      scoreCaption: 'day streak',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (auth.errorMessage != null) ...[
                ErrorBanner(message: auth.errorMessage!),
                const SizedBox(height: AppSpacing.lg),
              ],
              TextFormField(
                controller: _emailController,
                enabled: !busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                maxLength: maxEmailLength,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  counterText: '', // hide the 0/100 counter
                ),
                validator: validateEmail,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _passwordController,
                enabled: !busy,
                obscureText: _hidePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                maxLength: maxPasswordLength,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  counterText: '',
                  suffixIcon: PasswordToggle(
                    hidden: _hidePassword,
                    onPressed: () =>
                        setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: validatePassword,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.xl),
              SubmitButton(label: 'Log in', busy: busy, onPressed: _submit),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: busy ? null : _openRegister,
                child: const Text("Don't have an account? Register"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
