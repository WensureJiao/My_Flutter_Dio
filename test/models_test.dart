import 'package:flutter_test/flutter_test.dart';
import 'package:my_dio/network/models.dart';

void main() {
  group('MResponse 测试', () {
    test('success 工厂方法应正确创建成功响应', () {
      final res = MResponse.success(
        code: 200,
        message: '请求成功',
        data: {'id': 1, 'name': 'test'},
        raw: {'raw_key': 'raw_value'},
      );

      expect(res.ok, isTrue);
      expect(res.code, equals(200));
      expect(res.message, equals('请求成功'));
      expect(res.data, isA<Map>()); //isA<T>() 可以检查任意泛型类型
      expect(res.data?['id'], equals(1));
      expect(res.raw, containsPair('raw_key', 'raw_value'));
    });

    test('fail 工厂方法应正确创建失败响应', () {
      final res = MResponse.fail(
        code: 404,
        message: '未找到资源',
        data: null,
        raw: {'error': 'not found'},
      );

      expect(res.ok, isFalse);
      expect(res.code, equals(404));
      expect(res.message, equals('未找到资源'));
      expect(res.data, isNull);
      expect(res.raw, containsPair('error', 'not found'));
    });
  });
}
