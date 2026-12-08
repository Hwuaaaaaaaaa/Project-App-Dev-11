import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../models/user.dart';
import '../repositories/auth_repository.dart';

class AuthService {
  AuthService({AuthRepository? repository})
    : _repository = repository ?? AuthRepository();

  static const _iterations = 210000;
  static const _saltLength = 16;
  static const _hashLength = 32;

  final AuthRepository _repository;
  final Pbkdf2 _pbkdf2 = Pbkdf2.hmacSha256(
    iterations: _iterations,
    bits: _hashLength * 8,
  );

  Future<User> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final hash = await _deriveHash(password, salt);
    return _repository.register(
      fullName: fullName,
      email: email,
      passwordHash: base64UrlEncode(hash),
      passwordSalt: base64UrlEncode(salt),
    );
  }

  Future<User?> login({required String email, required String password}) async {
    final record = await _repository.credentialsForEmail(
      email.trim().toLowerCase(),
    );
    if (record == null) return null;

    final salt = base64Url.decode(record['password_salt'] as String);
    final expectedHash = base64Url.decode(record['password_hash'] as String);
    final actualHash = await _deriveHash(password, salt);
    if (!_constantTimeEquals(expectedHash, actualHash)) return null;

    await _repository.startSession(record['id'] as int);
    return User.fromMap(record);
  }

  Future<User?> currentSession() => _repository.currentSession();

  Future<void> logout() => _repository.clearSession();

  Future<List<int>> _deriveHash(String password, List<int> salt) async {
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return await key.extractBytes();
  }

  bool _constantTimeEquals(List<int> first, List<int> second) {
    if (first.length != second.length) return false;
    var difference = 0;
    for (var index = 0; index < first.length; index++) {
      difference |= first[index] ^ second[index];
    }
    return difference == 0;
  }
}
