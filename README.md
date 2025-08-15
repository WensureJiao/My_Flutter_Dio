# my_dio

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


# Flutter / Dart 网络请求封装笔记

## 1. Dio 基础

* **Dio** 是 Flutter 中非常流行的 HTTP 客户端库。
* 功能：

  * 支持 GET、POST、PUT、DELETE 等请求。
  * 支持全局配置（Base URL、超时、Headers 等）。
  * 支持请求拦截器（Interceptor）、响应拦截器和错误处理。

示例：

```dart
final dio = Dio(BaseOptions(
  baseUrl: 'https://api.example.com',
  connectTimeout: Duration(seconds: 10),
  receiveTimeout: Duration(seconds: 20),
));
```

---

## 2. 拦截器（Interceptor）

拦截器是 Dio 的核心特性，可以在请求发出或响应返回前做一些处理。

### 常见用途：

1. **AuthInterceptor**

   * 给私有接口自动加上 token。
   * 判断 `options.extra['private']`，如果是私有请求，就把 token 加入 Header。
2. **PrettyLogInterceptor**

   * 打印请求和响应信息，方便调试。
3. **MockInterceptor**

   * 用于开发阶段返回假数据（mock data），不实际调用接口。

---

## 3. 封装网络请求类 `NetworkClient`

### 核心思想：

* 把所有 HTTP 请求统一通过 `_request` 方法处理。
* `_request` 负责：

  * 发起请求
  * 判断 HTTP 状态码
  * 判断业务返回码
  * 捕获网络错误和异常
  * 返回统一封装的 `MResponse`

### `_request` 方法逻辑：

1. 发起请求：

```dart
final res = await _dio.request(
  path,
  data: data,
  queryParameters: queryParams,
  options: Options(method: method, extra: {'private': isPrivate}),
);
```

2. 判断 HTTP 状态码（200\~299 为成功）：

```dart
if (status >= 200 && status < 300) {
  // 解析业务数据
}
```

3. 解析返回的业务数据：

```dart
if (raw is Map<String, dynamic>) {
  final codeCandidate = raw['code'];
  // code 为 0 表示业务成功
  // data 存放实际返回内容
}
```

4. 异常处理：

```dart
on DioException catch (e) { ... } // 网络超时 / 取消 / HTTP 错误码
catch (e) { ... } // 其他未知异常
```

---

## 4. 封装返回结果 `MResponse`

* 统一封装请求结果：

```dart
class MResponse<T> {
  final bool ok;       // 是否成功（HTTP & 业务逻辑）
  final int code;      // 状态码或自定义错误码
  final String message;
  final T? data;       // 业务数据
  final dynamic raw;   // 原始数据
}
```

* 提供 `success` 和 `fail` 工厂构造函数方便创建响应对象。

---

## 5. 对外简化接口

* 提供常用方法：

```dart
Future<MResponse?> get(String path, {Map<String, String>? queryParams});
Future<MResponse?> post(String path, {Map<String, dynamic>? data});
Future<MResponse?> privateGet(String path, {Map<String, String>? queryParams});
Future<MResponse?> privatePost(String path, {Map<String, dynamic>? data});
```

* **private** 方法会自动带 token。

---

## 6. 学到的知识点

1. **Dart 异步编程**

   * 使用 `async/await` 发起请求
   * 使用 `try/catch` 捕获异常
2. **HTTP 状态码 & 业务码处理**

   * 区分网络错误、HTTP 错误、业务错误
3. **拦截器的作用**

   * 请求前修改 header
   * 日志打印
   * mock 数据
4. **泛型封装**

   * MResponse 封装返回类型，使调用方统一处理
5. **简化网络请求**

   * 避免每次都重复写 try/catch
   * 对初学者友好，易于维护

---

总结：

> 通过封装 `NetworkClient`，你学到了如何统一管理网络请求、处理异常、自动加 token、打印日志以及 mock 数据。同时掌握了 Dart 异步编程和泛型封装的基本技巧。

