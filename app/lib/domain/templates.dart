import '../localization.dart';
import 'vault_item.dart';

enum FieldType {
  text,
  password,
  number,
  cardNumber,
  expiry,
  date,
  phone,
  email,
  url,
  multiline,
  singleChoice,
  identityNumber,
  dateRange,
}

enum AutofillRole {
  none,
  username,
  password,
  website,
  packageName,
  relatedWebsites,
  otp,
  ccNumber,
  ccCsc,
  ccExp,
  ccName,
  phone,
  email,
}

/// Labels and choices are persisted data keys/values, never localization keys.
class FieldSpec {
  const FieldSpec(
    this.label, {
    this.type = FieldType.text,
    this.aliases = const [],
    this.required = false,
    this.sensitive = false,
    this.copyable = true,
    this.searchable = true,
    this.more = false,
    this.options = const [],
    this.suggestions = const [],
    this.defaultValue,
    this.autofillRole = AutofillRole.none,
  });
  final String label;
  final FieldType type;
  final List<String> aliases, options, suggestions;
  final bool required, sensitive, copyable, searchable, more;
  final String? defaultValue;
  final AutofillRole autofillRole;
  bool accepts(String key) =>
      label == key || aliases.any((a) => a.toLowerCase() == key.toLowerCase());
  bool get secret => sensitive || type == FieldType.password;
  String? get hint => switch (type) {
    FieldType.expiry => copy.templateExpiryHint,
    FieldType.date => copy.templateDateHint,
    FieldType.dateRange => copy.templateRangeHint,
    FieldType.url => copy.templateDomainHint,
    _ => label == '安全码' ? copy.templateCvvHint : null,
  };

  String normalize(String value) {
    if (type == FieldType.cardNumber) return digits(value);
    if (type == FieldType.phone) return value.replaceAll(RegExp(r'[\s-]'), '');
    if (type == FieldType.expiry) return normalizeExpiry(value);
    if (type == FieldType.identityNumber) {
      return value.replaceAll(RegExp(r'\s'), '').toUpperCase();
    }
    if (label == '护照号码') {
      return value.replaceAll(RegExp(r'\s'), '').toUpperCase();
    }
    if (label == '姓名拼音' || label == '准驾车型') return value.trim().toUpperCase();
    if (type == FieldType.url) {
      return value
          .split('\n')
          .map((line) {
            final text = line.trim();
            return text.isEmpty ||
                    text.contains('://') ||
                    RegExp(r'^[a-zA-Z][\w+.-]*:').hasMatch(text)
                ? text
                : 'https://$text';
          })
          .join('\n');
    }
    // Credential values and SSIDs are exact, including leading/trailing spaces.
    if (secret ||
        label == '账号' ||
        label == '网络名称' ||
        label == '管理员账号' ||
        type == FieldType.multiline ||
        type == FieldType.email) {
      return value;
    }
    return value.trim();
  }

  String display(String value) {
    if (type == FieldType.cardNumber &&
        RegExp(r'^[\d\s-]+$').hasMatch(value) &&
        digits(value).isNotEmpty) {
      return group(digits(value), 4);
    }
    if (type == FieldType.phone) {
      final clean = value.replaceAll(RegExp(r'[\s-]'), '');
      final local = clean.startsWith('+86') ? clean.substring(3) : clean;
      if (RegExp(r'^1\d{10}$').hasMatch(local)) {
        return '${clean.startsWith('+86') ? '+86 ' : ''}${local.substring(0, 3)} ${local.substring(3, 7)} ${local.substring(7)}';
      }
    }
    if (type == FieldType.identityNumber &&
        RegExp(r'^\d{17}[\dXx]$').hasMatch(value)) {
      return '${value.substring(0, 6)} ${value.substring(6, 14)} ${value.substring(14)}';
    }
    if (type == FieldType.expiry) return normalizeExpiry(value);
    return value;
  }

