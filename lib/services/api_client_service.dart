import 'dart:async';

import 'package:dio/dio.dart';

import 'app_logger.dart';

class ApiClientService {
  ApiClientService._();

  static final ApiClientService instance = ApiClientService._();

  late final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 40),
      receiveTimeout: const Duration(seconds: 40),
      responseType: ResponseType.json,
      followRedirects: false,
      validateStatus: (status) => status != null && status >= 200 && status < 500,
    ),
  );

  Future<Response<dynamic>> postJson(
    Uri uri, {
    required Map<String, dynamic> data,
    Map<String, String>? headers,
    int maxAttempts = 3,
  }) async {
    var delay = const Duration(milliseconds: 400);
    Object? lastError;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await _dio.postUri(
          uri,
          data: data,
          options: Options(headers: headers),
        );

        final statusCode = response.statusCode ?? 0;
        if (statusCode >= 500 || statusCode == 429) {
          lastError = 'HTTP $statusCode';
          if (attempt < maxAttempts) {
            await Future.delayed(delay);
            delay *= 2;
            continue;
          }
        }

        return response;
      } catch (error, stackTrace) {
        lastError = error;
        AppLogger.warn('API request failed, retrying if possible', error, stackTrace);
        if (attempt < maxAttempts) {
          await Future.delayed(delay);
          delay *= 2;
          continue;
        }
      }
    }

    throw Exception('API request failed: $lastError');
  }
}