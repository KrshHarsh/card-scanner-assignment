import 'package:flutter_test/flutter_test.dart';
import 'package:assignment/parsers/luhn_validator.dart';

void main() {
  group('isValidCard — Luhn algorithm', () {
    test('returns true for a valid 16-digit Visa number', () {
      // 4111111111111111 is the canonical Visa test number
      expect(isValidCard('4111111111111111'), isTrue);
    });

    test('returns true for a valid Visa number with spaces', () {
      expect(isValidCard('4111 1111 1111 1111'), isTrue);
    });

    test('returns true for another valid Visa number', () {
      expect(isValidCard('4532015112830366'), isTrue);
    });

    test('returns true for a valid Mastercard number', () {
      expect(isValidCard('5425233430109903'), isTrue);
    });

    test('returns false when a single digit is changed (breaks checksum)', () {
      // Last digit changed from 1 to 2 — checksum no longer valid
      expect(isValidCard('4111111111111112'), isFalse);
    });

    test('returns false for a sequential number that fails Luhn', () {
      expect(isValidCard('1234567890123456'), isFalse);
    });

    test('returns false for a number shorter than 13 digits', () {
      expect(isValidCard('411111'), isFalse);
    });

    test('returns false for a number longer than 19 digits', () {
      expect(isValidCard('41111111111111111111'), isFalse);
    });

    test('returns false for an empty string', () {
      expect(isValidCard(''), isFalse);
    });

    test('handles dashes as separators', () {
      expect(isValidCard('4111-1111-1111-1111'), isTrue);
    });
  });
}
