import 'package:flutter_test/flutter_test.dart';
import 'package:assignment/parsers/card_parser.dart';

void main() {
  group('parseCard — card number extraction', () {
    test('extracts a 16-digit card number in 4-4-4-4 format', () {
      const text = 'JOHN DOE\n4111 1111 1111 1111\n12/26\nVALID THRU';
      final result = parseCard(text);
      expect(result.cardNumber, equals('4111111111111111'));
      expect(result.isValid, isTrue);
    });

    test('extracts a card number separated by dashes', () {
      const text = '4111-1111-1111-1111\n09/27';
      final result = parseCard(text);
      expect(result.cardNumber, equals('4111111111111111'));
    });

    test('extracts a continuous 16-digit number (no separators)', () {
      const text = 'VALID THRU 06/25\n4532015112830366';
      final result = parseCard(text);
      expect(result.cardNumber, equals('4532015112830366'));
    });

    test('corrects OCR O→0 and I→1 misreads in card number', () {
      // "4lll llll llll lll1" should normalise to "4111111111111111"
      const text = '4lll llll llll lll1\n12/25';
      final result = parseCard(text);
      expect(result.cardNumber, equals('4111111111111111'));
    });

    test('ignores invalid card numbers (fails Luhn)', () {
      const text = '1234567890123456\n12/25';
      final result = parseCard(text);
      expect(result.cardNumber, isNull);
      expect(result.isValid, isFalse);
    });

    test('returns null card number when no valid number present', () {
      const text = 'Hello World\nNo card here';
      final result = parseCard(text);
      expect(result.cardNumber, isNull);
    });
  });

  group('parseCard — expiry date extraction', () {
    test('extracts MM/YY format', () {
      const text = '4111 1111 1111 1111\n12/26';
      final result = parseCard(text);
      expect(result.expiryDate, equals('12/26'));
    });

    test('extracts MM-YY format', () {
      const text = '4111 1111 1111 1111\nEXP 08-27';
      final result = parseCard(text);
      expect(result.expiryDate, equals('08-27'));
    });

    test('extracts expiry from a VALID THRU line', () {
      const text = '4111 1111 1111 1111\nVALID THRU 03/28';
      final result = parseCard(text);
      expect(result.expiryDate, equals('03/28'));
    });

    test('does not extract invalid month like 13/', () {
      const text = '4111 1111 1111 1111\n13/26';
      final result = parseCard(text);
      expect(result.expiryDate, isNull);
    });
  });

  group('parseCard — cardholder name extraction', () {
    test('extracts a two-word uppercase name', () {
      const text = '4111 1111 1111 1111\n12/26\nJOHN DOE';
      final result = parseCard(text);
      expect(result.cardHolderName, isNotNull);
      expect(result.cardHolderName!.toUpperCase(), contains('JOHN'));
    });

    test('does not return card network names as cardholder', () {
      const text = '4111 1111 1111 1111\n12/26\nVISA CREDIT CARD';
      final result = parseCard(text);
      expect(result.cardHolderName, isNull);
    });

    test('does not return bank brand + single letter (e.g. AXIS B) as cardholder', () {
      // "AXIS" is a bank brand; "B" is a single char — both should be rejected
      const text = 'AXIS B\n5334 6700 4231 4415\n01/29\nOMPRAKASH HARSH';
      final result = parseCard(text);
      expect(result.cardHolderName, isNotNull);
      expect(result.cardHolderName!.toUpperCase(), contains('OMPRAKASH'));
    });

    test('extracts name from line after CARDHOLDER label', () {
      const text = '4111 1111 1111 1111\nCARDHOLDER NAME\nJANE SMITH\n12/27';
      final result = parseCard(text);
      expect(result.cardHolderName, isNotNull);
      expect(result.cardHolderName!.toUpperCase(), contains('JANE'));
    });
  });

  group('parseCard — full card text', () {
    test('parses a realistic card OCR output correctly', () {
      const text = '''
HDFC BANK
4532 0151 1283 0366
JOHN KUMAR
VALID THRU 11/27
VISA
''';
      final result = parseCard(text);
      expect(result.cardNumber, equals('4532015112830366'));
      expect(result.isValid, isTrue);
      expect(result.expiryDate, isNotNull);
    });
  });
}
