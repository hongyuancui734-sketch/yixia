import 'vault_item.dart';
import 'templates.dart';

class PasswordIssue {
  const PasswordIssue(this.item, {required this.reused});
  final VaultItem item;
  final bool reused;
}

/// Ephemeral local check: never index, persist, log or return password values.
List<PasswordIssue> passwordHealth(List<VaultItem> items) {
  final passwords = <String, Set<String>>{};
  final values = <String, Set<String>>{};
  for (final item in items) {
    final selected = item.displayFields.entries
        .where(
          (entry) =>
              item.fieldSpec(entry.key)?.autofillRole == AutofillRole.password,
        )
        .map((entry) => entry.value)
        .where((value) => value.isNotEmpty)
        .toSet();
    values[item.id] = selected;
    for (final value in selected) {
      passwords.putIfAbsent(value, () => <String>{}).add(item.id);
    }
  }
  return [
    for (final item in items)
      if (values[item.id]!.any((v) => passwords[v]!.length > 1))
        PasswordIssue(item, reused: true)
      else if (values[item.id]!.any(
        (v) => v.length < 12 || v.split('').toSet().length < 4,
      ))
        PasswordIssue(item, reused: false),
  ];
}
