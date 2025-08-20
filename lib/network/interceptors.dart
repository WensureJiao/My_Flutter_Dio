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

/// 可选打印的部分
enum LogPart {
  request,
  requestHeader,
  requestBody,
  response,
  responseHeader,
  responseBody,
  error,
}

enum Environment { dev, qa, stage, prod }

class PrettyLogInterceptor extends Interceptor {
  final Environment environment;
  final Set<LogPart> parts;
  final void Function(String message)? logger;

  PrettyLogInterceptor({
    this.environment = Environment.dev, // 默认开发环境
    this.parts = const {
      LogPart.request,
      LogPart.requestHeader,
      LogPart.requestBody,
      LogPart.response,
      LogPart.responseHeader,
      LogPart.responseBody,
      LogPart.error,
    },
    this.logger,
  });

  bool get enable {
    // 仅在非生产环境打印
    return environment != Environment.prod;
  }

  void _log(String message) {
    if (!enable) return;
    if (logger != null) {
      logger!(message); // 使用用户自定义的日志方法
    } else {
      print(message); // 默认 print
    }
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (parts.contains(LogPart.request))
      _log('→ ${options.method} ${options.uri}');
    if (parts.contains(LogPart.requestHeader))
      _log('Headers: ${options.headers}');
    if (parts.contains(LogPart.requestBody)) _log('Body: ${options.data}');
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (parts.contains(LogPart.response))
      _log('← ${response.statusCode} ${response.requestOptions.uri}');
    if (parts.contains(LogPart.responseHeader))
      _log('Headers: ${response.headers}');
    if (parts.contains(LogPart.responseBody))
      _log('Response: ${response.data}');
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (parts.contains(LogPart.error)) {
      _log(' Error ${err.response?.statusCode} ${err.requestOptions.uri}');
      _log('Error: ${err.message}');
    }
    super.onError(err, handler);
  }
}

class MockInterceptor extends Interceptor {
  final bool enable;
  final Map<String, dynamic> _mockResponses = {};

  MockInterceptor({this.enable = false});

  /// 添加或更新 mock 数据
  void addMock(String path, dynamic data, {int statusCode = 200}) {
    _mockResponses[path] = Response(
      requestOptions: RequestOptions(path: path),
      data: data,
      statusCode: statusCode,
    );
  }

  /// 删除某个 mock
  void removeMock(String path) {
    _mockResponses.remove(path);
  }

  /// 清空所有 mock
  void clearMocks() {
    _mockResponses.clear();
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!enable) {
      super.onRequest(options, handler);
      return;
    }

    if (_mockResponses.containsKey(options.path)) {
      final mock = _mockResponses[options.path]!;

      // 保证返回的 Response 用这次请求的 options
      final response = (mock is Response)
          ? Response(
              requestOptions: options,
              data: mock.data,
              statusCode: mock.statusCode,
              statusMessage: mock.statusMessage,
              headers: mock.headers,
              isRedirect: mock.isRedirect,
              redirects: mock.redirects,
              extra: mock.extra,
            )
          : Response(requestOptions: options, data: mock, statusCode: 200);

      handler.resolve(response);
      return;
    }

    super.onRequest(options, handler);
  }
}
