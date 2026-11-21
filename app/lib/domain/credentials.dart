import 'dart:convert';

import 'autofill.dart';
import 'templates.dart';
import 'vault_item.dart';

/// Vault record keys are persisted schema names, never translated ARB keys.
abstract final class PasskeyFields {
  static const template = 'passkey';
  static const rpId = '网站';
  static const username = '账号';
  static const userHandle = '用户句柄';
  static const credentialId = '凭据标识';
  static const publicKey = '公钥';
  static const privateKey = '私钥';
  static const counter = '签名计数器';
  static const created = '创建时间';
  static const secrets = {
    userHandle,
    credentialId,
    publicKey,
    privateKey,
    counter,
  };
}

class PasskeyRecord {
  PasskeyRecord(this.item) {
    if (item.template != PasskeyFields.template ||
        rpId.isEmpty ||
        normalizedHost(rpId) != rpId ||
        username.isEmpty ||
        counter < 0 ||
        counter > 0xffffffff ||
        DateTime.tryParse(item.fields[PasskeyFields.created] ?? '') == null) {
      throw const FormatException('passkey');
    }
    for (final key in [
      PasskeyFields.userHandle,
      PasskeyFields.credentialId,
      PasskeyFields.publicKey,
      PasskeyFields.privateKey,
    ]) {
      final bytes = base64Url.decode(
        base64Url.normalize(item.fields[key] ?? ''),
      );
      if (bytes.isEmpty ||
          (key == PasskeyFields.userHandle && bytes.length > 64)) {
        throw const FormatException('passkey');
      }
    }
  }
  final VaultItem item;
  String get rpId => item.fields[PasskeyFields.rpId] ?? '';
  String get username => item.fields[PasskeyFields.username] ?? '';
  String get credentialId => item.fields[PasskeyFields.credentialId] ?? '';
  int get counter =>
      int.tryParse(item.fields[PasskeyFields.counter] ?? '') ?? -1;
  Map<String, dynamic> toPlatform() => {
    'rpId': rpId,
    'username': username,
    'credentialId': credentialId,
    'userHandle': item.fields[PasskeyFields.userHandle],
    'publicKey': item.fields[PasskeyFields.publicKey],
    'privateKey': item.fields[PasskeyFields.privateKey],
    'counter': counter,
  };
  static VaultItem fromPlatform(
    String id,
    Map<String, dynamic> data,
    DateTime now,
  ) {
    final item = VaultItem(
      id: id,
      title: data['rpId'] as String,
      kind: ItemKind.account,
      template: PasskeyFields.template,
      fields: {
        PasskeyFields.rpId: data['rpId'] as String,
        PasskeyFields.username: data['username'] as String,
        PasskeyFields.userHandle: data['userHandle'] as String,
        PasskeyFields.credentialId: data['credentialId'] as String,
        PasskeyFields.publicKey: data['publicKey'] as String,
        PasskeyFields.privateKey: data['privateKey'] as String,
        PasskeyFields.counter: (data['counter'] as num).toInt().toString(),
        PasskeyFields.created: now.toUtc().toIso8601String(),
      },
    );
    PasskeyRecord(item);
    return item;
  }
}

/// Passwords share the Autofill role registry and learned references. Unrelated
/// credentials are never disclosed to the requesting application/system sheet.
List<AutofillCandidate> credentialPasswords(
  Iterable<VaultItem> items,
  Map<String, dynamic> option,
  List<AutofillAssociation> associations,
) {
  final package = option['package'] as String? ?? '';
  final origin = option['origin'] as String? ?? '';
  final allowed = (option['allowedUsers'] as List? ?? []).cast<String>();
  return autofillCandidates(
    items.where((i) => i.template != PasskeyFields.template).toList(),
    roles: {'username', 'password'},
    package: package,
    domain: origin,
    associations: associations,
  ).where((c) {
    if (!c.fields.containsKey('username') ||
        !c.fields.containsKey('password')) {
      return false;
    }
    final username = c.item.fields[c.fields['username']]!;
    if (allowed.isNotEmpty && !allowed.contains(username)) return false;
    if (origin.isNotEmpty) {
      return c.item.fields.entries.any(
        (e) =>
            c.item.fieldSpec(e.key)?.autofillRole == AutofillRole.website &&
            sameWebsite(origin, e.value),
      );
    }
    return package.isNotEmpty &&
        (associations.any(
              (a) => a.packageAppId == package && a.itemId == c.item.id,
            ) ||
            c.item.fields.entries.any(
              (e) =>
                  c.item.fieldSpec(e.key)?.autofillRole ==
                      AutofillRole.packageName &&
                  e.value.split(RegExp(r'[\s,，;；]+')).contains(package),
            ));
  }).toList();
}
