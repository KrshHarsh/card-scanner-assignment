/// Validates a card number using the Luhn algorithm.
///
/// Starting from the rightmost digit, every second digit is doubled.
/// If doubling produces a value > 9, subtract 9.
/// The card is valid if the total sum is divisible by 10.
bool isValidCard(String cardNumber) {
  final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 13 || digits.length > 19) return false;

  int sum = 0;
  bool shouldDouble = false;

  for (int i = digits.length - 1; i >= 0; i--) {
    int digit = int.parse(digits[i]);

    if (shouldDouble) {
      digit *= 2;
      if (digit > 9) digit -= 9;
    }

    sum += digit;
    shouldDouble = !shouldDouble;
  }

  return sum % 10 == 0;
}
