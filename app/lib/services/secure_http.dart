import '../localization.dart';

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
      throw ServiceFailure(copy.networkInvalidContent);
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
      throw ServiceFailure(copy.networkInvalidEndpoint);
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
    if (_closed) throw ServiceFailure(copy.networkSessionEnded);
    try {
      return await (() async {
        final request = await _client.openUrl(method, uri);
        request.followRedirects = false;
        headers.forEach(request.headers.set);
        if (body != null) request.add(body);
        final response = await request.close();
        if (response.contentLength > maxBytes) {
          throw ServiceFailure(copy.networkResponseTooLarge);
        }
        final builder = BytesBuilder(copy: false);
        await for (final chunk in response) {
          if (builder.length + chunk.length > maxBytes) {
            throw ServiceFailure(copy.networkResponseTooLarge);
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
      throw ServiceFailure(copy.networkTimeout);
    } catch (_) {
      throw ServiceFailure(copy.networkConnectionFailed);
    }
  }

  void close() {
    _closed = true;
    _client.close(force: true);
  }
}
