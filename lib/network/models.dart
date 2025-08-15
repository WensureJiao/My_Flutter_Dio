class MResponse<T> {
  final bool ok;
  final int code;
  final String message;
  final T? data;
  final dynamic raw;

  MResponse._({
    required this.ok,
    required this.code,
    required this.message,
    this.data,
    this.raw,
  });

  factory MResponse.success({
    required int code,
    required String message,
    T? data,
    dynamic raw,
  }) {
    return MResponse._(
      ok: true,
      code: code,
      message: message,
      data: data,
      raw: raw,
    );
  }

  factory MResponse.fail({
    required int code,
    required String message,
    T? data,
    dynamic raw,
  }) {
    return MResponse._(
      ok: false,
      code: code,
      message: message,
      data: data,
      raw: raw,
    );
  }
}
//两个工厂构造方法 success 和 fail 分别用来快速创建成功和失败的响应对象。