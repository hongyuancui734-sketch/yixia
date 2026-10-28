import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class ServiceFailure implements Exception {
  const ServiceFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class HttpResult {
  const HttpResult(this.status, this.bytes, this.etag);
  final int status;
  final Uint8List bytes;
  final String? etag;
  Map<String, dynamic> json() {
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const ServiceFailure('服务返回的内容格式不正确。');
    }
  }
}

/// Reject cleartext endpoints, user-info credentials, redirects and oversized bodies.
/// Never include server bodies, request headers or exception text in error messages.
class SecureHttp {
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);
  bool _closed = false;
  static Uri endpoint(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment) {
      throw const ServiceFailure('请输入不含用户名、密码或片段的 HTTPS 地址。');
    }
    return uri;
  }

  Future<HttpResult> request(
    String method,
    Uri uri, {
    Map<String, String> headers = const {},
    List<int>? body,
    int maxBytes = 4 * 1024 * 1024,
  }) async {
    endpoint(uri.toString());
    if (_closed) throw const ServiceFailure('会话已结束，请重新操作。');
    try {
      return await (() async {
        final request = await _client.openUrl(method, uri);
        request.followRedirects = false;
        headers.forEach(request.headers.set);
        if (body != null) request.add(body);
        final response = await request.close();
        if (response.contentLength > maxBytes) {
          throw const ServiceFailure('响应过大，已停止读取。');
        }
        final builder = BytesBuilder(copy: false);
        await for (final chunk in response) {
          if (builder.length + chunk.length > maxBytes) {
            throw const ServiceFailure('响应过大，已停止读取。');
          }
          builder.add(chunk);
        }
        return HttpResult(
          response.statusCode,
          builder.takeBytes(),
          response.headers.value('etag'),
        );
      })().timeout(const Duration(seconds: 90));
    } on ServiceFailure {
      rethrow;
    } on TimeoutException {
      close();
      throw const ServiceFailure('连接超时，请检查网络后重试。');
    } catch (_) {
      throw const ServiceFailure('网络连接失败，请检查地址、网络或授权。');
    }
  }

  void close() {
    _closed = true;
    _client.close(force: true);
  }
}
