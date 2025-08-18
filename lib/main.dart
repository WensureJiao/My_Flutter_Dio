import 'package:flutter/material.dart';
import 'package:my_dio/network/network_client.dart';
import 'package:my_dio/network/interceptors.dart';
import 'package:my_dio/network/token_store.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Network Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const NetworkDemoPage(),
    );
  }
}

class NetworkDemoPage extends StatefulWidget {
  const NetworkDemoPage({Key? key}) : super(key: key);

  @override
  State<NetworkDemoPage> createState() => _NetworkDemoPageState();
}

class _NetworkDemoPageState extends State<NetworkDemoPage> {
  String _result = "点击按钮开始请求";
  bool _loading = false;

  final TokenStore tokenStore = InMemoryTokenStore(); //初始化

  //真实和 Mock 的 NetworkClient
  late final NetworkClient realClient = NetworkClient(
    baseUrl: "https://jsonplaceholder.typicode.com",
    interceptors: [AuthInterceptor(tokenStore), PrettyLogInterceptor()],
  );

  late final MockInterceptor mockInterceptor = MockInterceptor(enable: true);

  late final NetworkClient mockClient = NetworkClient(
    baseUrl: "https://jsonplaceholder.typicode.com",
    interceptors: [
      mockInterceptor,
      AuthInterceptor(tokenStore),
      PrettyLogInterceptor(),
    ],
  );

  @override
  void initState() {
    super.initState();

    // 添加 mock 数据
    mockInterceptor.addMock("/posts/1", {
      //必须和你发请求的路径一致（这里是 /posts/1）
      //Mock 数据和真实请求的路径一致时，就会被拦截器直接返回模拟数据，不发网络请求
      "id": 1,
      "title": "Mock 标题",
      "body": "这是模拟返回的数据",
    });
  }

  Future<void> _doRequest(NetworkClient client, String type) async {
    setState(() {
      _loading = true;
      _result = "请求中...";
    });

    try {
      final res = await client.get<Map<String, dynamic>>(
        "/posts/1",
        parse: (json) => json,
      );

      setState(() {
        if (res.ok) {
          _result = "$type 请求成功：\n${res.data}";
        } else {
          _result = "$type 请求失败：${res.message}";
        }
      });
    } catch (e) {
      setState(() {
        _result = "$type 请求异常：$e";
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("NetworkClient Demo")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton(
              onPressed: _loading ? null : () => _doRequest(realClient, "真实"),
              child: const Text("真实请求"),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loading ? null : () => _doRequest(mockClient, "Mock"),
              child: const Text("Mock 请求"),
            ),
            const SizedBox(height: 24),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else
              Text(_result, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
