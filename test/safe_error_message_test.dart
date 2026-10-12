import 'package:apni_dairy/core/errors/safe_error_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafeErrorMessage', () {
    test('does not expose an unexpected internal error', () {
      const fallback = 'The operation could not be completed.';
      final message = SafeErrorMessage.admin(
        Exception('postgresql://private-host:5432 raw internal failure'),
        fallback: fallback,
      );

      expect(message, fallback);
      expect(message, isNot(contains('private-host')));
    });

    test('preserves allowlisted local validation feedback', () {
      final message = SafeErrorMessage.admin(
        const FormatException('Image must be 5 MB or smaller.'),
        fallback: 'Upload failed.',
      );

      expect(message, 'Image must be 5 MB or smaller.');
    });

    test('does not expose an unrecognized validation message', () {
      const fallback = 'Upload failed.';
      final message = SafeErrorMessage.admin(
        const FormatException('Unexpected parser details'),
        fallback: fallback,
      );

      expect(message, fallback);
    });
  });
}
