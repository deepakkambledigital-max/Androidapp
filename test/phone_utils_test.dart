import 'package:flutter_test/flutter_test.dart';
import 'package:rohit_property/core/utils/phone_utils.dart';

void main() {
  group('phone validation', () {
    test('accepts valid Indian mobile numbers', () {
      expect(validationErrorForPhone('+91', '9876543210'), isNull);
      expect(validationErrorForPhone('+91', '8390439957'), isNull);
      expect(isValidIndianMobile('6123456789'), isTrue);
    });

    test('rejects wrong length and starting digit', () {
      expect(validationErrorForPhone('+91', ''), isNotNull);
      expect(validationErrorForPhone('+91', '98765'), isNotNull);
      expect(validationErrorForPhone('+91', '5876543210'), isNotNull);
      expect(isValidIndianMobile('1234567890'), isFalse);
    });

    test('supports international numbers up to 15 digits', () {
      expect(validationErrorForPhone('+971', '501234567'), isNull);
      expect(validationErrorForPhone('+1', '123'), isNotNull);
    });

    test('builds E.164 and strips trunk zero', () {
      expect(toE164('+91', '98765 43210'), '+919876543210');
      expect(toE164('+91', '09876543210'), '+919876543210');
      expect(cleanNationalNumber('098765 43210'), '9876543210');
    });
  });

  test('owner number check is exact', () {
    expect(isOwnerNumber('+918390439957'), isTrue);
    expect(isOwnerNumber('+919876543210'), isFalse);
    expect(isOwnerNumber(null), isFalse);
  });

  test('national part', () {
    expect(nationalPart('+919876543210'), '9876543210');
    expect(nationalPart(null), '');
  });
}
