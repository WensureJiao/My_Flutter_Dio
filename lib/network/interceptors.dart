import 'package:dio/dio.dart';
import 'token_store.dart';

class AuthInterceptor extends Interceptor {
  final TokenStore tokenStore;

  AuthInterceptor(this.tokenStore);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final isPrivate = options.extra['private'] == true;
    if (isPrivate) {
      final token = tokenStore.getAccessToken();
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    super.onRequest(options, handler);
  }
}

class PrettyLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    print('→ ${options.method} ${options.uri}');
    print('Headers: ${options.headers}');
    print('Query: ${options.queryParameters}');
    print('Body: ${options.data}');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print('← ${response.statusCode} ${response.requestOptions.uri}');
    print('Response: ${response.data}');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print('× Error ${err.response?.statusCode} ${err.requestOptions.uri}');
    print('Error: ${err.message}');
    super.onError(err, handler);
  }
}

class MockInterceptor extends Interceptor {
  final bool enable;
  MockInterceptor({this.enable = false});

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!enable) {
      super.onRequest(options, handler);
      return;
    }

    if (options.path == '/mock_account') {
      final mockData = {
        'code': 0,
        'message': 'OK',
        'data': {'id': 123, 'name': 'Mock User'},
      };
      handler.resolve(
        Response(requestOptions: options, data: mockData, statusCode: 200),
      );
      return;
    }

    super.onRequest(options, handler);
  }
}
