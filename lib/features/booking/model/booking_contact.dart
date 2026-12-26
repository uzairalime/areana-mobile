String? bookingContactIssue(String name, String phone) {
  if (name.trim().length < 2) {
    return 'Enter the name the arena should use for this booking.';
  }
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 7) {
    return 'Enter a valid mobile number (at least 7 digits).';
  }
  return null;
}

bool bookingContactChanged({
  required String name,
  required String phone,
  required String currentName,
  required String currentPhone,
}) {
  final nextDigits = phone.replaceAll(RegExp(r'\D'), '');
  final currentDigits = currentPhone.replaceAll(RegExp(r'\D'), '');
  return name.trim() != currentName.trim() || nextDigits != currentDigits;
}
