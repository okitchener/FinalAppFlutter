import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/account_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.accounts,
    this.createAccount = false,
  });

  final AccountService accounts;
  final bool createAccount;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _creating;
  bool _working = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _creating = widget.createAccount;
  }

  Future<void> _submit({bool google = false}) async {
    if (!google && (_email.text.trim().isEmpty || _password.text.isEmpty)) {
      setState(() => _error = 'Enter your email and password.');
      return;
    }

    setState(() {
      _working = true;
      _error = null;
      _notice = null;
    });
    try {
      if (google) {
        await widget.accounts.signInWithGoogle();
      } else if (_creating) {
        final signedIn = await widget.accounts.createAccount(
          _email.text.trim(),
          _password.text,
        );
        if (!signedIn && mounted) {
          setState(() {
            _creating = false;
            _password.clear();
            _notice = 'Check your email for a confirmation link, then sign in.';
          });
        }
      } else {
        await widget.accounts.signIn(_email.text.trim(), _password.text);
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } on Exception catch (error) {
      debugPrint('Account sign-in failed: $error');
      if (mounted) {
        setState(
          () => _error = 'Sign-in failed. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_creating ? 'Create account' : 'Sign in'),
        backgroundColor: const Color(0xFF176B43),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.fitness_center,
                  color: Color(0xFF176B43),
                  size: 40,
                ),
                const SizedBox(height: 8),
                Text(
                  _creating ? 'Start your journey' : 'Welcome back',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF176B43),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your fitness profile, all in one place.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: true,
                  autofillHints: [
                    _creating
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                if (_notice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _notice!,
                      style: const TextStyle(color: Color(0xFF176B43)),
                    ),
                  ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _working ? null : () => _submit(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176B43),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(_creating ? 'Create account' : 'Sign in'),
                ),
                OutlinedButton(
                  onPressed: _working ? null : () => _submit(google: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF176B43),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Continue with Google'),
                ),
                TextButton(
                  onPressed: _working
                      ? null
                      : () => setState(() {
                          _creating = !_creating;
                          _error = null;
                          _notice = null;
                        }),
                  child: Text(
                    _creating
                        ? 'Already have an account? Sign in'
                        : 'Create an account',
                  ),
                ),
                if (_working) const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
