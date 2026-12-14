enum RecoveryLinkFailureReason {
  authError,
  wrongType,
  missingToken,
  malformedToken,
}

/// Parses only a native student recovery callback.
///
/// The email template sends the one-time Supabase token hash directly to this
/// URI. It is consumed once by the server's `verifyOtp(type: recovery)` call;
/// it is never treated as an access token or stored in the normal session.
class RecoveryLink {
  const RecoveryLink._({this.tokenHash, this.failureReason});

  final String? tokenHash;
  final RecoveryLinkFailureReason? failureReason;

  String? get fingerprint => tokenHash;

  static RecoveryLink? parse(Uri uri) {
    if (uri.scheme != 'com.example.eduethiopia' ||
        uri.host != 'auth' ||
        uri.path != '/recovery') {
      return null;
    }

    final query = uri.queryParameters;
    final tokenHash = query['token_hash'];
    final type = query['type'];
    final hasError =
        query.containsKey('error') || query.containsKey('error_code');
    if (hasError) {
      return const RecoveryLink._(
        failureReason: RecoveryLinkFailureReason.authError,
      );
    }
    if (type != 'recovery') {
      return const RecoveryLink._(
        failureReason: RecoveryLinkFailureReason.wrongType,
      );
    }
    if (tokenHash == null || tokenHash.isEmpty) {
      return const RecoveryLink._(
        failureReason: RecoveryLinkFailureReason.missingToken,
      );
    }
    if (tokenHash.length < 20 ||
        tokenHash.length > 2048 ||
        RegExp(r'\s').hasMatch(tokenHash)) {
      return const RecoveryLink._(
        failureReason: RecoveryLinkFailureReason.malformedToken,
      );
    }
    return RecoveryLink._(tokenHash: tokenHash);
  }
}

/// Deduplicates identical recovery deep-link callbacks (e.g., cold-start
/// getInitialLink + uriLinkStream firing for the same link) so a one-time
/// token hash is never submitted twice concurrently.
class RecoveryLinkDeduplicator {
  String? _lastFingerprint;

  bool shouldProcess(String fingerprint) {
    if (_lastFingerprint == fingerprint) return false;
    _lastFingerprint = fingerprint;
    return true;
  }

  void reset() {
    _lastFingerprint = null;
  }
}
