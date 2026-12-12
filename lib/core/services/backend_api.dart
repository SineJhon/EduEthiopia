import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'local_user_session_store.dart';

/// Backend base URL can be configured per build with --dart-define.
/// For an Android emulator, the development server maps to 10.0.2.2.
class BackendApi {
  BackendApi._();
  static final instance = BackendApi._();
  static const _baseUrl = String.fromEnvironment(
    'EDUETHIOPIA_API_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  /// Converts transport and backend failures into student-safe copy. Backend
  /// response messages are deliberately never returned to the UI.
  String authErrorMessage(Object error) {
    if (error is SocketException) {
      return 'You appear to be offline. Check your internet connection and try again.';
    }
    if (error is TimeoutException) {
      return 'The connection is taking too long. Please try again.';
    }
    if (error is BackendException) {
      final detail = error.message.toLowerCase();
      if (error.statusCode == 429 ||
          detail.contains('rate limit') ||
          detail.contains('too many')) {
        return 'Too many attempts. Please wait a little before trying again.';
      }
      if (detail.contains('confirm') ||
          detail.contains('verify') ||
          detail.contains('not confirmed')) {
        return 'Please verify your email before signing in. Check your inbox.';
      }
      if (detail.contains('already registered') ||
          detail.contains('already exists')) {
        return 'An account may already use this email. Try signing in or resetting your password.';
      }
      if (detail.contains('invalid email')) {
        return 'Enter a valid email address and try again.';
      }
      if (error.statusCode == 401) {
        return 'The email or password is incorrect. Please check your details and try again.';
      }
      if (error.statusCode == 400 || error.statusCode == 403) {
        return 'Please check your details and try again.';
      }
      if (error.statusCode >= 500) {
        return "We couldn't connect to Edu Ethiopia right now. Please try again later.";
      }
    }
    if (error is HttpException || error is OSError) {
      return "We couldn't connect to Edu Ethiopia right now. Please try again later.";
    }
    return 'Something went wrong. Please try again.';
  }

  String _errorMessage(Object? decoded) {
    if (decoded is Map && decoded['error'] is Map) {
      final message = (decoded['error'] as Map)['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return 'Request failed.';
  }

  Future<Map<String, dynamic>> _jsonRequest(
    String method,
    String path, {
    Map<String, Object?>? body,
    String? token,
  }) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request = await client.openUrl(method, _uri(path));
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set('X-Client-Type', 'flutter');
      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 20));
      final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BackendException(_errorMessage(decoded), response.statusCode);
      }
      return Map<String, dynamic>.from(decoded as Map);
    } finally {
      client.close(force: true);
    }
  }

  Future<List<String>> getUniversities() async {
    final data = await _jsonRequest('GET', '/api/universities');
    final values = data['universities'];
    if (values is! List) {
      throw const BackendException('University list is unavailable.', 503);
    }
    return values
        .whereType<String>()
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();
  }

  Future<LocalUserSession> signIn(String email, String password) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return _session(data);
  }

  Future<String> confirmEmail(String tokenHash) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/email-confirm/complete',
      body: {'token_hash': tokenHash},
    );
    return data['message'] as String? ??
        'Email confirmed. You can now sign in in the EduEthiopia Android app.';
  }

  Future<String> requestPasswordReset(String email) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/password-reset',
      body: {'email': email.trim()},
    );
    return data['message'] as String? ??
        'If an account matches, recovery instructions will be sent to its email.';
  }

  Future<String> completePasswordReset(
    String tokenHash,
    String password,
  ) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/password-reset/complete',
      body: {'token_hash': tokenHash, 'password': password},
    );
    return data['message'] as String? ??
        'Password updated. Sign in with the new password.';
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    required String university,
  }) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/signup',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
        'university': university.trim(),
      },
    );
    return data['requires_confirmation'] == true;
  }

  LocalUserSession _session(Map<String, dynamic> data) {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    return LocalUserSession(
      name: user['name'] as String?,
      university: user['university'] as String?,
      email: user['email'] as String,
      isSignedIn: true,
      accessToken: data['token'] as String?,
      refreshToken: data['refresh_token'] as String?,
    );
  }

  Future<LocalUserSession> restore() async {
    final current = await LocalUserSessionStore.instance.read();
    if (current == null) throw const BackendException('Sign in again.', 401);
    final token = await _token();
    final renewed = await LocalUserSessionStore.instance.read();
    final data = await _jsonRequest('GET', '/api/profile', token: token);
    final user = Map<String, dynamic>.from(data['user'] as Map);
    return LocalUserSession(
      name: user['name'] as String?,
      university: user['university'] as String?,
      email: user['email'] as String,
      isSignedIn: true,
      accessToken: token,
      refreshToken: renewed?.refreshToken,
    );
  }

  Future<void> signOut() async {
    final current = await LocalUserSessionStore.instance.read();
    final token = current?.accessToken;
    if (token != null) {
      try {
        await _jsonRequest(
          'POST',
          '/api/auth/logout',
          body: const {},
          token: token,
        );
      } finally {
        await LocalUserSessionStore.instance.signOut();
      }
    } else {
      await LocalUserSessionStore.instance.signOut();
    }
  }

  Future<Map<String, dynamic>> plans() => _jsonRequest('GET', '/api/plans');

  Future<LocalUserSession> updateProfile({
    required String name,
    required String university,
  }) async {
    final token = await _token();
    final data = await _jsonRequest(
      'PATCH',
      '/api/profile',
      token: token,
      body: {'name': name, 'university': university},
    );
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final current = await LocalUserSessionStore.instance.read();
    return LocalUserSession(
      name: user['name'] as String?,
      university: user['university'] as String?,
      email: user['email'] as String,
      isSignedIn: true,
      accessToken: token,
      refreshToken: current?.refreshToken,
    );
  }

  Future<List<Map<String, dynamic>>> paymentRequests() async {
    final token = await _token();
    final data = await _jsonRequest(
      'GET',
      '/api/payment-requests',
      token: token,
    );
    return (data['requests'] as List).cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> entitlements() async {
    final token = await _token();
    final data = await _jsonRequest('GET', '/api/entitlements', token: token);
    return (data['entitlements'] as List).cast<Map<String, dynamic>>();
  }

  Future<bool> canAccess({
    required String department,
    required String subject,
    required String contentType,
  }) async {
    final token = await _token();
    final path = Uri(
      path: '/api/entitlements/check',
      queryParameters: {
        'department': department,
        'subject': subject,
        'content_type': contentType,
      },
    ).toString();
    final data = await _jsonRequest('GET', path, token: token);
    return data['allowed'] == true;
  }

  Future<Map<String, dynamic>> submitPayment({
    required int planId,
    required String method,
    required String reference,
    required String idempotencyKey,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final token = await _token();
    final boundary = 'EduEthiopia${Random.secure().nextInt(1 << 32)}';
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25);
    try {
      final req = await client.postUrl(_uri('/api/payment-requests'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      void field(String name, String value) {
        req.write(
          '--$boundary\r\nContent-Disposition: form-data; name="$name"\r\n\r\n$value\r\n',
        );
      }

      field('plan_id', '$planId');
      field('method', method);
      field('reference', reference);
      field('idempotency_key', idempotencyKey);
      final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      req.write(
        '--$boundary\r\nContent-Disposition: form-data; name="receipt"; filename="$safeName"\r\nContent-Type: ${_mime(safeName)}\r\n\r\n',
      );
      req.add(bytes);
      req.write('\r\n--$boundary--\r\n');
      final response = await req.close();
      final text = await response.transform(utf8.decoder).join();
      final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BackendException(_errorMessage(decoded), response.statusCode);
      }
      return Map<String, dynamic>.from(decoded as Map);
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _token() async {
    final session = await LocalUserSessionStore.instance.read();
    final accessToken = session?.accessToken;
    if (accessToken != null && _hasTimeLeft(accessToken)) return accessToken;
    final refreshToken = session?.refreshToken;
    if (session == null || refreshToken == null) {
      throw const BackendException('Sign in again.', 401);
    }
    final data = await _jsonRequest(
      'POST',
      '/api/auth/refresh',
      body: {'refresh_token': refreshToken},
    );
    final token = data['token'] as String?;
    final nextRefreshToken = data['refresh_token'] as String?;
    if (token == null || nextRefreshToken == null) {
      throw const BackendException('Sign in again.', 401);
    }
    await LocalUserSessionStore.instance.write(
      LocalUserSession(
        name: session.name,
        university: session.university,
        email: session.email,
        isSignedIn: true,
        accessToken: token,
        refreshToken: nextRefreshToken,
      ),
    );
    return token;
  }

  bool _hasTimeLeft(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map || payload['exp'] is! num) return false;
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(
        (payload['exp'] as num).toInt() * 1000,
      );
      return expiresAt.isAfter(DateTime.now().add(const Duration(seconds: 60)));
    } on Object {
      return false;
    }
  }

  String _mime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class BackendException implements Exception {
  const BackendException(this.message, this.statusCode);
  final String message;
  final int statusCode;
  @override
  String toString() => message;
}
