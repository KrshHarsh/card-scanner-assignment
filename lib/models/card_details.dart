class CardDetails {
  final String? cardNumber;
  final String? expiryDate;
  final String? cardHolderName;
  final bool isValid;

  const CardDetails({
    this.cardNumber,
    this.expiryDate,
    this.cardHolderName,
    this.isValid = false,
  });

  String get maskedCardNumber {
    if (cardNumber == null || cardNumber!.isEmpty) return '';
    final digits = cardNumber!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return cardNumber!;
    final last4 = digits.substring(digits.length - 4);
    if (digits.length == 16) return 'XXXX XXXX XXXX $last4';
    if (digits.length == 15) return 'XXXX XXXXXX X$last4'; // Amex-style
    return 'XXXX XXXX $last4';
  }

  bool get hasData =>
      cardNumber != null || expiryDate != null || cardHolderName != null;
}
