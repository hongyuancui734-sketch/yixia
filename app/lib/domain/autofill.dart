import 'dart:io';

import 'templates.dart';
import 'vault_item.dart';

/// Small embedded suffix list. IPv4 addresses are matched exactly.
String normalizedHost(String value) {
  final text = value.trim().toLowerCase();
  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.host.isEmpty) {
    return '';
  }
  final host = uri.host.replaceFirst(RegExp(r'\.$'), '');
  if (InternetAddress.tryParse(host) != null) return host;
  if (!RegExp(r'^[a-z0-9\u0080-\uffff.-]+$').hasMatch(host) ||
      host
          .split('.')
          .any((p) => p.isEmpty || p.startsWith('-') || p.endsWith('-'))) {
    return '';
  }
  return host;
}

String registrableDomain(String value) {
  final host = normalizedHost(value);
  if (host.isEmpty || InternetAddress.tryParse(host) != null) return host;
  final parts = host.split('.');
  const suffixes = {
    'com.cn',
    'net.cn',
    'org.cn',
    'gov.cn',
    'edu.cn',
    'ac.cn',
    'co.uk',
    'org.uk',
    'ac.uk',
    'gov.uk',
    'com.hk',
    'com.tw',
    'com.au',
    'net.au',
    'co.jp',
    'co.kr',
    'co.nz',
    'com.sg',
    'github.io',
    'appspot.com',
    'pages.dev',
    'vercel.app',
    'netlify.app',
  };
  final suffixLength =
      parts.length >= 2 &&
          suffixes.contains(parts.sublist(parts.length - 2).join('.'))
      ? 2
      : 1;
  if (parts.length <= suffixLength) return '';
  return parts.sublist(parts.length - suffixLength - 1).join('.');
}

bool sameWebsite(String a, String b) {
  final left = registrableDomain(a), right = registrableDomain(b);
  return left.isNotEmpty && left == right;
}

String roleName(AutofillRole role) => switch (role) {
  AutofillRole.ccNumber => 'cc-number',
  AutofillRole.ccCsc => 'cc-csc',
  AutofillRole.ccExp => 'cc-exp',
  AutofillRole.ccName => 'cc-name',
  _ => role.name,
};

/// References only: never put field values, usernames or passwords in metadata.
class AutofillAssociation {
  const AutofillAssociation({
    required this.packageAppId,
    required this.domain,
    required this.role,
    required this.itemId,
    required this.fieldKey,
  });
  final String packageAppId, domain, role, itemId, fieldKey;
  Map<String, dynamic> toJson() => {
    'kind': 'metadata',
    'packageAppId': packageAppId,
    'domain': domain,
    'role': role,
    'itemId': itemId,
    'fieldKey': fieldKey,
  };
  factory AutofillAssociation.fromJson(Map<String, dynamic> json) =>
      AutofillAssociation(
        packageAppId: json['packageAppId'] as String,
        domain: json['domain'] as String,
        role: json['role'] as String,
        itemId: json['itemId'] as String,
        fieldKey: json['fieldKey'] as String,
      );
  bool sourceMatches(String package, String website) => packageAppId.isNotEmpty
      ? packageAppId == package
      : domain.isNotEmpty && domain == registrableDomain(website);
}

enum AutofillMatch { associated, history, website, similar, frequent }

class AutofillCandidate {
  const AutofillCandidate(
    this.item,
    this.fields,
    this.match, {
    this.packagePriority = false,
  });
  final VaultItem item;

  /// Wire role -> actual persisted field key. Values are obtained only on fill.
  final Map<String, String> fields;
  final AutofillMatch match;
  final bool packagePriority;
}

List<AutofillCandidate> autofillCandidates(
  Iterable<VaultItem> items, {
  required Set<String> roles,
  required String package,
  required String domain,
  List<AutofillAssociation> associations = const [],
  Set<String> history = const {},
}) {
  final result = <AutofillCandidate>[];
  for (final item in items) {
    final fields = <String, String>{};
    for (final entry in item.fields.entries) {
      final spec = item.fieldSpec(entry.key);
      if (spec == null || entry.value.isEmpty) continue;
      final role = roleName(spec.autofillRole);
      if (roles.contains(role)) fields.putIfAbsent(role, () => entry.key);
    }
    if (fields.isEmpty) continue;
    var associated = false;
    var learnedPackage = false;
    for (final link in associations.where(
      (a) => a.itemId == item.id && a.sourceMatches(package, domain),
    )) {
      if (roles.contains(link.role) &&
          item.fields[link.fieldKey]?.isNotEmpty == true &&
          roleName(
                item.fieldSpec(link.fieldKey)?.autofillRole ??
                    AutofillRole.none,
              ) ==
              link.role) {
        fields[link.role] = link.fieldKey;
        associated = true;
        learnedPackage |= link.packageAppId.isNotEmpty;
      }
    }
    final packageMatch = item.fields.entries.any(
      (e) =>
          item.fieldSpec(e.key)?.autofillRole == AutofillRole.packageName &&
          package.isNotEmpty &&
          e.value.split(RegExp(r'[\s,;]+')).contains(package),
    );
    final websiteMatch = item.fields.entries.any(
      (e) =>
          [
            AutofillRole.website,
            AutofillRole.relatedWebsites,
          ].contains(item.fieldSpec(e.key)?.autofillRole) &&
          e.value
              .split(RegExp(r'[\s,;]+'))
              .any((url) => sameWebsite(url, domain)),
    );
    final host = registrableDomain(domain);
    final similar =
        host.isNotEmpty &&
        item.title.toLowerCase().contains(host.split('.').first);
    result.add(
      AutofillCandidate(
        item,
        fields,
        associated || packageMatch
            ? AutofillMatch.associated
            : history.contains(item.id)
            ? AutofillMatch.history
            : websiteMatch
            ? AutofillMatch.website
            : similar
            ? AutofillMatch.similar
            : AutofillMatch.frequent,
        packagePriority: learnedPackage || packageMatch,
      ),
    );
  }
  result.sort((a, b) {
    if (a.packagePriority != b.packagePriority) {
      return a.packagePriority ? -1 : 1;
    }
    final rank = a.match.index.compareTo(b.match.index);
    return rank != 0 ? rank : a.item.title.compareTo(b.item.title);
  });
  return result;
}

/// One delivery permits one question, never an implicit positive outcome.
class AutofillLoginAttempt {
  AutofillLoginAttempt(this.references);
  final List<AutofillAssociation> references;
  bool _asked = false, _answered = false;
  bool beginQuestion() {
    if (_asked) return false;
    _asked = true;
    return true;
  }

  List<AutofillAssociation> answer({required bool confirmed}) {
    if (!_asked || _answered) return const [];
    _answered = true;
    return confirmed ? List.unmodifiable(references) : const [];
  }
}
