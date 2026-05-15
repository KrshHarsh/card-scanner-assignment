# Card & Passbook Scanner

A Flutter application that scans credit/debit cards and bank passbooks using on-device OCR, then extracts structured data using custom-written parsing algorithms.

---

## Features

- **Card Scanner** — Scan a credit or debit card via camera or gallery. Extracts card number (displayed masked), expiry date, and cardholder name. Validates card number using the Luhn algorithm.
- **Passbook Scanner** — Scan a bank passbook or statement. Extracts account holder name, account number, and IFSC code.
- All OCR and parsing runs **entirely on-device** — no data is sent to any server.

---

## Steps to Run

### Prerequisites

| Tool | Version |
|------|---------|
| Flutter SDK | ≥ 3.11.0 |
| Dart | ≥ 3.0.0 |
| Android SDK | API 21+ (minSdk 21) |

### Steps

```bash
# 1. Clone / open the project
cd assignment

# 2. Install dependencies
flutter pub get

# 3. Run on a connected Android device or emulator
flutter run

# 4. Run unit tests
flutter test
```

> **iOS note:** iOS support is scaffolded but not tested. Add the following keys to `ios/Runner/Info.plist` if you want to build for iOS:
> ```xml
> <key>NSCameraUsageDescription</key>
> <string>Used to scan cards and passbook pages.</string>
> <key>NSPhotoLibraryUsageDescription</key>
> <string>Used to pick passbook images from the gallery.</string>
> ```

---

## Libraries Used

| Library | Purpose |
|---------|---------|
| [`google_mlkit_text_recognition`](https://pub.dev/packages/google_mlkit_text_recognition) | On-device OCR using Google ML Kit |
| [`image_picker`](https://pub.dev/packages/image_picker) | Camera capture and gallery image selection |

No other third-party libraries are used. All parsing logic is implemented manually.

---

## Project Structure

```
lib/
├── main.dart
├── models/
│   ├── card_details.dart       # CardDetails data class
│   └── bank_details.dart       # BankDetails data class
├── parsers/
│   ├── luhn_validator.dart     # isValidCard() — Luhn algorithm
│   ├── card_parser.dart        # parseCard() — card data extraction
│   └── passbook_parser.dart    # parsePassbook() — bank data extraction
├── screens/
│   ├── home_screen.dart
│   ├── card_scanner_screen.dart
│   └── passbook_scanner_screen.dart
└── widgets/
    └── extracted_data_card.dart  # Reusable result display widgets

test/
├── luhn_validator_test.dart
├── card_parser_test.dart
└── passbook_parser_test.dart
```

---

## Parsing Algorithms

### Luhn Validator (`isValidCard`)

Standard Luhn checksum. Starting from the rightmost digit, every second digit is doubled; if the result exceeds 9, subtract 9. If the total digit sum is divisible by 10, the card number is valid.

### Card Parser (`parseCard`)

1. **OCR normalization** — applies character corrections before number extraction: `O/o → 0`, `I/l → 1`, `S/s → 5`, `B → 8`, `Z → 2`, `G → 6`. This is only applied when searching for digit sequences; the original text is used for name extraction to avoid corrupting letters.
2. **Card number** — searches each line for:
   - `4-4-4-4` grouped pattern (with space/dash/dot separators)
   - Amex `4-6-5` pattern
   - Any continuous 13–19 digit sequence  
   Every candidate is validated with the Luhn algorithm before being accepted.
3. **Expiry date** — searches near `VALID`, `THRU`, `EXP*` keywords first, then falls back to a general `MM/YY` or `MM-YY` regex. A loose fallback handles OCR that drops the separator (`1225` → `12/25`). Month is validated to be `01–12`.
4. **Cardholder name** — looks for lines consisting only of letters and spaces, with ≥ 2 words, that are not known card-network or bank keywords (`VISA`, `MASTERCARD`, `CREDIT`, etc.). Prefers lines immediately after a `CARDHOLDER` label.

### Passbook Parser (`parsePassbook`)

1. **IFSC code** — regex `[A-Z]{4}0[A-Z0-9]{6}` (4 letters + literal `0` + 6 alphanumeric = 11 chars). Applied to the uppercased full text.
2. **Account number** — searches near keywords (`A/c`, `Account`, `Acc`, `Acct`) first, then falls back to scanning all lines for 9–18 digit sequences. Skips 10-digit numbers starting with 6–9 (Indian mobile number pattern) and skips exact 6-digit sequences (PIN codes).
3. **Account holder name** — looks for a colon-separated value on the same line as `Name`, `Holder`, `Customer`, or on the immediately following line. Falls back to any line of 2+ alphabetic words that doesn't contain bank/transaction vocabulary. Output is title-cased.

---

## Assumptions

- The app targets **Android** (minSdk 21). iOS builds compile but are not fully tested.
- Card numbers are expected to follow standard formats (Visa 16-digit, Mastercard 16-digit, Amex 15-digit). Proprietary formats outside 13–19 digits are not supported.
- IFSC codes follow the RBI standard: 4-letter bank code + `0` + 6-char branch code.
- Indian mobile numbers (10 digits, first digit 6–9) are explicitly excluded from account number candidates.
- OCR quality affects results. ML Kit performs best on well-lit, in-focus images taken perpendicular to the document.

---

## What Was Skipped and Why

| Item | Reason |
|------|--------|
| Real-time camera overlay (live scanning) | `image_picker` is sufficient for the assignment scope; a live overlay with `camera` package would require significantly more setup and adds little parsing accuracy. |
| iOS full testing | No Mac + iOS device/simulator available during development. |
| PIN/MICR line parsing | Not required by the spec. |
| Bloc / Riverpod state management | Simple `StatefulWidget` is sufficient for 2 screens with no shared state. |
| Image enhancement (contrast, deskew) | Out of scope; would require a native plugin or custom image processing. |
| Spatial label-value correlation for multi-column passbooks | Some Indian passbooks (IDBI, Union Bank personal detail pages) use a two-column layout where ML Kit emits all left-column labels first, then all right-column values. Pure text parsing cannot reliably correlate a label (e.g. "Name") with its value (e.g. "SONI KUMARI") when they are many lines apart. The production fix is to use `RecognizedText.blocks` bounding boxes to spatially match labels to values by x-coordinate. Within the assignment's time scope, the parser handles the common single-column and colon-separated formats correctly. |
