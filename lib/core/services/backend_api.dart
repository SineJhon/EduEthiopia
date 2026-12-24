import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'local_user_session_store.dart';

/// Backend base URL can be configured per build with --dart-define.
/// Local development can override the production origin with --dart-define.
class BackendApi {
  BackendApi._();
  static final instance = BackendApi._();
  static const _baseUrl = String.fromEnvironment(
    'EDUETHIOPIA_API_URL',
    defaultValue: 'https://eduethiopia.sinejhon.studio',
  );

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  /// Converts transport and backend failures into student-safe copy. Backend
  /// response messages are deliberately never returned to the UI.
  String authErrorMessage(Object error, {bool isAmharic = false}) {
    if (error is SocketException) {
      final socketDetails = '${error.message} ${error.osError?.message ?? ''}'
          .toLowerCase();
      if (error.osError?.errorCode == 101 ||
          socketDetails.contains('network is unreachable') ||
          socketDetails.contains('no route to host')) {
        return isAmharic
            ? 'መሣሪያዎ አሁን ከአውታረ መረብ ጋር መገናኘት አልቻለም። ግንኙነትዎን ያረጋግጡ እና እንደገና ይሞክሩ።'
            : 'Your device cannot reach a network right now. Check your connection and try again.';
      }
      if (socketDetails.contains('failed host lookup') ||
          socketDetails.contains('name or service not known')) {
        return isAmharic
            ? 'የEdu Ethiopia አገልጋይን ማግኘት አልተቻለም። እባክዎ ከጥቂት ጊዜ በኋላ እንደገና ይሞክሩ።'
            : "We couldn't find Edu Ethiopia's server. Please try again shortly.";
      }
      return isAmharic
          ? 'አሁን ወደ Edu Ethiopia መገናኘት አልቻልንም። እባክዎ ቆይተው እንደገና ይሞክሩ።'
          : "We couldn't reach Edu Ethiopia right now. Please try again later.";
    }
    if (error is TimeoutException) {
      return isAmharic
          ? 'ግንኙነቱ በጣም ረጅም ጊዜ እየወሰደ ነው። እባክዎ እንደገና ይሞክሩ።'
          : 'The connection is taking too long. Please try again.';
    }
    if (error is BackendException) {
      final detail = error.message.toLowerCase();
      final code = error.code;
      if (code == 'same_password') {
        return isAmharic
            ? 'የአሁኑን የይለፍ ቃል እንደገና መጠቀም አይችሉም። እባክዎ የተለየ የይለፍ ቃል ይምረጡ።'
            : 'You cannot reuse your current password. Please choose a different password.';
      }
      if (code == 'weak_password') {
        return isAmharic
            ? 'አዲሱ የይለፍ ቃልዎ መስፈርቶቹን አያሟላም። ቢያንስ 8 ቁምፊዎች፣ 1 ፊደል፣ 1 ቁጥር እና 1 ልዩ ምልክት ይጠቀሙ።'
            : 'Your new password does not meet the requirements. Use 8 to 128 characters with a letter, a number, and a special character.';
      }
      if (code == 'recovery_token_expired') {
        return isAmharic
            ? 'ይህ የይለፍ ቃል ማስመለሻ አገናኝ ጊዜው አልፎበታል። አዲስ የማስመለሻ ኢሜይል ይጠይቁ።'
            : 'This recovery link has expired. Request a new password reset email.';
      }
      if (code == 'recovery_token_already_used') {
        return isAmharic
            ? 'ይህ የይለፍ ቃል ማስመለሻ አገናኝ ቀድሞውኑ ጥቅም ላይ ውሏል። አሁንም የይለፍ ቃልዎን መቀየር ከፈለጉ አዲስ አገናኝ ይጠይቁ።'
            : 'This recovery link has already been used. Request a new password reset email if you still need to change your password.';
      }
      if (code == 'missing_recovery_session' ||
          code == 'invalid_recovery_session' ||
          code == 'invalid_recovery_amr') {
        return isAmharic
            ? 'የማስመለሻ ክፍለ ጊዜዎ ጎድሏል ወይም ጊዜው አልፎበታል። አዲስ የማስመለሻ ኢሜይል ጠይቀው በዚህ መሣሪያ ላይ ይክፈቱ።'
            : 'Your recovery session is missing or invalid. Request a new password reset email and open its link on this device.';
      }
      if (code == 'recovery_token_expired_or_used' ||
          code == 'invalid_recovery_token' ||
          code == 'malformed_recovery_token' ||
          code == 'wrong_otp_type' ||
          code == 'invalid_recovery' ||
          detail.contains('recovery link') ||
          detail.contains('recovery session')) {
        return isAmharic
            ? 'ይህ የማስመለሻ አገናኝ ልክ ያልሆነ ወይም ጊዜው ያለፈበት ነው። አዲስ የይለፍ ቃል ማስመለሻ ኢሜይል ጠይቀው አገናኙን በዚህ መሣሪያ ላይ ይክፈቱ።'
            : 'This recovery link is invalid or expired. Request a new password reset email and open its link on this device.';
      }
      if (code == 'supabase_config_mismatch' || code == 'unavailable') {
        return isAmharic
            ? 'አገልጋዩ ለጊዜው አይገኝም። እባክዎ ቆይተው እንደገና ይሞክሩ።'
            : 'The server is temporarily unavailable. Please try again later.';
      }
      if (error.statusCode == 429 ||
          code == 'rate_limited' ||
          detail.contains('rate limit') ||
          detail.contains('too many')) {
        return isAmharic
            ? 'በጣም ብዙ ሙከራዎች ተደርገዋል። እባክዎ ከመሞከርዎ በፊት ትንሽ ይጠብቁ።'
            : 'Too many attempts. Please wait a little before trying again.';
      }
      if (detail.contains('confirm') ||
          detail.contains('verify') ||
          detail.contains('not confirmed')) {
        return isAmharic
            ? 'ከመግባትዎ በፊት እባክዎ ኢሜይልዎን ያረጋግጡ። Inboxዎን ይመልከቱ።'
            : 'Please verify your email before signing in. Check your inbox.';
      }
      if (detail.contains('already registered') ||
          detail.contains('already exists')) {
        return isAmharic
            ? 'ይህን ኢሜይል የሚጠቀም መለያ ሊኖር ይችላል። መግባት ወይም የይለፍ ቃል ማስመለስን ይሞክሩ።'
            : 'An account may already use this email. Try signing in or resetting your password.';
      }
      if (detail.contains(
        'email address changes are temporarily unavailable',
      )) {
        return isAmharic
            ? 'ደህንነቱ የተጠበቀ የኢሜይል ማስተካከያ አሁን አይገኝም። ወደ አሁኑ አድራሻዎ እንደገና ይላኩ ወይም በድረ-ገጹ በኩል ድጋፍ ያግኙ።'
            : 'Secure email correction is unavailable right now. Resend to your current address or contact Edu Ethiopia support through the website.';
      }
      if (detail.contains('invalid email')) {
        return isAmharic
            ? 'ትክክለኛ የኢሜይል አድራሻ ያስገቡና እንደገና ይሞክሩ።'
            : 'Enter a valid email address and try again.';
      }
      if (error.statusCode == 401) {
        return isAmharic
            ? 'ኢሜይሉ ወይም የይለፍ ቃሉ ትክክል አይደለም። መለያ ከሌለዎት እባክዎ ይመዝገቡ።'
            : 'The email or password is incorrect. If you do not have an account yet, please sign up.';
      }
      if (error.statusCode == 403 && code == 'forbidden') {
        return isAmharic
            ? 'በዚህ መተግበሪያ ውስጥ የይለፍ ቃል ማስመለስ የሚገኘው ለተማሪ መለያዎች ብቻ ነው።'
            : 'Password recovery in this app is only available for student accounts.';
      }
      if (error.statusCode == 400 || error.statusCode == 403) {
        return isAmharic
            ? 'እባክዎ ዝርዝሮችዎን አረጋግጠው እንደገና ይሞክሩ።'
            : 'Please check your details and try again.';
      }
      if (error.statusCode >= 500) {
        return isAmharic
            ? 'አሁን ወደ Edu Ethiopia መገናኘት አልቻልንም። እባክዎ ቆይተው እንደገና ይሞክሩ።'
            : "We couldn't connect to Edu Ethiopia right now. Please try again later.";
      }
    }
    if (error is HttpException || error is OSError) {
      return isAmharic
          ? 'አሁን ወደ Edu Ethiopia መገናኘት አልቻልንም። እባክዎ ቆይተው እንደገና ይሞክሩ።'
          : "We couldn't connect to Edu Ethiopia right now. Please try again later.";
    }
    return isAmharic
        ? 'ያልተጠበቀ ስህተት ተከስቷል። እባክዎ እንደገና ይሞክሩ።'
        : 'Something went wrong. Please try again.';
  }

