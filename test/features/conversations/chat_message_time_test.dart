import 'package:flutter_test/flutter_test.dart';
import 'package:arana360/features/conversations/model/conversation_models.dart';

void main() {
  test('ChatMessage.timeLabel renders in device-local time, not UTC', () {
    final utc = DateTime.utc(2026, 12, 10, 17, 1);
    final msg = ChatMessage.fromJson({
      'id': '1',
      'senderId': 's',
      'body': 'hi',
      'createdAt': utc.toIso8601String(),
      'mine': true,
    });
    final local = utc.toLocal();
    final h12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final mm = local.minute.toString().padLeft(2, '0');
    expect(msg.timeLabel, contains('$h12:$mm'));
  });
}
