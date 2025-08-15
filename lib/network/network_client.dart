import 'package:dio/dio.dart';
import 'token_store.dart';
import 'interceptors.dart';
import 'models.dart';

class NetworkClient {
  final Dio _dio;

  NetworkClient({
    required String baseUrl,
    TokenStore? tokenStore,
    bool enableMock = false,
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 20),
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: connectTimeout,
           receiveTimeout: receiveTimeout,
           responseType: ResponseType.json,
         ),
       ) {
    _dio.interceptors.addAll([
      AuthInterceptor(tokenStore ?? InMemoryTokenStore()),
      PrettyLogInterceptor(),
      MockInterceptor(enable: enableMock),
    ]);
  }

  Future<MResponse<dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? data,
    bool isPrivate = false,
  }) async {
    try {
      final res = await _dio.request(
        //_dio.request 是 Dio 库中发起 HTTP 请求的核心方法，
        //几乎所有 GET/POST/PUT/DELETE 都是通过它实现的。
        path,
        data: data,
        queryParameters: queryParams,
        options: Options(method: method, extra: {'private': isPrivate}),
      );

      final status = res.statusCode ?? 0;
      final raw = res.data;

      if (status >= 200 && status < 300) {
        int businessCode = 0; //后端返回的业务码（0 通常表示业务成功）
        String message = 'OK';
        dynamic payload; //真正的数据（最终要返回给 UI 的内容）

        if (raw is Map<String, dynamic>) {
          final codeCandidate = raw['code'];
          if (codeCandidate is int) businessCode = codeCandidate;
          if (codeCandidate is String)
            businessCode = int.tryParse(codeCandidate) ?? 0;
          message = (raw['message'] ?? raw['msg'] ?? 'OK').toString();
          //从 JSON 中取提示信息，后端可能返回 message 或 msg，如果都没有，就用默认 'OK'
          payload = raw.containsKey('data') ? raw['data'] : raw;
          //检查 JSON 对象里有没有 data 这个字段。
          //如果有，就用它；如果没有，就直接用整个 JSON 对象。
        } else {
          //如果返回的不是 Map（例如直接是字符串、列表），直接把原始返回内容当作 payload
          payload = raw;
        }

        if (businessCode == 0) {
          return MResponse.success(
            code: status,
            message: message,
            data: payload,
            raw: raw,
          );
        } else {
          return MResponse.fail(code: businessCode, message: message, raw: raw);
        }
      }

      return MResponse.fail(code: status, message: 'HTTP $status', raw: raw);
    } on DioException catch (e) {
      //DioExceptionType 分类处理：网络超时 / 请求取消 / HTTP 错误码
      final type = e.type;
      final status =
          e.response?.statusCode; //status 是 HTTP 状态码，例如 401、403、404、500。
      final raw = e.response?.data; //raw 是服务器返回的原始数据（JSON 或文本），用于调试。

      //取消请求
      if (type == DioExceptionType.cancel) {
        return MResponse.fail(code: -3, message: '请求已取消', raw: raw);
      }
      //网络超时
      //如果是网络超时，通常是连接超时、发送超时或接收超时。
      if (type == DioExceptionType.connectionTimeout ||
          type == DioExceptionType.sendTimeout ||
          type == DioExceptionType.receiveTimeout) {
        return MResponse.fail(code: -1, message: '网络超时', raw: raw);
      }
      //HTTP 错误码处理
      if (status != null) {
        switch (status) {
          case 401:
            return MResponse.fail(code: 401, message: '未授权（401）', raw: raw);
          case 403:
            return MResponse.fail(code: 403, message: '禁止访问（403）', raw: raw);
          case 404:
            return MResponse.fail(code: 404, message: '未找到（404）', raw: raw);
          case 500:
            return MResponse.fail(code: 500, message: '服务器错误（500）', raw: raw);
          default:
            return MResponse.fail(
              //其他状态码 → 默认返回 HTTP $status
              code: status,
              message: 'HTTP $status',
              raw: raw,
            );
        }
      }
      //兜底处理
      return MResponse.fail(code: -1, message: e.message ?? '网络异常', raw: raw);
    } catch (e) {
      return MResponse.fail(code: -4, message: '未知异常：$e');
    }
  }

  Future<MResponse?> get(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    return _request('GET', path, queryParams: queryParams);
  }

  Future<MResponse?> post(String path, {Map<String, dynamic>? data}) async {
    return _request('POST', path, data: data);
  }

  Future<MResponse?> put(String path, {Map<String, dynamic>? data}) async {
    return _request('PUT', path, data: data);
  }

  Future<MResponse?> delete(String path, {Map<String, dynamic>? data}) async {
    return _request('DELETE', path, data: data);
  }

  Future<MResponse?> privateGet(
    String path, {
    Map<String, String>? queryParams,
  }) async {
    return _request('GET', path, queryParams: queryParams, isPrivate: true);
  }

  Future<MResponse?> privatePost(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    return _request('POST', path, data: data, isPrivate: true);
  }

  Future<MResponse?> privatePut(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    return _request('PUT', path, data: data, isPrivate: true);
  }

  Future<MResponse?> privateDelete(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    return _request('DELETE', path, data: data, isPrivate: true);
  }

  // Future<MResponse<T?>> getParsed<T>(
  //   String path, {
  //   Map<String, String>? queryParams,
  //   required T Function(dynamic json) parse,
  //   bool isPrivate = false,
  // }) async {
  //   final res = await _request(
  //     'GET',
  //     path,
  //     queryParams: queryParams,
  //     isPrivate: isPrivate,
  //   );
  //   if (!res.ok)
  //     return MResponse.fail(code: res.code, message: res.message, raw: res.raw);
  //   try {
  //     final data = parse(res.data);
  //     return MResponse.success(
  //       code: res.code,
  //       message: res.message,
  //       data: data,
  //       raw: res.raw,
  //     );
  //   } catch (e) {
  //     return MResponse.fail(code: -2, message: '解码失败：$e', raw: res.raw);
  //   }
  // }

  // Future<MResponse<T?>> postParsed<T>(
  //   String path, {
  //   Map<String, dynamic>? data,
  //   required T Function(dynamic json) parse,
  //   bool isPrivate = false,
  // }) async {
  //   final res = await _request('POST', path, data: data, isPrivate: isPrivate);
  //   if (!res.ok)
  //     return MResponse.fail(code: res.code, message: res.message, raw: res.raw);
  //   try {
  //     final parsed = parse(res.data);
  //     return MResponse.success(
  //       code: res.code,
  //       message: res.message,
  //       data: parsed,
  //       raw: res.raw,
  //     );
  //   } catch (e) {
  //     return MResponse.fail(code: -2, message: '解码失败：$e', raw: res.raw);
  //   }
  // }
}