  String? _errorCode(Object? decoded) {
    if (decoded is Map && decoded['error'] is Map) {
      final code = (decoded['error'] as Map)['code'];
      if (code is String && code.isNotEmpty) return code;
    }
    return null;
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
    final decoded = await _jsonRequestRaw(
      method,
      path,
      body: body,
      token: token,
    );
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw const FormatException('The server returned an unexpected response.');
  }

  Future<Object?> _jsonRequestRaw(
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
        final code = _errorCode(decoded);
        if (kDebugMode) {
          debugPrint(
            'Backend $method $path returned HTTP ${response.statusCode}${code == null ? '' : ' ($code)'}.',
          );
        }
        throw BackendException(
          _errorMessage(decoded),
          response.statusCode,
          code: code,
        );
      }
      return decoded;
    } on SocketException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Backend $method $path socket failure; OS code ${error.osError?.errorCode ?? 'unknown'}.',
        );
      }
      rethrow;
    } on TimeoutException {
      if (kDebugMode) debugPrint('Backend $method $path timed out.');
      rethrow;
    } on FormatException {
      if (kDebugMode) {
        debugPrint('Backend $method $path returned invalid JSON.');
      }
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  Future<List<String>> getUniversities() async {
    Object? values = await _jsonRequestRaw('GET', '/api/universities');
    for (var depth = 0; depth < 3 && values is Map; depth++) {
      final envelope = values;
      Object? nested;
      for (final key in const ['universities', 'data', 'results', 'items']) {
        if (envelope.containsKey(key)) {
          nested = envelope[key];
          break;
        }
      }
      if (nested == null) break;
      values = nested;
    }
    if (values is! List) {
      if (kDebugMode) {
        debugPrint(
          'University endpoint returned ${values.runtimeType}, expected a list.',
        );
      }
      throw const FormatException(
        'The university response has an unexpected format.',
      );
    }
    final names = <String>[];
    for (final item in values) {
      String? name;
      if (item is String) {
        name = item;
      } else if (item is Map) {
        for (final key in const [
          'name',
          'university_name',
          'university',
          'display_name',
        ]) {
          final candidate = item[key];
          if (candidate is String && candidate.trim().isNotEmpty) {
            name = candidate;
            break;
          }
        }
      }
      final trimmed = name?.trim();
      if (trimmed != null && trimmed.isNotEmpty) names.add(trimmed);
    }
    return names;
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

  Future<String> verifyPasswordReset(String tokenHash) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/password-reset/verify',
      body: {'token_hash': tokenHash, 'type': 'recovery'},
    );
    final recoveryAccessToken = data['recovery_access_token'];
    if (recoveryAccessToken is! String || recoveryAccessToken.isEmpty) {
      throw const FormatException('The recovery session is invalid.');
    }
    return recoveryAccessToken;
  }

  Future<String> completePasswordReset(
    String recoveryAccessToken,
    String password,
  ) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/password-reset/complete',
      body: {
        'recovery_access_token': recoveryAccessToken,
        'password': password,
      },
    );
    return data['message'] as String? ??
        'Password updated. Sign in with the new password.';
  }

  Future<SignupResult> signUp({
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
    return SignupResult(
      requiresConfirmation: data['requires_confirmation'] == true,
      verificationEmailRequested: data['verification_email_requested'] == true,
    );
  }

  Future<void> resendSignupVerification(String email) async {
    await _jsonRequest(
      'POST',
      '/api/auth/email-confirm/resend',
      body: {'email': email.trim()},
    );
  }

  Future<SignupResult> changePendingSignupEmail({
    required String currentEmail,
    required String newEmail,
    required String password,
  }) async {
    final data = await _jsonRequest(
      'POST',
      '/api/auth/email-confirm/change',
      body: {
        'current_email': currentEmail.trim(),
        'new_email': newEmail.trim(),
        'password': password,
      },
    );
    return SignupResult(
      requiresConfirmation: true,
      verificationEmailRequested: data['verification_email_requested'] == true,
    );
  }

  LocalUserSession _session(Map<String, dynamic> data) {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    if (user['role'] != 'student') {
      throw const BackendException(
        'Student access is required in the EduEthiopia app.',
        403,
        code: 'forbidden',
      );
    }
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
    if (user['role'] != 'student') {
      await LocalUserSessionStore.instance.signOut();
      throw const BackendException(
        'Student access is required in the EduEthiopia app.',
        403,
        code: 'forbidden',
      );
    }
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

  Future<List<Map<String, dynamic>>> publishedContent() async {
    final token = await _token();
    final data = await _jsonRequest('GET', '/api/content?page=1', token: token);
    return (data['items'] as List).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).where((item) => item['mime_type'] == 'application/pdf' && item['file_id'] is String).toList();
  }

  Future<File> downloadPublishedContent(Map<String, dynamic> item) async {
    final token = await _token();
    final fileId = item['file_id'] as String;
    final signed = await _jsonRequest('GET', '/api/content/files/$fileId', token: token);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(Uri.parse(signed['url'] as String));
      final response = await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw const HttpException('Download failed');
      final bytes = await response.fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk)).timeout(const Duration(seconds: 60));
      final directory = await getApplicationSupportDirectory();
      final safeId = fileId.replaceAll(RegExp(r'[^a-zA-Z0-9-]'), '');
      final file = File('${directory.path}${Platform.pathSeparator}remote_content_$safeId.pdf');
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } finally { client.close(force: true); }
  }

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
        throw BackendException(
          _errorMessage(decoded),
          response.statusCode,
          code: _errorCode(decoded),
        );
      }
      return Map<String, dynamic>.from(decoded as Map);
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> resubmitPayment({
    required String requestId,
    required String reference,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final token = await _token();
    final boundary = 'EduEthiopia${Random.secure().nextInt(1 << 32)}';
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 25);
    try {
      final request = await client.postUrl(
        _uri('/api/payment-requests/$requestId/resubmit'),
      );
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'multipart/form-data; boundary=$boundary',
      );
      request.write(
        '--$boundary\r\nContent-Disposition: form-data; name="reference"\r\n\r\n${reference.trim()}\r\n',
      );
      final safeName = fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      request.write(
        '--$boundary\r\nContent-Disposition: form-data; name="receipt"; filename="$safeName"\r\nContent-Type: ${_mime(safeName)}\r\n\r\n',
      );
      request.add(bytes);
      request.write('\r\n--$boundary--\r\n');
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      final decoded = text.isEmpty ? <String, dynamic>{} : jsonDecode(text);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw BackendException(
          _errorMessage(decoded),
          response.statusCode,
          code: _errorCode(decoded),
        );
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
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class SignupResult {
  const SignupResult({
    required this.requiresConfirmation,
    required this.verificationEmailRequested,
  });

  final bool requiresConfirmation;
  final bool verificationEmailRequested;
}

class BackendException implements Exception {
  const BackendException(this.message, this.statusCode, {this.code});
  final String message;
  final int statusCode;
  final String? code;
  @override
  String toString() => message;
}
