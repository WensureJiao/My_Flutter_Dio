import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:my_dio/network/token_store.dart';
import 'package:my_dio/network/interceptors.dart';
import 'dart:typed_data';
import 'dart:async';

void main() {
  group('拦截器测试', () {
    late Dio dio;
    late InMemoryTokenStore tokenStore;

    setUp(() {
      tokenStore = InMemoryTokenStore();
      dio = Dio(BaseOptions(baseUrl: 'https://mock.api'));
    });

    test('AuthInterceptor 私有请求应加 Authorization', () async {
      tokenStore.setAccessToken('abc123');
      dio.interceptors.add(AuthInterceptor(tokenStore));

      // 使用 extra 标记 private = true
      final options = Options(extra: {'private': true});
      final request = RequestOptions(
        path: '/private',
        method: 'GET',
        extra: options.extra,
      );

      dio.httpClientAdapter = MockAdapter((options, handler) {
        //模拟请求发送和响应返回。
        // 检查 headers
        expect(options.headers['Authorization'], equals('Bearer abc123'));
        handler.resolve(
          Response(requestOptions: options, statusCode: 200, data: {}), //模拟成功响应
        );
      });

      final res = await dio.get('/private', options: options);
      expect(res.statusCode, 200);
    });
    //发起 GET 请求
    //因为 httpClientAdapter 已经替换成 MockAdapter，这个请求不会走网络，而是直接调用上面的回调

    //验证 /mock_account 请求会被 MockInterceptor 拦截并返回 预设的 Mock 数据，而不会走真实网络。
    test('MockInterceptor 返回 mock 数据', () async {
      dio.interceptors.add(MockInterceptor(enable: true));

      dio.httpClientAdapter = MockAdapter((options, handler) {
        //这里替换了 Dio 的网络适配器，所有真实网络请求都会被 MockAdapter 拦截
        handler.reject(DioException(requestOptions: options)); // 如果没被拦截应该失败
      });

      final res = await dio.get('/mock_account');
      expect(res.data['code'], 0);
      expect(res.data['data']['name'], 'Mock User');
    });

    test('PrettyLogInterceptor 打印日志', () async {
      final logs = <String>[];
      //runZoned 可以创建一个 局部 Zone
      //在这个 Zone 内：
      //所有调用 print 的内容都会被捕获到 logs
      await runZoned(
        () async {
          dio.interceptors.add(PrettyLogInterceptor());

          dio.httpClientAdapter = MockAdapter((options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'ok': true},
              ),
            );
          });

          await dio.get('/test_log');
        },
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            logs.add(line); // 捕获所有 print 日志
          },
        ),
      );

      // 断言日志中是否包含请求和响应信息
      expect(logs.any((line) => line.contains('→ GET')), isTrue);
      expect(logs.any((line) => line.contains('← 200')), isTrue);
    });
  });
}

// MockAdapter 用于模拟 Dio 的网络请求
// 通过回调函数 handlerCallback 可以控制请求的响应
// 这样可以在测试中模拟各种网络情况，而不需要依赖真实的网络
typedef MockHandler =
    void Function(RequestOptions options, RequestInterceptorHandler handler);

class MockAdapter implements HttpClientAdapter {
  final MockHandler handlerCallback;

  MockAdapter(this.handlerCallback);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final handler = RequestInterceptorHandler();

    // 调用回调，由测试代码决定调用 handler.resolve 或 handler.reject
    handlerCallback(options, handler);

    // 返回一个空 ResponseBody 避免类型报错
    return ResponseBody.fromString('', 200);
  }
}
