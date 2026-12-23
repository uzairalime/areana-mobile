import 'package:dio/dio.dart';

import '../../../core/consts/api_endpoints.dart';
import '../../../core/services/api_result.dart';
import '../../../core/services/pagination.dart';
import '../model/booking_dispute.dart';

class DisputesClient {
  const DisputesClient(this._dio);

  final Dio _dio;

  Future<ApiResult<List<BookingDispute>>> listMine() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.disputesMe);
      final page = parseOffsetPage(response.data, BookingDispute.fromJson);
      return ApiSuccess(page.items, statusCode: response.statusCode);
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    } catch (error) {
      return ApiError(message: 'Could not read disputes: $error');
    }
  }

  Future<ApiResult<BookingDispute>> create({
    required String bookingId,
    required String reason,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        ApiEndpoints.disputes,
        data: {'bookingId': bookingId, 'reason': reason},
      );
      final map = _asMap(response.data);
      if (map == null) {
        return const ApiError(message: 'Unexpected response');
      }
      return ApiSuccess(
        BookingDispute.fromJson(map),
        statusCode: response.statusCode,
      );
    } on DioException catch (error) {
      return ApiError.fromDio(error);
    } catch (error) {
      return ApiError(message: 'Could not raise dispute: $error');
    }
  }

  static Map<String, dynamic>? _asMap(dynamic data) => switch (data) {
    final Map map when map['data'] is Map => Map<String, dynamic>.from(
      map['data'] as Map,
    ),
    final Map map => Map<String, dynamic>.from(map),
    _ => null,
  };
}
