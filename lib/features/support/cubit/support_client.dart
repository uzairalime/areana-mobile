import 'package:dio/dio.dart';

import '../../../core/consts/api_endpoints.dart';
import '../../../core/services/api_result.dart';
import '../model/support_ticket.dart';

class SupportClient {
  const SupportClient(this._dio);

  final Dio _dio;

  Future<ApiResult<List<SupportTicket>>> list() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.supportTickets);
      return ApiSuccess(
        _readTickets(response.data),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  Future<ApiResult<SupportTicket>> create({
    required String type,
    required String description,
    String? imagePath,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.supportTickets,
        data: FormData.fromMap({
          'type': type,
          'description': description,
          if (imagePath != null)
            'image': await MultipartFile.fromFile(
              imagePath,
              filename: 'ticket.jpg',
            ),
        }),
      );
      final map = response.data;
      if (map is! Map) {
        return const ApiError(message: 'Unexpected response');
      }
      return ApiSuccess(
        SupportTicket.fromJson(Map<String, dynamic>.from(map)),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    }
  }

  List<SupportTicket> _readTickets(dynamic data) {
    final raw = data is Map ? data['items'] : data;
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map)
          SupportTicket.fromJson(Map<String, dynamic>.from(item)),
    ];
  }
}
