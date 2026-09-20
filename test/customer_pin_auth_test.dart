import 'package:apni_dairy/features/auth/data/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('customer mobile identity', () {
    test('normalizes supported Indian mobile formats', () {
      expect(
        AuthRepository.normalizeIndianMobile('98765 43210'),
        '+919876543210',
      );
      expect(
        AuthRepository.normalizeIndianMobile('+91-9876543210'),
        '+919876543210',
      );
      expect(
        AuthRepository.normalizeIndianMobile('09876543210'),
        '+919876543210',
      );
    });

    test('rejects non-mobile and malformed Indian numbers', () {
      expect(
        () => AuthRepository.normalizeIndianMobile('12345'),
        throwsFormatException,
      );
      expect(
        () => AuthRepository.normalizeIndianMobile('5876543210'),
        throwsFormatException,
      );
      expect(
        () => AuthRepository.normalizeIndianMobile('98765432100'),
        throwsFormatException,
      );
    });

    test('formats normalized numbers for display without exposing identity data', () {
      expect(
        AuthRepository.readableIndianMobile('+919876543210'),
        '98765 43210',
      );
    });
  });
}
