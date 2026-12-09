import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthRepository {
  AuthRepository() : _api = Dio(BaseOptions(baseUrl: const String.fromEnvironment('API_BASE_URL')));
  final Dio _api;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<bool> hasSession() async => (await _storage.read(key: 'auth_token')) != null;

  Future<LocalProfile> profile() async => LocalProfile(
    name: await _storage.read(key: 'account_name') ?? 'EcoShield member',
    email: await _storage.read(key: 'account_email') ?? '',
  );

  Future<void> login(String email, String password, {bool register = false, String? name}) async {
    if (email.trim().isEmpty || password.length < 6) throw const FormatException('Enter an email and a password with at least 6 characters.');
    String token = 'demo-${DateTime.now().millisecondsSinceEpoch}';
    if (_api.options.baseUrl.isNotEmpty) {
      final response = await _api.post(register ? '/auth/register' : '/auth/login', data: {'email': email, 'password': password, if (register) 'name': name});
      token = response.data['token'] as String;
    } else if (register) {
      if ((name ?? '').trim().isEmpty) throw const FormatException('Enter your name to create an account.');
      final existing = await _storage.read(key: 'account_email');
      if (existing == email.trim().toLowerCase()) throw const FormatException('An account already exists for this email.');
      await _storage.write(key: 'account_email', value: email.trim().toLowerCase());
      await _storage.write(key: 'account_password_hash', value: _hash(password));
      await _storage.write(key: 'account_name', value: name!.trim());
    } else {
      final savedEmail = await _storage.read(key: 'account_email');
      final savedHash = await _storage.read(key: 'account_password_hash');
      if (savedEmail != email.trim().toLowerCase() || savedHash != _hash(password)) throw const FormatException('Email or password is incorrect.');
    }
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<void> logout() => _storage.delete(key: 'auth_token');
  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();
}

class LocalProfile {
  const LocalProfile({required this.name, required this.email});
  final String name;
  final String email;
}
