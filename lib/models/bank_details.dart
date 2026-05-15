class BankDetails {
  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;

  const BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
  });

  bool get hasData =>
      accountHolderName != null ||
      accountNumber != null ||
      ifscCode != null;
}
