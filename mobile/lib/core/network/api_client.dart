import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/app_storage.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({
    required AppStorage storage,
    Dio? dio,
    void Function()? onUnauthorized,
  })  : _storage = storage,
        _onUnauthorized = onUnauthorized,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 15),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['auth'] == true) {
            final token = await _storage.getStaffToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401 &&
              error.requestOptions.extra['auth'] == true) {
            await _storage.clearStaffToken();
            _onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio _dio;
  final AppStorage _storage;
  final void Function()? _onUnauthorized;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool auth = false,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(extra: {'auth': auth}),
      ),
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    bool auth = false,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.post<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(extra: {'auth': auth}),
      ),
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
    bool auth = false,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.patch<dynamic>(
        path,
        data: data,
        cancelToken: cancelToken,
        options: Options(extra: {'auth': auth}),
      ),
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool auth = false,
    CancelToken? cancelToken,
  }) async {
    return _request(
      () => _dio.delete<dynamic>(
        path,
        cancelToken: cancelToken,
        options: Options(extra: {'auth': auth}),
      ),
    );
  }

  Future<Map<String, dynamic>> _request(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final response = await call();
      final body = response.data;
      if (body is Map<String, dynamic>) {
        return body;
      }
      if (body is Map) {
        return Map<String, dynamic>.from(body);
      }
      return <String, dynamic>{};
    } on DioException catch (err) {
      throw _mapDioError(err);
    }
  }

  ApiException _mapDioError(DioException err) {
    final response = err.response;
    final data = response?.data;

    String message = 'Unable to reach server. Please check your connection.';
    final Map<String, List<String>> fieldErrors = {};

    if (data is Map) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        message = data['message'] as String;
      }
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        for (final entry in rawErrors.entries) {
          final key = entry.key.toString();
          final value = entry.value;
          if (value is List) {
            fieldErrors[key] = value.map((e) => e.toString()).toList();
          } else if (value != null) {
            fieldErrors[key] = [value.toString()];
          }
        }
      }
    } else if (response?.statusCode != null) {
      message = 'Request failed with status ${response!.statusCode}';
    } else if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      message = 'Request timed out. Please try again.';
    }

    return ApiException(
      message: message,
      statusCode: response?.statusCode,
      fieldErrors: fieldErrors,
      data: data,
    );
  }
}

final unauthorizedSignalProvider = StateProvider<int>((ref) => 0);

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(appStorageProvider);
  return ApiClient(
    storage: storage,
    onUnauthorized: () {
      ref.read(unauthorizedSignalProvider.notifier).state++;
    },
  );
});
