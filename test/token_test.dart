import 'package:flutter_test/flutter_test.dart';
import 'package:my_dio/network/token_store.dart';

void main() {
  group('InMemoryTokenStore 测试', () {
    late InMemoryTokenStore tokenStore;

    setUp(() {
      tokenStore = InMemoryTokenStore(); // 每个测试前创建一个新的实例
    });

    test('初始时 token 应为 null', () {
      expect(tokenStore.getAccessToken(), isNull);
    });

    test('setAccessToken 设置后可以读取', () {
      tokenStore.setAccessToken('abc123');
      expect(tokenStore.getAccessToken(), equals('abc123'));
    });

    test('多次设置 token 会覆盖旧值', () {
      tokenStore.setAccessToken('first');
      tokenStore.setAccessToken('second');
      expect(tokenStore.getAccessToken(), equals('second'));
    });
  });
}