  String? validate(String value) {
    if (value.trim().isEmpty) return required ? copy.templateRequired : null;
    final v = normalize(value);
    if (label == '安全码' && !RegExp(r'^\d{3,4}$').hasMatch(v)) {
      return copy.templateCvvInvalid;
    }
    return switch (type) {
      FieldType.cardNumber when !RegExp(r'^\d{13,19}$').hasMatch(v) =>
        copy.templateCardLength,
      FieldType.expiry when !RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(v) =>
        copy.templateExpiryInvalid,
      FieldType.email when !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v) =>
        copy.templateEmailInvalid,
      FieldType.url when v.split('\n').any((line) => !validWebsite(line)) =>
        copy.templateUrlInvalid,
      FieldType.date when parseDate(v) == null => copy.templateDateInvalid,
      FieldType.dateRange when !validDateRange(v) => copy.templateRangeInvalid,
      FieldType.identityNumber when !validIdentityShape(v) =>
        copy.templateIdInvalid,
      _ =>
        label == '应用包名' &&
                v
                    .split('\n')
                    .any(
                      (line) =>
                          !RegExp(r'^[a-zA-Z]\w*(?:\.[a-zA-Z]\w*)+$')
                              .hasMatch(line),
                    )
            ? copy.templatePackageInvalid
            : null,
    };
  }

  String? warning(String value) {
    if (value.isEmpty) return null;
    final v = normalize(value);
    if (type == FieldType.cardNumber && validate(v) == null && !luhn(v)) {
      return copy.templateLuhn;
    }
    if (type == FieldType.identityNumber) {
      if (RegExp(r'^\d{15}$').hasMatch(v)) return copy.templateIdLegacy;
      if (validIdentityShape(v) && !validIdentityChecksum(v)) {
        return copy.templateIdChecksum;
      }
    }
    if (type == FieldType.phone && !RegExp(r'^(?:\+86)?1\d{10}$').hasMatch(v)) {
      return copy.templatePhoneWarning;
    }
    if (label == '取款密码' && !RegExp(r'^\d{6}$').hasMatch(v)) {
      return copy.templatePinWarning;
    }
    if (label == '档案编号' && !RegExp(r'^\d{12}$').hasMatch(v)) {
      return copy.templateArchiveWarning;
    }
    if (type == FieldType.dateRange) {
      final dates = rangeDates(v);
      if (dates.length == 2 &&
          ![5, 10, 20].contains(dates.last.year - dates.first.year)) {
        return copy.templateRangeWarning;
      }
    }
    return null;
  }
}

String digits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');
String group(String value, int size) => [
  for (var i = 0; i < value.length; i += size)
    value.substring(i, i + size > value.length ? value.length : i + size),
].join(' ');
String normalizeExpiry(String value) {
  final v = value.trim();
  final yearFirst = RegExp(r'^(\d{4})[-/](\d{1,2})$').firstMatch(v);
  if (yearFirst != null) {
    return '${yearFirst[2]!.padLeft(2, '0')}/${yearFirst[1]!.substring(2)}';
  }
  final monthFirst = RegExp(r'^(\d{1,2})/(\d{4})$').firstMatch(v);
  if (monthFirst != null) {
    return '${monthFirst[1]!.padLeft(2, '0')}/${monthFirst[2]!.substring(2)}';
  }
  final n = digits(v);
  if (n.length == 4) return '${n.substring(0, 2)}/${n.substring(2)}';
  return v;
}

bool luhn(String number) {
  var sum = 0;
  var alternate = false;
  for (final c in number.split('').reversed) {
    var n = int.tryParse(c);
    if (n == null) return false;
    if (alternate) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    alternate = !alternate;
  }
  return number.isNotEmpty && sum % 10 == 0;
}

DateTime? parseDate(String value) {
  final m = RegExp(r'^(\d{4})[-.](\d{1,2})[-.](\d{1,2})$').firstMatch(value);
  if (m == null) return null;
  final y = int.parse(m[1]!);
  final month = int.parse(m[2]!);
  final day = int.parse(m[3]!);
  final d = DateTime(y, month, day);
  return d.year == y && d.month == month && d.day == day ? d : null;
}

List<DateTime> rangeDates(String value) =>
    RegExp(r'\d{4}[-.]\d{1,2}[-.]\d{1,2}')
        .allMatches(value)
        .map((m) => parseDate(m[0]!))
        .whereType<DateTime>()
        .toList();
bool validDateRange(String value) {
  if (value == '长期') return true;
  if (!RegExp(
    r'^\d{4}[-.]\d{1,2}[-.]\d{1,2}\s*(?:至|—|-|~)\s*(?:\d{4}[-.]\d{1,2}[-.]\d{1,2}|长期)$',
  ).hasMatch(value)) {
    return false;
  }
  final ds = rangeDates(value);
  return value.endsWith('长期')
      ? ds.length == 1
      : ds.length == 2 && ds.last.isAfter(ds.first);
}

