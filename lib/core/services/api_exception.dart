import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final data = error.response?.data;
    var message = _friendlyMessage(error);
    if (data is Map) {
      final serverMessage = data['message'];
      if (serverMessage is String && serverMessage.isNotEmpty) {
        message = serverMessage;
      } else if (serverMessage is List) {
        final messages = serverMessage.whereType<String>().where(
          (value) => value.isNotEmpty,
        );
        if (messages.isNotEmpty) message = messages.join('\n');
      }
    }
    return ApiException(message, statusCode: error.response?.statusCode);
  }

  static String _friendlyMessage(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The request took too long. Check your internet connection and try again.';
      case DioExceptionType.connectionError:
        return 'Could not reach Sportivo. Check your internet connection and try again.';
      case DioExceptionType.badCertificate:
        return 'Could not make a secure connection. Please try again.';
      case DioExceptionType.cancel:
        return 'The request was cancelled.';
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        if (status != null && status >= 500) {
          return 'Something went wrong on our side. Please try again.';
        }
        return 'Something went wrong. Please try again.';
      case DioExceptionType.unknown:
        return error.message ?? 'Something went wrong. Please try again.';
    }
  }

  @override
  String toString() => message;
}
