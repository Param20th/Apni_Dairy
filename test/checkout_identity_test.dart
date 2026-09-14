import 'package:apni_dairy/features/orders/data/checkout_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('lightweight checkout identity', () {
    test('normalizes common Indian mobile formats', () {
      expect(
        CheckoutRepository.normalizeIndianMobile('98765 43210'),
        '+919876543210',
      );
      expect(
        CheckoutRepository.normalizeIndianMobile('+91-9876543210'),
        '+919876543210',
      );
      expect(
        CheckoutRepository.normalizeIndianMobile('09876543210'),
        '+919876543210',
      );
    });

    test('rejects invalid Indian mobile numbers', () {
      expect(
        () => CheckoutRepository.normalizeIndianMobile('12345'),
        throwsFormatException,
      );
      expect(
        () => CheckoutRepository.normalizeIndianMobile('5876543210'),
        throwsFormatException,
      );
    });
  });
}
