import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moozhayil/core/services/api_service.dart';
import 'package:moozhayil/main.dart';

ApiException fromStatus(int status) {
  final options = RequestOptions(path: '/user/me');
  return ApiException.fromDio(
    DioException.badResponse(
      statusCode: status,
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: {
          'error': {'code': 'X', 'message': 'm'},
        },
      ),
    ),
  );
}

void main() {
  test('4xx errors are not retried (show the error immediately)', () {
    for (final status in [400, 401, 403, 404, 422]) {
      expect(providerRetry(0, fromStatus(status)), isNull, reason: '$status');
    }
  });

  test('429 and 5xx are retried at most 3 times', () {
    for (final status in [429, 500, 503]) {
      final e = fromStatus(status);
      expect(providerRetry(0, e), const Duration(seconds: 1));
      expect(providerRetry(2, e), const Duration(seconds: 4));
      expect(providerRetry(3, e), isNull);
    }
  });

  test('network failures and timeouts are retried', () {
    final options = RequestOptions(path: '/user/me');
    final offline = ApiException.fromDio(
      DioException.connectionError(requestOptions: options, reason: 'x'),
    );
    final timeout = ApiException.fromDio(
      DioException.receiveTimeout(
        timeout: const Duration(seconds: 25),
        requestOptions: options,
      ),
    );
    expect(providerRetry(0, offline), isNotNull);
    expect(providerRetry(0, timeout), isNotNull);
  });

  test('non-API errors (parse bugs etc.) are not retried', () {
    expect(providerRetry(0, StateError('bad json')), isNull);
    expect(providerRetry(0, Exception('x')), isNull);
  });
}