bool validIdentityShape(String value) {
  if (RegExp(r'^\d{15}$').hasMatch(value)) {
    return parseDate(
          '19${value.substring(6, 8)}-${value.substring(8, 10)}-${value.substring(10, 12)}',
        ) !=
        null;
  }
  return RegExp(r'^\d{17}[0-9X]$').hasMatch(value) &&
      parseDate(
            '${value.substring(6, 10)}-${value.substring(10, 12)}-${value.substring(12, 14)}',
          ) !=
          null;
}

bool validIdentityChecksum(String value) {
  if (!RegExp(r'^\d{17}[0-9X]$').hasMatch(value)) return false;
  const weights = [7, 9, 10, 5, 8, 4, 2, 1, 6, 3, 7, 9, 10, 5, 8, 4, 2];
  const codes = '10X98765432';
  var sum = 0;
  for (var i = 0; i < 17; i++) {
    sum += int.parse(value[i]) * weights[i];
  }
  return codes[sum % 11] == value[17];
}

bool validWebsite(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.host.isEmpty) {
    return false;
  }
  final host = uri.host;
  return !RegExp(r'\s').hasMatch(host) &&
      host.contains('.') &&
      !host.startsWith('.') &&
      !host.endsWith('.') &&
      !host.contains('..');
}

String websiteHost(String value) {
  final v = value.trim();
  final uri = Uri.tryParse(v.contains('://') ? v : 'https://$v');
  return uri != null && validWebsite(uri.toString())
      ? uri.host.toLowerCase()
      : '';
}

/// Display-only abbreviation, never used for autofill matching.
String displayDomain(String value) {
  final host = websiteHost(value);
  final parts = host.split('.');
  if (parts.length < 3 || RegExp(r'^\d+(?:\.\d+){3}$').hasMatch(host)) {
    return host;
  }
  const twoLevel = [
    'com.cn',
    'net.cn',
    'org.cn',
    'gov.cn',
    'edu.cn',
    'co.uk',
    'com.hk',
  ];
  final suffix = parts.sublist(parts.length - 2).join('.');
  return parts
      .sublist(parts.length - (twoLevel.contains(suffix) ? 3 : 2))
      .join('.');
}

class ItemTemplate {
  const ItemTemplate(this.id, this.kind, this.fields);
  final String id;
  final ItemKind kind;
  final List<FieldSpec> fields;
  String get name => switch (id) {
    'passkey' => copy.credentialPasskey,
    'web_account' => copy.templateWebAccount,
    'email_account' => copy.templateEmailAccount,
    'bank_card' => copy.templateBankCard,
    'securities' => copy.templateSecurities,
    'payment' => copy.templatePayment,
    'cn_id_card' => copy.templateCnId,
    'passport' => copy.templatePassport,
    'driver_license' => copy.templateDriver,
    'social_card' => copy.templateSocial,
    'other_identity' => copy.templateOtherId,
    'wifi' => copy.templateWifi,
    'device' => copy.templateDevice,
    'note' => copy.templateNote,
    'recovery_codes' => copy.templateRecovery,
    _ => copy.templateCustom,
  };
  FieldSpec? field(String key) =>
      fields.where((f) => f.accepts(key)).firstOrNull;
  String canonicalKey(String key, String value, Map<String, String> source) {
    if (id == 'bank_card' && key == '开户行') {
      return RegExp('分行|支行').hasMatch(value) ? '开户支行' : '开户银行';
    }
    if ((id == 'web_account' || id == 'email_account') &&
        ['email', 'mail', '邮箱'].contains(key.toLowerCase())) {
      return source.keys.any((k) => field(k)?.label == '账号') ? '绑定邮箱' : '账号';
    }
    return field(key)?.label ?? key;
  }

  /// Pure display mapping. Conflicting aliases remain custom fields, not lost.
  Map<String, String> canonicalFields(Map<String, String> source) {
    final result = <String, String>{};
    for (final e in source.entries.where(
      (e) => fields.any((f) => f.label == e.key),
    )) {
      result[e.key] = e.value;
    }
    for (final e in source.entries) {
      final key = canonicalKey(e.key, e.value, source);
      if (!result.containsKey(key) || result[key] == e.value) {
        result[key] = e.value;
      } else {
        result[e.key] = e.value;
      }
    }
    return result;
  }

