import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LocalUserSession {
  const LocalUserSession({
    required this.email,
    required this.isSignedIn,
    this.name,
    this.university,
    this.accessToken,
    this.refreshToken,
  });

  final String? name;
  final String? university;
  final String email;
  final bool isSignedIn;
  final String? accessToken;
  final String? refreshToken;

  factory LocalUserSession.fromJson(Map<String, dynamic> json) {
    return LocalUserSession(
      name: json['name'] as String?,
      university: json['university'] as String?,
      email: json['email'] as String,
      isSignedIn: json['isSignedIn'] as bool? ?? false,
      accessToken: null,
    );
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'university': university,
    'email': email,
    'isSignedIn': isSignedIn,
  };
}

class LocalUserSessionStore {
  LocalUserSessionStore._();

  static final instance = LocalUserSessionStore._();
  static const _fileName = 'eduethiopia_user_session.json';
  static const _secureStorage = FlutterSecureStorage();
  static const _tokenKey = 'eduethiopia_api_token';
  static const _refreshTokenKey = 'eduethiopia_refresh_token';

  Future<File> get _file async =>
      File('${(await getApplicationDocumentsDirectory()).path}/$_fileName');

  Future<LocalUserSession?> read() async {
    try {
      final file = await _file;
      if (!await file.exists()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, dynamic> || json['email'] is! String) {
        return null;
      }
      final saved = LocalUserSession.fromJson(json);
      final token = await _secureStorage.read(key: _tokenKey);
      final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
      return LocalUserSession(
        name: saved.name,
        university: saved.university,
        email: saved.email,
        isSignedIn: saved.isSignedIn && token != null,
        accessToken: token,
        refreshToken: refreshToken,
      );
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(LocalUserSession session) async {
    final file = await _file;
    await file.writeAsString(jsonEncode(session.toJson()));
    if (session.accessToken?.isNotEmpty == true) {
      await _secureStorage.write(key: _tokenKey, value: session.accessToken);
    } else {
      await _secureStorage.delete(key: _tokenKey);
    }
    if (session.refreshToken?.isNotEmpty == true) {
      await _secureStorage.write(key: _refreshTokenKey, value: session.refreshToken);
    } else {
      await _secureStorage.delete(key: _refreshTokenKey);
    }
  }

  Future<void> updateProfile({
    required String? name,
    required String? university,
    required String? email,
  }) async {
    final current = await read();
    final updatedEmail = email?.trim().isNotEmpty == true
        ? email!.trim()
        : current?.email;
    if (updatedEmail == null) return;
    await write(
      LocalUserSession(
        name: name,
        university: university,
        email: updatedEmail,
        isSignedIn: current?.isSignedIn ?? true,
        accessToken: current?.accessToken,
        refreshToken: current?.refreshToken,
      ),
    );
  }

  Future<void> signOut() async {
    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    final current = await read();
    if (current == null) return;
    await write(
      LocalUserSession(
        name: current.name,
        university: current.university,
        email: current.email,
        isSignedIn: false,
      ),
    );
  }
}
