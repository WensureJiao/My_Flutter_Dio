import 'package:flutter_test/flutter_test.dart';
import 'package:my_dio/network/network_client.dart';
import 'package:my_dio/network/token_store.dart';

void main() {
  late NetworkClient client;

  setUp(() {
    client = NetworkClient(
      baseUrl: 'https://api.example.com',
      tokenStore: InMemoryTokenStore(),
      enableMock: true, // 使用 MockInterceptor 返回固定数据
    );
  });

  test('MockInterceptor 返回固定 mock 数据', () async {
    final res = await client.get('/mock_account');
    expect(res!.data['id'], 123);
    expect(res.data['name'], 'Mock User');
  });

  test('GET / POST / PUT / DELETE 基本请求', () async {
    // GET
    final getRes = await client.get('/mock_account');
    expect(getRes!.ok, true);

    // POST
    final postRes = await client.post('/mock_account', data: {'a': 1});
    expect(postRes!.ok, true);

    // PUT
    final putRes = await client.put('/mock_account', data: {'b': 2});
    expect(putRes!.ok, true);

    // DELETE
    final delRes = await client.delete('/mock_account');
    expect(delRes!.ok, true);
  });

  test('privateGet / privatePost / privatePut / privateDelete', () async {
    // private GET
    final getRes = await client.privateGet('/mock_account');
    expect(getRes!.ok, true);

    // private POST
    final postRes = await client.privatePost('/mock_account', data: {'a': 1});
    expect(postRes!.ok, true);

    // private PUT
    final putRes = await client.privatePut('/mock_account', data: {'b': 2});
    expect(putRes!.ok, true);

    // private DELETE
    final delRes = await client.privateDelete('/mock_account');
    expect(delRes!.ok, true);
  });
}
