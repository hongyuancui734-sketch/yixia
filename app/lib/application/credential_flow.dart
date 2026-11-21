import '../data/vault_repository.dart';
import '../domain/credentials.dart';
import '../domain/vault_item.dart';
import '../domain/templates.dart';
import '../platform/credential_bridge.dart';

/// Repository lifetime/lock checks occur after every platform await and before
/// final delivery. A failed write never produces a successful CM response.
class CredentialFlow {
  CredentialFlow(this.vault, this.request);
  final VaultRepository vault;
  final Map<String, dynamic> request;
  bool completed = false;
  List<Map<String, dynamic>> get options => (request['options'] as List)
      .map((v) => Map<String, dynamic>.from(v as Map))
      .toList();
  List<VaultItem> candidates(Map<String, dynamic> option) {
    if (option['type'] == 'public-key') {
      return vault.passkeys(
        option['rpId'] as String,
        allowedIds: (option['credentialIds'] as List? ?? []).cast<String>(),
      );
    }
    return credentialPasswords(
      vault.items,
      option,
      vault.autofillAssociations,
    ).map((c) => c.item).toList();
  }

  Future<void> enumerate() async {
    final entries = <Map<String, String>>[];
    for (final option in options) {
      for (final item in candidates(option)) {
        final username = option['type'] == 'public-key'
            ? PasskeyRecord(item).username
            : item.fields.entries
                  .firstWhere(
                    (e) =>
                        item.fieldSpec(e.key)?.autofillRole ==
                        AutofillRole.username,
                  )
                  .value;
        entries.add({
          'optionId': option['id'] as String,
          'itemId': item.id,
          'username': username,
        });
      }
    }
    vault.items; // Lock check immediately before the platform response.
    await CredentialBridge.enumerate(entries.take(500).toList());
    completed = true;
  }

  VaultItem passwordDraft() {
    final option = options.single;
    final origin = option['origin'] as String? ?? '';
    return VaultItem(
      id: vault.newId(),
      title: origin.isNotEmpty
          ? Uri.parse(origin).host
          : option['package'] as String,
      kind: ItemKind.account,
      template: 'web_account',
      fields: Templates.byId('web_account').canonicalFields({
        '账号': option['username'] as String,
        '密码': option['password'] as String,
        if (origin.isNotEmpty) '网站': origin,
        '应用包名': option['package'] as String,
      }),
    );
  }

  Future<void> savePassword(VaultItem item) async {
    if (completed) return;
    if (item.template != 'web_account' ||
        (item.displayFields['账号'] ?? '').isEmpty ||
        (item.displayFields['密码'] ?? '').isEmpty) {
      throw const FormatException('password');
    }
    vault.save(item);
    await CredentialBridge.complete();
    completed = true;
  }

  Future<void> createPasskey() async {
    if (completed) return;
    final option = options.single;
    if (candidates(option).isNotEmpty &&
        (option['credentialIds'] as List? ?? []).isNotEmpty) {
      throw const FormatException('excluded_credential');
    }
    final result = await CredentialBridge.prepare();
    final item = PasskeyRecord.fromPlatform(
      vault.newId(),
      result,
      DateTime.now(),
    );
    if (item.fields[PasskeyFields.rpId] != option['rpId'] ||
        item.fields[PasskeyFields.username] != option['username']) {
      throw const FormatException('credential_response');
    }
    vault.createPasskey(item);
    await CredentialBridge.complete();
    completed = true;
  }

  Future<void> select(VaultItem selected) async {
    if (completed) return;
    final option = options.single;
    if (!candidates(option).any((i) => i.id == selected.id) ||
        request['itemId'] != selected.id) {
      throw const FormatException('credential_selection');
    }
    final item = vault.byId(selected.id);
    if (option['type'] == 'public-key') {
      final record = PasskeyRecord(item);
      final prepared = await CredentialBridge.prepare(record.toPlatform());
      vault.advancePasskeyCounter(
        item.id,
        record.counter,
        (prepared['counter'] as num).toInt(),
      );
      await CredentialBridge.complete();
    } else {
      final fields = credentialPasswords(
        [item],
        option,
        vault.autofillAssociations,
      ).single.fields;
      vault.items;
      await CredentialBridge.complete(
        username: item.fields[fields['username']],
        password: item.fields[fields['password']],
      );
    }
    completed = true;
  }
}
