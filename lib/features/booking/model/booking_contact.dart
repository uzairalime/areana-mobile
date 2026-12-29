String? bookingNameIssue(String? name) {
  if ((name ?? '').trim().length < 2) {
    return 'Enter the name the arena should use for this booking.';
  }
  return null;
}

String? bookingNationalPhoneIssue(String? national) {
  final digits = (national ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length < 7) {
    return 'Enter a valid mobile number (at least 7 digits).';
  }
  return null;
}

String? bookingContactIssue(String name, String phone) {
  final nameIssue = bookingNameIssue(name);
  if (nameIssue != null) return nameIssue;
  return bookingNationalPhoneIssue(phone);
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
