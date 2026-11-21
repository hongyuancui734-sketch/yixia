import '../localization.dart';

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
      throw ServiceFailure(copy.syncReadFailed((result.status).toString()));
    }
    if (result.etag == null || result.etag!.startsWith('W/')) {
      throw ServiceFailure(copy.syncStrongEtagRequired);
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
      throw ServiceFailure(copy.syncConflict);
    }
    if (![200, 201, 204].contains(result.status)) {
      throw ServiceFailure(copy.syncWriteFailed((result.status).toString()));
    }
  }

  void close() => http.close();
}
