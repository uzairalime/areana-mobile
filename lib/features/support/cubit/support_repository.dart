import '../../../core/services/api_result.dart';
import '../model/support_ticket.dart';
import 'support_client.dart';

class SupportRepository {
  const SupportRepository(this._client);

  final SupportClient _client;

  Future<ApiResult<List<SupportTicket>>> list() => _client.list();

  Future<ApiResult<SupportTicket>> create({
    required String type,
    required String description,
    String? imagePath,
  }) {
    return _client.create(
      type: type,
      description: description,
      imagePath: imagePath,
    );
  }
}
