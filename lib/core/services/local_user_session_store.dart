import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class LocalUserSession {
  const LocalUserSession({
    required this.email,
    required this.isSignedIn,
    this.name,
    this.university,
  });

  final String? name;
  final String? university;
  final String email;
  final bool isSignedIn;

  factory LocalUserSession.fromJson(Map<String, dynamic> json) {
    return LocalUserSession(
      name: json['name'] as String?,
      university: json['university'] as String?,
      email: json['email'] as String,
      isSignedIn: json['isSignedIn'] as bool? ?? false,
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
      return LocalUserSession.fromJson(json);
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> write(LocalUserSession session) async {
    final file = await _file;
    await file.writeAsString(jsonEncode(session.toJson()));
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
      ),
    );
  }

  Future<void> signOut() async {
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
