import 'dart:convert';
import 'dart:typed_data';

import 'backup_service.dart';
import 'secure_http.dart';

class RemoteSnapshot {
  const RemoteSnapshot(this.snapshot, this.etag);
  final VaultSnapshot? snapshot;
  final String? etag;
}

class SyncService {
  SyncService(this.backup, {SecureHttp? http}) : http = http ?? SecureHttp();
  final BackupService backup;
  final SecureHttp http;
  Map<String, String> headers(String user, String password) => {
    'Authorization': 'Basic ${base64Encode(utf8.encode('$user:$password'))}',
  };
  Future<RemoteSnapshot> fetch(
    String url,
    String user,
    String token,
    String passphrase,
  ) async {
    final result = await http.request(
      'GET',
      SecureHttp.endpoint(url),
      headers: headers(user, token),
      maxBytes: BackupService.maxFileBytes,
    );
    if (result.status == 404) return const RemoteSnapshot(null, null);
    if (result.status != 200) {
      throw ServiceFailure('同步读取失败（${result.status}），请检查地址和 WebDAV 授权。');
    }
    if (result.etag == null || result.etag!.startsWith('W/')) {
      throw const ServiceFailure('服务器必须提供强 ETag 才能安全同步，请更换 WebDAV 配置。');
    }
    return RemoteSnapshot(
      await backup.decrypt(result.bytes, passphrase),
      result.etag,
    );
  }

  Future<void> push(
    String url,
    String user,
    String token,
    Uint8List ciphertext,
    String? etag,
  ) async {
    final result = await http.request(
      'PUT',
      SecureHttp.endpoint(url),
      headers: {
        ...headers(user, token),
        'Content-Type': 'application/octet-stream',
        if (etag == null) 'If-None-Match': '*' else 'If-Match': etag,
      },
      body: ciphertext,
      maxBytes: 65536,
    );
    if (result.status == 412 || result.status == 409) {
      throw const ServiceFailure('远端已被另一台设备更新，请重新同步。本地资料未改动。');
    }
    if (![200, 201, 204].contains(result.status)) {
      throw ServiceFailure('同步写入失败（${result.status}），本地资料未改动。');
    }
  }

  void close() => http.close();
}
