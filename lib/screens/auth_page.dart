import 'package:flutter/material.dart';

import '../services/auth_repository.dart';
import '../theme.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.onSignedIn,
    required this.onAuthenticate,
  });

  final VoidCallback onSignedIn;
  final Future<AuthenticationResult> Function(
    String email,
    String password, {
    bool register,
    String? name,
  })
  onAuthenticate;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _confirm = TextEditingController();
  bool _register = false;
  bool _submitting = false;
  String? _confirmationMessage;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_register ? 'Create account' : 'Sign in')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 30),
        const Center(
          child: SizedBox(
            height: 72,
            width: 72,
            child: Image(image: AssetImage('assets/images/ecoshield_logo.png')),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _register ? 'Create your account' : 'Welcome back!',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 30,
            color: ink,
          ),
        ),
        const SizedBox(height: 8),
        if (_confirmationMessage != null) ...[
          Semantics(liveRegion: true, child: Text(_confirmationMessage!)),
          const SizedBox(height: 8),
        ],
        const Text('Use your email and a password of at least 6 characters.'),
        const SizedBox(height: 28),
        if (_register) ...[
          TextField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email address',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            border: OutlineInputBorder(),
          ),
        ),
        if (_register) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Confirm password',
              border: OutlineInputBorder(),
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Text(
              _submitting
                  ? (_register ? 'Creating account…' : 'Signing in…')
                  : (_register ? 'Create account' : 'Sign in'),
            ),
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : () => setState(() {
            _register = !_register;
            _confirmationMessage = null;
          }),
          child: Center(
            child: Text(
              _register
                  ? 'Already have an account? Sign in'
                  : 'Create an account',
            ),
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : widget.onSignedIn,
          child: const Center(child: Text('Continue as Guest')),
        ),
      ],
    ),
  );

  Future<void> _submit() async {
    if (_submitting) return;
    if (_register && _password.text != _confirm.text) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Passwords do not match.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await widget.onAuthenticate(
        _email.text,
        _password.text,
        register: _register,
        name: _register ? _name.text : null,
      );
      if (!mounted) return;
      if (result == AuthenticationResult.emailConfirmationRequired) {
        setState(() {
          _register = false;
          _password.clear();
          _confirm.clear();
          _confirmationMessage =
              'Check your email for a confirmation link, then sign in. '
              'If the address is already registered, you can sign in below.';
        });
        return;
      }
    } on FormatException catch (error) {
      final message = error.message;
      final isNetworkError =
          message.contains('SocketException') ||
              message.contains('Failed host lookup') ||
              message.contains('Network is unreachable');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNetworkError
                  ? 'No internet connection. Please reconnect and try again.'
                  : message,
            ),
          ),
        );
      }
      return;
    } catch (error) {
      final message = error.toString();
      final isNetworkError =
          message.contains('SocketException') ||
              message.contains('Failed host lookup') ||
              message.contains('Network is unreachable');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNetworkError
                  ? 'No internet connection. Please reconnect and try again.'
                  : _register
                  ? 'Unable to create your account. Try again.'
                  : 'Unable to sign in. Check your details and try again.',
            ),
          ),
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
    if (mounted) widget.onSignedIn();
  }
}