  Map<String, String> get defaults => {
    for (final f in fields)
      if (f.defaultValue != null) f.label: f.defaultValue!,
  };
  String suggestedTitle(Map<String, String> values) {
    final v = canonicalFields(values);
    if (id == 'bank_card') {
      final n = digits(v['卡号'] ?? '');
      if ((v['开户银行'] ?? '').isEmpty || n.length < 4) return '';
      return copy.templateBankTitle(
        v['开户银行']!,
        v['卡种'] ?? '借记卡',
        n.substring(n.length - 4),
      );
    }
    if (id == 'web_account' || id == 'email_account') {
      return displayDomain(v['网站'] ?? '').isNotEmpty
          ? displayDomain(v['网站']!)
          : (v['应用名称'] ?? v['账号'] ?? '');
    }
    final detail = switch (id) {
      'wifi' => v['网络名称'],
      'recovery_codes' => v['所属服务'],
      'note' => null,
      _ => v['姓名'] ?? v['机构名称'] ?? v['平台'] ?? v['设备名称'],
    };
    return detail == null || detail.trim().isEmpty
        ? ''
        : copy.templateNamedTitle(name, detail);
  }
}

const banks = [
  '工商银行',
  '建设银行',
  '农业银行',
  '中国银行',
  '交通银行',
  '邮储银行',
  '招商银行',
  '中信银行',
  '光大银行',
  '华夏银行',
  '民生银行',
  '广发银行',
  '平安银行',
  '兴业银行',
  '浦发银行',
  '浙商银行',
  '渤海银行',
  '恒丰银行',
  '北京银行',
  '上海银行',
  '江苏银行',
  '宁波银行',
];
const ethnicities = [
  '汉族',
  '蒙古族',
  '回族',
  '藏族',
  '维吾尔族',
  '苗族',
  '彝族',
  '壮族',
  '布依族',
  '朝鲜族',
  '满族',
  '侗族',
  '瑶族',
  '白族',
  '土家族',
  '哈尼族',
  '哈萨克族',
  '傣族',
  '黎族',
  '傈僳族',
  '佤族',
  '畲族',
  '高山族',
  '拉祜族',
  '水族',
  '东乡族',
  '纳西族',
  '景颇族',
  '柯尔克孜族',
  '土族',
  '达斡尔族',
  '仫佬族',
  '羌族',
  '布朗族',
  '撒拉族',
  '毛南族',
  '仡佬族',
  '锡伯族',
  '阿昌族',
  '普米族',
  '塔吉克族',
  '怒族',
  '乌孜别克族',
  '俄罗斯族',
  '鄂温克族',
  '德昂族',
  '保安族',
  '裕固族',
  '京族',
  '塔塔尔族',
  '独龙族',
  '鄂伦春族',
  '赫哲族',
  '门巴族',
  '珞巴族',
  '基诺族',
];
const _account = FieldSpec(
  '账号',
  aliases: ['用户名', '登录名', '登录账号', 'username', 'login', 'user', 'account'],
  autofillRole: AutofillRole.username,
);
const _password = FieldSpec(
  '密码',
  type: FieldType.password,
  aliases: ['登录密码', '口令', 'password', 'pwd', 'pass'],
  searchable: false,
  autofillRole: AutofillRole.password,
);
const _website = FieldSpec(
  '网站',
  type: FieldType.url,
  aliases: ['网址', '域名', '登录地址', '链接', 'url', 'website', 'site', 'domain'],
  autofillRole: AutofillRole.website,
);
const _note = FieldSpec(
  '备注',
  type: FieldType.multiline,
  copyable: false,
  more: true,
);
const _phone = FieldSpec(
  '绑定手机号',
  type: FieldType.phone,
  autofillRole: AutofillRole.phone,
  aliases: ['手机号', '手机', 'phone', 'mobile', 'tel'],
  more: true,
);
const _email = FieldSpec(
  '绑定邮箱',
  type: FieldType.email,
  autofillRole: AutofillRole.email,
  aliases: ['邮箱', 'email', 'mail'],
  more: true,
);
const _name = FieldSpec('姓名', required: true, aliases: ['name']);
const _gender = FieldSpec(
  '性别',
  type: FieldType.singleChoice,
  options: ['男', '女'],
  defaultValue: '男',
  copyable: false,
  more: true,
);
const _range = FieldSpec(
  '有效期限',
  type: FieldType.dateRange,
  aliases: ['有效期'],
  copyable: false,
  more: true,
);
const _accountMore = [
  FieldSpec(
    '验证码',
    aliases: ['otp', 'one-time-code'],
    sensitive: true,
    searchable: false,
    more: true,
    autofillRole: AutofillRole.otp,
  ),
  FieldSpec(
    '登录方式',
    type: FieldType.singleChoice,
    options: ['密码', '短信验证码', '扫码', '微信登录', 'QQ 登录', '支付宝登录', '其他'],
    defaultValue: '密码',
    copyable: false,
    more: true,
  ),
  _phone,
  _email,
  FieldSpec(
    '应用包名',
    type: FieldType.multiline,
    aliases: ['包名', 'package', 'package_name'],
    copyable: false,
    more: true,
    autofillRole: AutofillRole.packageName,
  ),
  FieldSpec(
    '其他关联网址',
    type: FieldType.url,
    copyable: false,
    more: true,
    autofillRole: AutofillRole.relatedWebsites,
  ),
  FieldSpec(
    '两步验证备用码',
    type: FieldType.multiline,
    aliases: ['备用码', '恢复码', 'backup_codes', 'recovery_codes'],
    sensitive: true,
    searchable: false,
    more: true,
  ),
  FieldSpec(
    '密保问题',
    type: FieldType.multiline,
    sensitive: true,
    copyable: false,
    searchable: false,
    more: true,
  ),
  _note,
];

