import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../brand.dart';
import '../l10n.dart';
import '../layout.dart';
import '../theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.createSession(email.text.trim(), password.text);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final t = localeController.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(t.t('auth.title'))),
          body: PageBody(
            children: [
              const EkdBrandMark(size: 48, centered: true),
              const SizedBox(height: 20),
              Text(t.t('auth.lead'), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              TextField(
                controller: email,
                decoration: InputDecoration(labelText: t.t('auth.email')),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                decoration: InputDecoration(labelText: t.t('auth.password')),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: EkdColors.maroon)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : _signIn,
                child: Text(busy ? t.t('auth.submitting') : t.t('auth.submit')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/join'),
                child: Text(t.t('auth.joinGuest')),
              ),
            ],
          ),
        );
      },
    );
  }
}
