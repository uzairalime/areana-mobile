const kCancelReasonOptions = <String>[
  'Change of plans',
  'Found another venue',
  'Weather',
  'Booked the wrong slot',
  'Other',
];

String? cancelReasonIssue(String option, String other) {
  if (option.trim().isEmpty) return 'Choose a reason for cancelling.';
  if (option == 'Other' && other.trim().length < 3) {
    return 'Please type a short reason.';
  }
  if (option == 'Other' && other.trim().length > 200) {
    return 'Keep the reason under 200 characters.';
  }
  return null;
}

String? resolvedCancelReason(String option, String other) {
  if (cancelReasonIssue(option, other) != null) return null;
  if (option == 'Other') {
    return other.trim().replaceAll(RegExp(r'\s+'), ' ');
  }
  return option;
}