abstract final class Templates {
  static const all = [
    ItemTemplate('passkey', ItemKind.account, [
      FieldSpec('网站'),
      FieldSpec('账号'),
      FieldSpec('创建时间'),
      FieldSpec(
        '用户句柄',
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
      FieldSpec(
        '凭据标识',
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
      FieldSpec(
        '公钥',
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
      FieldSpec(
        '私钥',
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
      FieldSpec(
        '签名计数器',
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
    ]),
    ItemTemplate('web_account', ItemKind.account, [
      _website,
      _account,
      _password,
      ..._accountMore,
    ]),
    ItemTemplate('email_account', ItemKind.account, [
      _account,
      _password,
      FieldSpec(
        '邮箱服务商',
        suggestions: ['QQ 邮箱', '163 邮箱', '126 邮箱', 'Gmail', 'Outlook'],
        more: true,
      ),
      ..._accountMore,
    ]),
    ItemTemplate('bank_card', ItemKind.finance, [
      FieldSpec(
        '开户银行',
        required: true,
        aliases: ['银行', '发卡行', 'bank', 'bank_name', 'issuer'],
        suggestions: banks,
        copyable: false,
      ),
      FieldSpec(
        '卡号',
        autofillRole: AutofillRole.ccNumber,
        type: FieldType.cardNumber,
        required: true,
        aliases: ['银行卡号', 'card_number', 'card_no', 'number'],
        sensitive: true,
        searchable: false,
      ),
      FieldSpec(
        '卡种',
        type: FieldType.singleChoice,
        options: ['借记卡', '信用卡', '其他'],
        defaultValue: '借记卡',
        copyable: false,
      ),
      FieldSpec(
        '持卡人',
        autofillRole: AutofillRole.ccName,
        aliases: ['持有人', '户名', 'cardholder', 'holder_name'],
      ),
      FieldSpec(
        '有效期',
        autofillRole: AutofillRole.ccExp,
        type: FieldType.expiry,
        aliases: ['有效期限', 'expiry', 'expiration', 'valid_thru'],
      ),
      FieldSpec(
        '取款密码',
        type: FieldType.number,
        aliases: ['银行卡密码', '交易密码', 'PIN'],
        sensitive: true,
        copyable: false,
        searchable: false,
      ),
      FieldSpec(
        '安全码',
        autofillRole: AutofillRole.ccCsc,
        type: FieldType.number,
        aliases: ['CVV', 'CVV2', 'CVC', 'security_code'],
        sensitive: true,
        searchable: false,
        more: true,
      ),
      FieldSpec(
        '预留手机号',
        type: FieldType.phone,
        autofillRole: AutofillRole.phone,
        aliases: ['手机号', 'phone', 'mobile'],
        more: true,
      ),
      FieldSpec('开户支行', aliases: ['开户网点', 'branch'], more: true),
      _note,
    ]),
    ItemTemplate('securities', ItemKind.finance, [
      FieldSpec(
        '机构名称',
        required: true,
        suggestions: ['中信证券', '华泰证券', '国泰海通证券', '广发证券', '招商证券', '东方财富证券'],
      ),
      _account,
      _password,
      _note,
    ]),
    ItemTemplate('payment', ItemKind.finance, [
      FieldSpec(
        '平台',
        required: true,
        suggestions: ['支付宝', '微信支付', '京东金融', '云闪付'],
      ),
      _account,
      FieldSpec(
        '支付密码',
        type: FieldType.password,
        copyable: false,
        searchable: false,
      ),
      _note,
    ]),
    ItemTemplate('cn_id_card', ItemKind.identity, [
      _name,
      FieldSpec(
        '身份证号码',
        type: FieldType.identityNumber,
        required: true,
        aliases: ['证件号码', '身份证号', '公民身份号码', 'id_number'],
        sensitive: true,
        searchable: false,
      ),
      _gender,
      FieldSpec(
        '民族',
        suggestions: ethnicities,
        defaultValue: '汉族',
        copyable: false,
        more: true,
      ),
      FieldSpec('出生日期', type: FieldType.date, copyable: false, more: true),
      FieldSpec(
        '住址',
        type: FieldType.multiline,
        aliases: ['地址', 'address'],
        more: true,
      ),
      FieldSpec('签发机关', aliases: ['发证机关'], copyable: false, more: true),
      _range,
      _note,
    ]),
    ItemTemplate('passport', ItemKind.identity, [
      _name,
      FieldSpec(
        '护照号码',
        required: true,
        aliases: ['证件号码', 'passport_number'],
        sensitive: true,
        searchable: false,
      ),
      FieldSpec(
        '有效期至',
        type: FieldType.date,
        aliases: ['有效期', 'expiry'],
        copyable: false,
      ),
      FieldSpec('姓名拼音', more: true),
      FieldSpec(
        '国籍',
        suggestions: ['中国'],
        defaultValue: '中国',
        copyable: false,
        more: true,
      ),
      _gender,
      FieldSpec('出生日期', type: FieldType.date, copyable: false, more: true),
      _note,
    ]),
    ItemTemplate('driver_license', ItemKind.identity, [
      _name,
      FieldSpec(
        '证号',
        type: FieldType.identityNumber,
        required: true,
        aliases: ['证件号码', '身份证号码', 'id_number'],
        sensitive: true,
        searchable: false,
      ),
      FieldSpec(
        '准驾车型',
        suggestions: ['C1', 'C2', 'C1E', 'B2', 'A1', 'A2', 'B1', 'E', 'D'],
        defaultValue: 'C1',
        copyable: false,
      ),
      FieldSpec('档案编号', type: FieldType.number, more: true),
      FieldSpec('初次领证日期', type: FieldType.date, copyable: false, more: true),
      _range,
      FieldSpec('发证机关', copyable: false, more: true),
      _note,
    ]),
    ItemTemplate('social_card', ItemKind.identity, [
      _name,
      FieldSpec(
        '证件号码',
        required: true,
        aliases: ['社保卡号', '医保卡号', 'card_number'],
        sensitive: true,
        searchable: false,
      ),
      FieldSpec(
        '卡片类型',
        type: FieldType.singleChoice,
        options: ['社保卡', '医保卡'],
        defaultValue: '社保卡',
        copyable: false,
      ),
      _note,
    ]),
    ItemTemplate('other_identity', ItemKind.identity, [
      _name,
      FieldSpec('证件号码', sensitive: true, searchable: false),
      FieldSpec('有效期', copyable: false),
      _note,
    ]),
    ItemTemplate('wifi', ItemKind.device, [
      FieldSpec('网络名称', required: true, aliases: ['SSID', 'ssid', '网络名']),
      _password,
      FieldSpec(
        '加密方式',
        type: FieldType.singleChoice,
        options: ['WPA2', 'WPA3', 'WPA', 'WEP', '无密码'],
        defaultValue: 'WPA2',
        copyable: false,
      ),
      FieldSpec(
        '隐藏网络',
        type: FieldType.singleChoice,
        options: ['否', '是'],
        defaultValue: '否',
        copyable: false,
        more: true,
      ),
      FieldSpec(
        '所在地点',
        suggestions: ['家里', '公司', '父母家'],
        copyable: false,
        more: true,
      ),
      FieldSpec('管理后台地址', type: FieldType.url, more: true),
      FieldSpec('管理员账号', more: true),
      FieldSpec(
        '管理员密码',
        type: FieldType.password,
        searchable: false,
        more: true,
      ),
      _note,
    ]),
    ItemTemplate('device', ItemKind.device, [
      FieldSpec('设备名称', required: true),
      FieldSpec('管理后台地址', type: FieldType.url),
      FieldSpec('管理员账号'),
      FieldSpec('管理员密码', type: FieldType.password, searchable: false),
      FieldSpec('设备编号', more: true),
      _note,
    ]),
    ItemTemplate('note', ItemKind.note, [
      FieldSpec(
        '内容',
        type: FieldType.multiline,
        required: true,
        copyable: false,
      ),
    ]),
    ItemTemplate('recovery_codes', ItemKind.note, [
      FieldSpec(
        '所属服务',
        required: true,
        suggestions: ['微信', '支付宝', 'QQ', 'Google 账号'],
      ),
      FieldSpec(
        '恢复码',
        type: FieldType.multiline,
        aliases: ['backup_codes', 'recovery_codes', '备用码'],
        sensitive: true,
        searchable: false,
      ),
      FieldSpec(
        '助记词 / 私钥',
        type: FieldType.multiline,
        aliases: ['助记词', '私钥', 'mnemonic', 'private_key'],
        sensitive: true,
        copyable: false,
        searchable: false,
        more: true,
      ),
      FieldSpec('生成日期', type: FieldType.date, copyable: false, more: true),
      FieldSpec('副本存放位置', copyable: false, more: true),
      _note,
    ]),
    ItemTemplate('custom', ItemKind.note, []),
  ];
  static ItemTemplate byId(String id) => all.firstWhere((t) => t.id == id);
  static ItemTemplate forKind(ItemKind kind) => byId(switch (kind) {
    ItemKind.account => 'web_account',
    ItemKind.finance => 'bank_card',
    ItemKind.identity => 'other_identity',
    ItemKind.device => 'wifi',
    ItemKind.note => 'note',
  });
  static ItemTemplate resolve(String? id, ItemKind kind) =>
      all
          .where((t) => t.id == id && (t.kind == kind || t.id == 'custom'))
          .firstOrNull ??
      forKind(kind);
  static ItemTemplate infer(ItemKind kind, Map<String, String> fields) {
    bool has(List<String> labels) => fields.keys.any(
      (k) => labels.any((l) => k.toLowerCase() == l.toLowerCase()),
    );
    if (kind == ItemKind.identity) {
      if (has(['身份证号码', '身份证号', '公民身份号码', 'id_number'])) {
        return byId('cn_id_card');
      }
      if (has(['护照号码', 'passport_number'])) return byId('passport');
      if (has(['准驾车型', '档案编号'])) return byId('driver_license');
    }
    if (kind == ItemKind.note &&
        has([
          '恢复码',
          '备用码',
          'backup_codes',
          'recovery_codes',
          '助记词',
          '私钥',
          'mnemonic',
          'private_key',
        ])) {
      return byId('recovery_codes');
    }
    return forKind(kind);
  }
}

String? expirationLabel(
  ItemTemplate template,
  Map<String, String> fields, {
  DateTime? now,
}) {
  final v = template.canonicalFields(fields);
  DateTime? end;
  var days = 90;
  if (template.id == 'bank_card') {
    final expiry = normalizeExpiry(v['有效期'] ?? '');
    if (RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(expiry)) {
      end = DateTime(
        2000 + int.parse(expiry.substring(3)),
        int.parse(expiry.substring(0, 2)) + 1,
        0,
      );
    }
    days = 30;
  } else if (template.id == 'passport') {
    end = parseDate(v['有效期至'] ?? '');
    days = 183;
  } else if (['cn_id_card', 'driver_license'].contains(template.id)) {
    final ds = rangeDates(v['有效期限'] ?? '');
    if (ds.length == 2) end = ds.last;
  }
  if (end == null) return null;
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  if (end.isBefore(today)) return copy.templateExpired;
  if (end.difference(today).inDays <= days) return copy.templateExpiring;
  return null;
}
