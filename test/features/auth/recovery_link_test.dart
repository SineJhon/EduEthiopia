import 'package:eduethiopia/core/services/backend_api.dart';
import 'package:eduethiopia/features/auth/recovery_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecoveryLink.parse', () {
    test('reads a recovery token hash from the Android callback query', () {
      final tokenHash = 'h' * 48;
      final uri = Uri.parse(
        'com.example.eduethiopia://auth/recovery'
        '?token_hash=$tokenHash&type=recovery',
      );

      final link = RecoveryLink.parse(uri);

      expect(link?.tokenHash, tokenHash);
      expect(link?.fingerprint, tokenHash);
    });

    test('rejects an implicit session or PKCE code callback', () {
      final implicit = Uri.parse(
        'com.example.eduethiopia://auth/recovery'
        '#access_token=${'a' * 60}&type=recovery',
      );
      final pkce = Uri.parse(
        'com.example.eduethiopia://auth/recovery?code=${'c' * 48}',
      );

      expect(RecoveryLink.parse(implicit)?.fingerprint, isNull);
      expect(RecoveryLink.parse(pkce)?.fingerprint, isNull);
    });

    test('does not treat the Supabase verify URL token as a callback', () {
      final uri = Uri.parse(
        'https://fqlzpnxqbubeztkiphkd.supabase.co/auth/v1/verify'
        '?token=${'t' * 48}&type=recovery'
        '&redirect_to=com.example.eduethiopia%3A%2F%2Fauth%2Frecovery',
      );

      expect(RecoveryLink.parse(uri), isNull);
    });

    test('rejects wrong purpose, missing/oversized/whitespace hash, and Auth errors with safe reason codes', () {
      final tokenHash = 'h' * 48;

      final wrongType = RecoveryLink.parse(
        Uri.parse(
          'com.example.eduethiopia://auth/recovery'
          '?token_hash=$tokenHash&type=email',
        ),
      );
      expect(wrongType?.fingerprint, isNull);
      expect(wrongType?.failureReason, RecoveryLinkFailureReason.wrongType);

      final missingToken = RecoveryLink.parse(
        Uri.parse('com.example.eduethiopia://auth/recovery?type=recovery'),
      );
      expect(missingToken?.fingerprint, isNull);
      expect(
        missingToken?.failureReason,
        RecoveryLinkFailureReason.missingToken,
      );

      final authError = RecoveryLink.parse(
        Uri.parse(
          'com.example.eduethiopia://auth/recovery'
          '?token_hash=$tokenHash&type=recovery&error=access_denied',
        ),
      );
      expect(authError?.fingerprint, isNull);
      expect(authError?.failureReason, RecoveryLinkFailureReason.authError);

      final oversized = RecoveryLink.parse(
        Uri.parse(
          'com.example.eduethiopia://auth/recovery'
          '?token_hash=${'h' * 2049}&type=recovery',
        ),
      );
      expect(oversized?.fingerprint, isNull);
      expect(
        oversized?.failureReason,
        RecoveryLinkFailureReason.malformedToken,
      );

      final whitespace = RecoveryLink.parse(
        Uri.parse(
          'com.example.eduethiopia://auth/recovery'
          '?token_hash=${'h' * 20}%20${'h' * 20}&type=recovery',
        ),
      );
      expect(whitespace?.fingerprint, isNull);
      expect(
        whitespace?.failureReason,
        RecoveryLinkFailureReason.malformedToken,
      );
    });
  });

  group('RecoveryLinkDeduplicator', () {
    test('drops duplicate callbacks for the same link and allows retry after reset', () {
      final deduplicator = RecoveryLinkDeduplicator();
      expect(deduplicator.shouldProcess('token-1'), isTrue);
      expect(deduplicator.shouldProcess('token-1'), isFalse);
      expect(deduplicator.shouldProcess('token-2'), isTrue);

      deduplicator.reset();
      expect(deduplicator.shouldProcess('token-2'), isTrue);
    });
  });

  group('BackendApi.authErrorMessage', () {
    test('maps recovery failure codes to safe English and Amharic copy', () {
      for (final code in const [
        'recovery_token_expired_or_used',
        'invalid_recovery_token',
        'malformed_recovery_token',
        'wrong_otp_type',
      ]) {
        expect(
          BackendApi.instance.authErrorMessage(
            BackendException('internal detail', 400, code: code),
          ),
          contains('invalid or expired'),
        );
        expect(
          BackendApi.instance.authErrorMessage(
            BackendException('internal detail', 400, code: code),
            isAmharic: true,
          ),
          contains('ልክ ያልሆነ'),
        );
      }

      expect(
        BackendApi.instance.authErrorMessage(
          const BackendException('same', 400, code: 'same_password'),
        ),
        'You cannot reuse your current password. Please choose a different password.',
      );
      expect(
        BackendApi.instance.authErrorMessage(
          const BackendException('same', 400, code: 'same_password'),
          isAmharic: true,
        ),
        'የአሁኑን የይለፍ ቃል እንደገና መጠቀም አይችሉም። እባክዎ የተለየ የይለፍ ቃል ይምረጡ።',
      );
      expect(
        BackendApi.instance.authErrorMessage(
          const BackendException('expired', 400, code: 'recovery_token_expired'),
        ),
        contains('expired'),
      );
      expect(
        BackendApi.instance.authErrorMessage(
          const BackendException(
            'used',
            400,
            code: 'recovery_token_already_used',
          ),
        ),
        contains('already been used'),
      );
      expect(
        BackendApi.instance.authErrorMessage(
          const BackendException('forbidden', 403, code: 'forbidden'),
        ),
        contains('student accounts'),
      );
    });
  });
}
