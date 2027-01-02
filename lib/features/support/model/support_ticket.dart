class SupportTicketType {
  const SupportTicketType(this.value, this.label);

  final String value;
  final String label;

  static const values = [
    SupportTicketType('booking', 'Booking'),
    SupportTicketType('payment', 'Payment'),
    SupportTicketType('venue', 'Venue'),
    SupportTicketType('account', 'Account'),
    SupportTicketType('other', 'Something else'),
  ];
}

class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.type,
    required this.description,
    required this.status,
    required this.createdAt,
    this.attachmentUrl,
    this.adminNote,
  });

  final String id;
  final String type;
  final String description;
  final String status;
  final DateTime createdAt;
  final String? attachmentUrl;
  final String? adminNote;

  String get typeLabel =>
      SupportTicketType.values
          .where((type) => type.value == this.type)
          .map((type) => type.label)
          .firstOrNull ??
      type;

  String get statusLabel => switch (status) {
    'in_progress' => 'In progress',
    'resolved' => 'Resolved',
    'closed' => 'Closed',
    _ => 'Open',
  };

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? 'other',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      attachmentUrl: json['attachmentUrl'] as String?,
      adminNote: json['adminNote'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
