import 'package:flutter_test/flutter_test.dart';
import 'package:assignment/parsers/passbook_parser.dart';

void main() {
  group('parsePassbook — IFSC extraction', () {
    test('extracts a valid IFSC code', () {
      const text = 'Account Details\nIFSC: SBIN0001234\nBranch: Delhi';
      final result = parsePassbook(text);
      expect(result.ifscCode, equals('SBIN0001234'));
    });

    test('extracts IFSC code in lowercase input', () {
      const text = 'ifsc sbin0001234 branch mumbai';
      final result = parsePassbook(text);
      expect(result.ifscCode, equals('SBIN0001234'));
    });

    test('extracts HDFC IFSC code', () {
      const text = 'IFSC Code: HDFC0000123';
      final result = parsePassbook(text);
      expect(result.ifscCode, equals('HDFC0000123'));
    });

    test('does not extract a malformed IFSC (wrong middle character)', () {
      // IFSC must have '0' at position 5, not 'A'
      const text = 'IFSC: SBINX001234';
      final result = parsePassbook(text);
      expect(result.ifscCode, isNull);
    });

    test('handles OCR misreading position-5 zero as letter O', () {
      // OCR commonly outputs 'O' instead of '0' for the 5th char
      const text = 'IFSC Code: UBINO539325';
      final result = parsePassbook(text);
      expect(result.ifscCode, equals('UBIN0539325'));
    });

    test('returns null when no IFSC is present', () {
      const text = 'Name: Ravi Kumar\nAccount: 123456789012';
      final result = parsePassbook(text);
      expect(result.ifscCode, isNull);
    });
  });

  group('parsePassbook — account number extraction', () {
    test('extracts account number near A/c keyword', () {
      const text = 'A/c No: 123456789012\nIFSC: SBIN0001234';
      final result = parsePassbook(text);
      expect(result.accountNumber, equals('123456789012'));
    });

    test('extracts account number near Account keyword', () {
      const text = 'Account Number\n98765432101234';
      final result = parsePassbook(text);
      expect(result.accountNumber, equals('98765432101234'));
    });

    test('skips 10-digit mobile numbers', () {
      const text = 'Mobile: 9876543210\nA/c: 12345678901';
      final result = parsePassbook(text);
      expect(result.accountNumber, equals('12345678901'));
    });

    test('returns null when page has no account-related keywords', () {
      // Page only shows personal details (Name, IFSC, Address) — no A/c label
      const text = 'Name: SONI KUMARI\nIFSC Code: IDIB000N132\nPin Code: 845424';
      final result = parsePassbook(text);
      expect(result.accountNumber, isNull);
    });

    test('handles 11-digit account numbers', () {
      const text = 'A/c No. 12345678901\nIFSC: ICIC0001234';
      final result = parsePassbook(text);
      expect(result.accountNumber, equals('12345678901'));
    });
  });

  group('parsePassbook — account holder name extraction', () {
    test('extracts name from Name: label', () {
      const text = 'Name: Ravi Kumar\nA/c: 123456789012';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNotNull);
      expect(result.accountHolderName!.toLowerCase(), contains('ravi'));
    });

    test('extracts name from Account Holder: label', () {
      const text = 'Account Holder: Priya Sharma\nIFSC: HDFC0000123';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNotNull);
      expect(result.accountHolderName!.toLowerCase(), contains('priya'));
    });

    test('does not return bank/branch labels as a name', () {
      const text = 'STATE BANK OF INDIA\nBRANCH DELHI\nA/c: 12345678901';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNull);
    });

    test('does not return label words like CSP Location as a name', () {
      // "LOCATION" is in the exclude list — must be filtered out
      const text = 'CSP Location\nKESARIYA\nUID Number\n7840461090456';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNull);
    });
  });

  group('parsePassbook — account holder name extraction (split fields)', () {
    test('combines First Name and Last Name fields', () {
      const text = 'First Name : DEEPAK\nLast Name : KUMAR\nA/c: 20123456789';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNotNull);
      expect(result.accountHolderName!.toLowerCase(), contains('deepak'));
      expect(result.accountHolderName!.toLowerCase(), contains('kumar'));
    });

    test('combines First Name and Middle Name when Last Name is absent', () {
      const text = 'First Name :\nDEEPAK\nMiddle Name :\nKUMAR\nLast Name :';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNotNull);
      expect(result.accountHolderName!.toLowerCase(), contains('deepak'));
    });

    test('does not return address lines as name', () {
      const text = 'DIST - EAST CHAMPARAN\nVILLAGE DHEKAHA\nA/c: 237712120000280';
      final result = parsePassbook(text);
      expect(result.accountHolderName, isNull);
    });
  });

  group('parsePassbook — full passbook text', () {
    test('parses a realistic passbook OCR output (single name field)', () {
      const text = '''
STATE BANK OF INDIA
Account Holder: Amit Singh
A/c No: 20123456789
IFSC Code: SBIN0001234
Branch: Connaught Place, New Delhi
''';
      final result = parsePassbook(text);
      expect(result.ifscCode, equals('SBIN0001234'));
      expect(result.accountNumber, equals('20123456789'));
      expect(result.accountHolderName, isNotNull);
      expect(result.hasData, isTrue);
    });

    test('parses Union Bank style passbook with split name fields and OCR O→0', () {
      const text = '''
Union Bank of India
Account Number : 237712120000280
IFSC Code: UBINO539325
First Name : DEEPAK
Middle Name : KUMAR
Last Name :
S/O - BHUSHAN MAHTO
AT - DHEKAHA PO+KESARIYA
DIST - EAST CHAMPARAN
845424
''';
      final result = parsePassbook(text);
      expect(result.accountNumber, equals('237712120000280'));
      expect(result.ifscCode, equals('UBIN0539325'));
      expect(result.accountHolderName, isNotNull);
      expect(result.accountHolderName!.toLowerCase(), contains('deepak'));
    });
  });
}
