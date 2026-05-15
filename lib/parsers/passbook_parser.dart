import 'dart:math';
import '../models/bank_details.dart';

BankDetails parsePassbook(String rawText) {
  final ifscCode = _extractIFSC(rawText);
  final accountNumber = _extractAccountNumber(rawText, ifscCode);
  final accountHolderName = _extractAccountHolderName(rawText);

  return BankDetails(
    accountHolderName: accountHolderName,
    accountNumber: accountNumber,
    ifscCode: ifscCode,
  );
}

// IFSC: 4 letters + '0' (position 5) + 6 alphanumeric = 11 chars.
// OCR frequently misreads the mandatory '0' at position 5 as the letter 'O'.
String? _extractIFSC(String rawText) {
  final pattern = RegExp(r'\b[A-Z]{4}[O0][A-Z0-9]{6}\b');
  final match = pattern.firstMatch(rawText.toUpperCase());
  if (match == null) return null;
  final raw = match.group(0)!;
  return '${raw.substring(0, 4)}0${raw.substring(5)}';
}

// Only extract an account number if account-related keywords appear on this page.
// Without a keyword anchor, the fallback is too likely to grab unrelated numbers
// (PIN codes, UID numbers, CSP identifiers, page numbers, etc.).
String? _extractAccountNumber(String rawText, String? ifscCode) {
  final lines = rawText.split('\n');
  final accountKeywords = RegExp(
    r'a[/\.]?c|acc(ount)?|a[/\.]?c\s*no|acct',
    caseSensitive: false,
  );

  bool hasAccountKeyword = false;

  for (int i = 0; i < lines.length; i++) {
    if (!accountKeywords.hasMatch(lines[i])) continue;
    hasAccountKeyword = true;
    for (int j = i; j <= min(i + 2, lines.length - 1); j++) {
      final candidate = _findAccountNumberInLine(lines[j], ifscCode);
      if (candidate != null) return candidate;
    }
  }

  // Fallback scan only makes sense if an account keyword appeared somewhere.
  if (!hasAccountKeyword) return null;

  for (final line in lines) {
    final candidate = _findAccountNumberInLine(line, ifscCode);
    if (candidate != null) return candidate;
  }

  return null;
}

String? _findAccountNumberInLine(String line, String? ifscCode) {
  final upper = line.toUpperCase();

  // Skip lines that are clearly not account number lines.
  if (RegExp(r'\b(UID|PIN|PINCODE|VILLAGE|MOBILE|PHONE|CSP|IFSC)\b')
      .hasMatch(upper)) {
    return null;
  }

  for (final m in RegExp(r'\b\d{9,18}\b').allMatches(line)) {
    final number = m.group(0)!;
    if (number.length == 10 && RegExp(r'^[6-9]').hasMatch(number)) continue;
    if (ifscCode != null && upper.contains(ifscCode)) continue;
    if (number.length == 6) continue;
    return number;
  }
  return null;
}

String? _extractAccountHolderName(String rawText) {
  // Strategy 1: Combine separate First / Middle / Last Name fields.
  // Common in Indian public-sector bank passbooks (SBI, Union Bank, etc.).
  final firstName = _extractLabelledField(
      rawText, RegExp(r'first\s*name', caseSensitive: false));
  final middleName = _extractLabelledField(
      rawText, RegExp(r'midd?le\s*name', caseSensitive: false));
  final lastName = _extractLabelledField(
      rawText, RegExp(r'last\s*name|surname', caseSensitive: false));

  final parts = [firstName, middleName, lastName]
      .where((p) => p != null && p.isNotEmpty)
      .map((p) => p!)
      .toList();

  if (parts.isNotEmpty) {
    final combined = parts.join(' ');
    if (_isPlausibleName(combined)) return _titleCase(combined);
  }

  // Strategy 2: Single "Name / Account Holder / Customer" label.
  // Searches up to 3 lines after the label to handle column-separated OCR output
  // (where the label and its value end up on different lines).
  final nameKeywords = RegExp(
    r'(?:account\s*holder|customer\s*name|a/?c\s*holder|holder\s*name|\bname\b)',
    caseSensitive: false,
  );
  final lines = rawText.split('\n');

  for (int i = 0; i < lines.length; i++) {
    if (!nameKeywords.hasMatch(lines[i])) continue;

    final fromColon = _extractAfterColon(lines[i]);
    if (fromColon != null && _isNameToken(fromColon)) {
      return _titleCase(fromColon);
    }

    // Look up to 3 lines ahead — handles column-order OCR where the label row
    // and the value row are separated by other label rows.
    for (int j = i + 1; j <= min(i + 3, lines.length - 1); j++) {
      final next = lines[j].trim();
      if (_isNameToken(next) && _isPlausibleName(next)) {
        return _titleCase(next);
      }
    }
  }

  // Strategy 3: Any standalone 2-word alphabetic line that isn't a bank/address term.
  for (final line in lines) {
    final trimmed = line.trim();
    if (_isPlausibleName(trimmed)) return _titleCase(trimmed);
  }

  return null;
}

String? _extractLabelledField(String rawText, RegExp labelPattern) {
  final lines = rawText.split('\n');
  for (int i = 0; i < lines.length; i++) {
    if (!labelPattern.hasMatch(lines[i])) continue;

    final fromColon = _extractAfterColon(lines[i]);
    if (fromColon != null && _isNameToken(fromColon)) return fromColon;

    for (int j = i + 1; j <= min(i + 2, lines.length - 1); j++) {
      final next = lines[j].trim();
      if (next.isNotEmpty && _isNameToken(next)) return next;
    }
  }
  return null;
}

String? _extractAfterColon(String line) {
  final m = RegExp(r'[:]\s*(.+)$').firstMatch(line);
  final value = m?.group(1)?.trim();
  return (value != null && value.isNotEmpty) ? value : null;
}

// Strict check: only letters, spaces, dots — no digits, slashes, or dashes.
// Used when extracting a single name token from a labelled field.
bool _isNameToken(String text) {
  final t = text.trim();
  return t.length >= 2 && RegExp(r'^[A-Za-z][A-Za-z\s\.]+$').hasMatch(t);
}

bool _isPlausibleName(String text) {
  if (text.length < 4 || text.length > 60) return false;
  if (!RegExp(r'^[A-Za-z][A-Za-z\s\.\-]+$').hasMatch(text)) return false;

  final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length < 2) return false;
  if (words.any((w) => w.length > 25)) return false;

  const excludeWords = {
    // Bank / transaction vocabulary
    'BANK', 'BRANCH', 'IFSC', 'MICR', 'ACCOUNT', 'STATEMENT',
    'BALANCE', 'DATE', 'PASSBOOK', 'ADDRESS', 'PHONE', 'MOBILE',
    'EMAIL', 'CITY', 'STATE', 'COUNTRY', 'PINCODE', 'OPENING',
    'CLOSING', 'CREDIT', 'DEBIT', 'TRANSACTION',
    // Label words that appear standalone in column-separated OCR output
    'NAME', 'CODE', 'NUMBER', 'LOCATION',
    // Address prefixes common in Indian passbooks
    'DIST', 'DISTRICT', 'VILLAGE', 'TALUKA', 'TEHSIL', 'BLOCK',
    'EAST', 'WEST', 'NORTH', 'SOUTH', 'CENTRAL',
    'AT', 'PO', 'PS', 'PIN', 'NEAR',
    'INDIA', 'OF',
  };

  final upperWords = words.map((w) => w.toUpperCase()).toSet();
  return upperWords.intersection(excludeWords).isEmpty;
}

String _titleCase(String text) {
  return text
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
      .join(' ');
}
