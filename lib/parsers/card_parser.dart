import '../models/card_details.dart';
import 'luhn_validator.dart';

CardDetails parseCard(String rawText) {
  final cardNumber = _extractCardNumber(rawText);
  final expiryDate = _extractExpiryDate(rawText);
  final cardHolderName = _extractCardHolderName(rawText);

  return CardDetails(
    cardNumber: cardNumber,
    expiryDate: expiryDate,
    cardHolderName: cardHolderName,
    isValid: cardNumber != null && isValidCard(cardNumber),
  );
}

// Correct common OCR misreads in a numeric context (O→0, I→1, S→5, etc.)
String _applyOcrCorrections(String text) {
  final corrected = StringBuffer();
  for (int i = 0; i < text.length; i++) {
    corrected.write(_ocrCorrect(text[i]));
  }
  return corrected.toString();
}

String _ocrCorrect(String ch) {
  const map = {
    'O': '0', 'o': '0',
    'I': '1', 'l': '1',
    'S': '5', 's': '5',
    'B': '8',
    'Z': '2',
    'G': '6',
  };
  return map[ch] ?? ch;
}

String? _extractCardNumber(String rawText) {
  // Check each line individually — card number is usually on a single line
  for (final line in rawText.split('\n')) {
    final result = _findCardInText(_applyOcrCorrections(line));
    if (result != null) return result;
  }

  // Fallback: treat the whole text as one line (handles multi-line OCR artifacts)
  final collapsed = _applyOcrCorrections(rawText.replaceAll('\n', ' '));
  return _findCardInText(collapsed);
}

String? _findCardInText(String text) {
  // Try 4-4-4-4 spaced/dashed grouping (most common physical card layout)
  final grouped = RegExp(r'\d{4}[\s\-\.]{0,2}\d{4}[\s\-\.]{0,2}\d{4}[\s\-\.]{0,2}\d{4}');
  for (final m in grouped.allMatches(text)) {
    final number = m.group(0)!.replaceAll(RegExp(r'\D'), '');
    if (isValidCard(number)) return number;
  }

  // Try Amex format: 4-6-5
  final amex = RegExp(r'\d{4}[\s\-\.]{0,2}\d{6}[\s\-\.]{0,2}\d{5}');
  for (final m in amex.allMatches(text)) {
    final number = m.group(0)!.replaceAll(RegExp(r'\D'), '');
    if (isValidCard(number)) return number;
  }

  // Try any 13–19 digit continuous sequence
  for (final m in RegExp(r'\d{13,19}').allMatches(text)) {
    final number = m.group(0)!;
    if (isValidCard(number)) return number;
  }

  return null;
}

String? _extractExpiryDate(String rawText) {
  // Search near expiry-related keywords first
  for (final line in rawText.split('\n')) {
    if (RegExp(r'valid|thru|exp|expir', caseSensitive: false).hasMatch(line)) {
      final found = _findExpiryInLine(line);
      if (found != null) return found;
    }
  }

  // General search across all lines
  for (final line in rawText.split('\n')) {
    final found = _findExpiryInLine(line);
    if (found != null) return found;
  }

  return null;
}

String? _findExpiryInLine(String line) {
  // MM/YY, MM-YY, MM/YYYY with valid month
  final pattern = RegExp(r'\b(0[1-9]|1[0-2])[/\-](2[0-9]|20[2-9]\d)\b');
  final m = pattern.firstMatch(line);
  if (m != null) return m.group(0);

  // Handle OCR dropping the separator: MMYY run together, but surrounded by non-digits
  // e.g., "1225" standing alone → 12/25
  final noSep = RegExp(r'(?<!\d)(0[1-9]|1[0-2])([2-9]\d)(?!\d)');
  final m2 = noSep.firstMatch(line);
  if (m2 != null) return '${m2.group(1)}/${m2.group(2)}';

  return null;
}

String? _extractCardHolderName(String rawText) {
  // Words that appear on cards but are never cardholder names.
  // Includes card network names, bank brand abbreviations, and card-tier labels.
  const nonNameWords = {
    // Payment networks
    'VISA', 'MASTERCARD', 'MAESTRO', 'RUPAY', 'AMEX', 'AMERICAN', 'EXPRESS',
    // Card descriptors
    'CREDIT', 'DEBIT', 'CARD', 'BANK', 'VALID', 'THRU', 'THROUGH',
    'EXPIRES', 'EXPIRY', 'GOOD', 'PLATINUM', 'GOLD', 'CLASSIC', 'SIGNATURE',
    'WORLD', 'PREMIUM', 'INTERNATIONAL', 'MEMBER', 'SINCE', 'CONTACTLESS',
    'PAYWAVE', 'PAYPASS', 'CHIP',
    // Common Indian bank brand names that appear on cards
    'AXIS', 'HDFC', 'ICICI', 'KOTAK', 'INDUS', 'IDBI', 'CITI', 'CITIBANK',
    'HSBC', 'CANARA', 'UNION', 'BARODA', 'PUNJAB', 'NATIONAL',
    'STANDARD', 'CHARTERED', 'FEDERAL', 'KARNATAKA', 'BANDHAN',
  };

  final lines = rawText.split('\n');

  // Prefer lines that immediately follow a "CARDHOLDER" label
  for (int i = 0; i < lines.length; i++) {
    if (RegExp(r'card\s*holder', caseSensitive: false).hasMatch(lines[i])) {
      if (i + 1 < lines.length) {
        final name = _validateAsName(lines[i + 1].trim(), nonNameWords);
        if (name != null) return name;
      }
    }
  }

  // Find any line that looks like a name (2+ uppercase words, letters only)
  for (final line in lines) {
    final name = _validateAsName(line.trim(), nonNameWords);
    if (name != null) return name;
  }

  return null;
}

String? _validateAsName(String line, Set<String> excludeWords) {
  if (line.length < 4 || line.length > 35) return null;
  // Only letters, spaces, dots (for initials like "A. KUMAR")
  if (!RegExp(r'^[A-Za-z][A-Za-z\s\.]+$').hasMatch(line)) return null;

  final words = line.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length < 2) return null;

  final upperWords = words.map((w) => w.toUpperCase()).toSet();
  if (upperWords.intersection(excludeWords).isNotEmpty) return null;

  // Every word must be either ≥2 chars, or a dot-terminated initial (e.g. "A.").
  // This rejects bank abbreviations and stray single letters like "AXIS B".
  if (words.any((w) => w.length < 2 && !w.endsWith('.'))) return null;

  if (words.any((w) => w.length > 20)) return null;

  return line.toUpperCase();
}
