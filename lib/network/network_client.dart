import 'dart:convert';
import 'package:dio/dio.dart';

import 'models.dart';

// HTTP/网络常量
const int UNKNOWN_HTTP_STATUS = 0;
const int HTTP_UNAUTHORIZED = 401;
const int HTTP_FORBIDDEN = 403;
const int HTTP_NOT_FOUND = 404;
const int HTTP_SERVER_ERROR = 500;

const int NETWORK_TIMEOUT = -1;
const int NETWORK_CANCEL = -3;
const int NETWORK_UNKNOWN = -4;

const int BUSINESS_SUCCESS = 0;

class NetworkClient {
  final Dio _dio;

  NetworkClient({
    required String baseUrl,
    List<Interceptor>? interceptors,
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
    if (interceptors != null && interceptors.isNotEmpty) {
      _dio.interceptors.addAll(interceptors);
    }
  }

  Dio get dio => _dio;

  /// 核心请求方法，支持泛型解析
  Future<MResponse<T>> _request<T>(
    String method,
    String path, {
    Map<String, String>? queryParams,
    Map<String, dynamic>? data,
    bool isPrivate = false,
    T Function(dynamic json)? parse,
  }) async {
    try {
      final res = await _dio.request(
        path,
        data: data,
        queryParameters: queryParams,
        options: Options(method: method, extra: {'private': isPrivate}),
      );

      final status = res.statusCode ?? UNKNOWN_HTTP_STATUS;
      dynamic raw = res.data;
      T? payload;

      if (raw is String) {
        try {
          raw = json.decode(raw);
        } catch (_) {}
      }

      if (parse != null) {
        try {
          payload = parse(raw);
        } catch (e) {
          return MResponse.fail(code: -2, message: '解析失败：$e', raw: raw);
        }
      } else {
        payload = raw as T?;
      }

      return MResponse.success(
        code: status,
        message: 'OK',
        data: payload,
        raw: raw,
      );
    } on DioException catch (e) {
      final type = e.type;
      final status = e.response?.statusCode;
      final raw = e.response?.data;

      if (type == DioExceptionType.cancel) {
        return MResponse.fail(code: NETWORK_CANCEL, message: '请求已取消', raw: raw);
      }
      if (type == DioExceptionType.connectionTimeout ||
          type == DioExceptionType.sendTimeout ||
          type == DioExceptionType.receiveTimeout) {
        return MResponse.fail(code: NETWORK_TIMEOUT, message: '网络超时', raw: raw);
      }
      if (status != null) {
        switch (status) {
          case HTTP_UNAUTHORIZED:
            return MResponse.fail(
              code: HTTP_UNAUTHORIZED,
              message: '未授权（401）',
              raw: raw,
            );
          case HTTP_FORBIDDEN:
            return MResponse.fail(
              code: HTTP_FORBIDDEN,
              message: '禁止访问（403）',
              raw: raw,
            );
          case HTTP_NOT_FOUND:
            return MResponse.fail(
              code: HTTP_NOT_FOUND,
              message: '未找到（404）',
              raw: raw,
            );
          case HTTP_SERVER_ERROR:
            return MResponse.fail(
              code: HTTP_SERVER_ERROR,
              message: '服务器错误（500）',
              raw: raw,
            );
          default:
            return MResponse.fail(
              code: status,
              message: 'HTTP $status',
              raw: raw,
            );
        }
      }
      return MResponse.fail(
        code: NETWORK_UNKNOWN,
        message: e.message ?? '网络异常',
        raw: raw,
      );
    } catch (e) {
      return MResponse.fail(code: NETWORK_UNKNOWN, message: '未知异常：$e');
    }
  }

  /// 泛型 GET
  Future<MResponse<T>> get<T>(
    String path, {
    Map<String, String>? queryParams,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('GET', path, queryParams: queryParams, parse: parse);
  }

  /// 泛型 POST
  Future<MResponse<T>> post<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('POST', path, data: data, parse: parse);
  }

  /// 泛型 PUT
  Future<MResponse<T>> put<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('PUT', path, data: data, parse: parse);
  }

  /// 泛型 DELETE
  Future<MResponse<T>> delete<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('DELETE', path, data: data, parse: parse);
  }

  /// 私有请求泛型 GET
  Future<MResponse<T>> privateGet<T>(
    String path, {
    Map<String, String>? queryParams,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>(
      'GET',
      path,
      queryParams: queryParams,
      parse: parse,
      isPrivate: true,
    );
  }

  /// 私有请求泛型 POST
  Future<MResponse<T>> privatePost<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('POST', path, data: data, parse: parse, isPrivate: true);
  }

  /// 私有请求泛型 PUT
  Future<MResponse<T>> privatePut<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>('PUT', path, data: data, parse: parse, isPrivate: true);
  }

  /// 私有请求泛型 DELETE
  Future<MResponse<T>> privateDelete<T>(
    String path, {
    Map<String, dynamic>? data,
    T Function(dynamic json)? parse,
  }) {
    return _request<T>(
      'DELETE',
      path,
      data: data,
      parse: parse,
      isPrivate: true,
    );
  }
}
