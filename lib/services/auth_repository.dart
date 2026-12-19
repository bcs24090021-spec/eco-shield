
import 'package:supabase_flutter/supabase_flutter.dart';

enum AuthenticationResult { signedIn, emailConfirmationRequired }

class AuthRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<bool> hasSession() async {
    return _client.auth.currentSession != null;
  }

  Future<LocalProfile> profile() async {
    final user = _client.auth.currentUser;

    return LocalProfile(
      name: user?.userMetadata?['full_name']?.toString()
          ?? 'EcoShield member',
      email: user?.email ?? '',
    );
  }

  Future<AuthenticationResult> login(
      String email,
      String password, {
        bool register = false,
        String? name,
      }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (cleanEmail.isEmpty || password.length < 6) {
      throw const FormatException(
        'Enter an email and a password with at least 6 characters.',
      );
    }

    try {
      if (register) {
        if ((name ?? '').trim().isEmpty) {
          throw const FormatException(
            'Enter your name to create an account.',
          );
        }

        final response = await _client.auth.signUp(
          email: cleanEmail,
          password: password,
          data: {
            'full_name': name!.trim(),
          },
        );

        if (response.session != null) {
          return AuthenticationResult.signedIn;
        }
        return AuthenticationResult.emailConfirmationRequired;
      } else {
        await _client.auth.signInWithPassword(
          email: cleanEmail,
          password: password,
        );
        return AuthenticationResult.signedIn;
      }
    } on AuthException catch (error) {
      throw FormatException(error.message);
    }
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }
}

class LocalProfile {
  const LocalProfile({
    required this.name,
    required this.email,
  });

  final String name;
  final String email;
}
