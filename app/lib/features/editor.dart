import '../domain/password_generator.dart';

import 'package:flutter/material.dart';

import '../localization.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';
import '../domain/templates.dart';
import '../design/components.dart';
import 'template_field.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    this.item,
    this.isDraft = false,
    this.generatorSettings = const {},
    this.rememberGenerator,
    this.assist,
    this.onDirty,
    required this.save,
    required this.back,
    required this.newId,
  });
  final VaultItem? item;
  final ValueChanged<VaultItem>? assist;
  final VoidCallback? onDirty;
  final bool isDraft;
  final Map<String, dynamic> generatorSettings;
  final ValueChanged<Map<String, dynamic>>? rememberGenerator;
  final ValueChanged<VaultItem> save;
  final VoidCallback back;
  final String Function() newId;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final form = GlobalKey<FormState>();
  final titleKey = GlobalKey<FormFieldState<String>>();
  final titleFocus = FocusNode();
  final fieldKeys = <String, GlobalKey<FormFieldState<String>>>{};
  final fieldFocus = <String, FocusNode>{};
  final moreController = ExpansibleController();
  late PasswordOptions generator;
  late final TextEditingController title, tags;
  ItemTemplate? selected;
  final Map<String, TextEditingController> fields = {};
  final Set<String> sensitiveFields = {}, touched = {}, derivedFields = {};
  Map<String, String> original = {};
  bool manualTitle = false, changedTemplate = false;
  @override
  void initState() {
    super.initState();
    generator = PasswordOptions.fromMap(widget.generatorSettings);
    title = TextEditingController(text: widget.item?.title);
    tags = TextEditingController(text: widget.item?.tags.join('，'));
    title.addListener(() => widget.onDirty?.call());
    tags.addListener(() => widget.onDirty?.call());
    manualTitle = widget.item?.title.isNotEmpty ?? false;
    sensitiveFields.addAll(widget.item?.sensitiveFields ?? {});
    if (widget.item case final item?) {
      selected = item.templateSpec;
      original = item.displayFields;
      for (final key in item.fields.keys) {
        if (item.isSensitive(key)) {
          sensitiveFields.add(
            selected!.canonicalKey(key, item.fields[key]!, item.fields),
          );
        }
      }
      _populate(original);
    }
  }

  Map<String, String> get values => {
    for (final e in fields.entries) e.key: e.value.text,
  };
  void _populate(Map<String, String> values) {
    final template = selected!;
    for (final c in fields.values) {
      c.dispose();
    }
    fields.clear();
    for (final node in fieldFocus.values) {
      node.dispose();
    }
    fieldFocus.clear();
    fieldKeys.clear();
    final data = template.canonicalFields(values);
    for (final f in template.fields) {
      final v = data[f.label] ?? f.defaultValue ?? '';
      fields[f.label] = TextEditingController(text: f.display(v));
    }
    for (final e in data.entries) {
      fields.putIfAbsent(e.key, () => TextEditingController(text: e.value));
    }
    for (final controller in fields.values) {
      controller.addListener(() => widget.onDirty?.call());
    }
  }

  void choose(ItemTemplate template) {
    final carried = {
      for (final e in values.entries)
        if (e.value.isNotEmpty) e.key: e.value,
    };
    if (selected case final old?) {
      for (final e in carried.entries) {
        if (old.field(e.key)?.secret ?? VaultItem.sensitive(e.key)) {
          sensitiveFields.add(e.key);
        }
      }
    }
    setState(() {
      changedTemplate =
          widget.item != null && template.id != widget.item!.templateSpec.id;
      selected = template;
      _populate(carried);
      widget.onDirty?.call();
      touched.clear();
      derivedFields.clear();
    });
  }

  @override
  void dispose() {
    titleFocus.dispose();
    moreController.dispose();
    for (final node in fieldFocus.values) {
      node.dispose();
    }
    title.dispose();
    tags.dispose();
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> addField() async {
    var draft = '';
    var secret = true;
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            Space.xl,
            Space.sm,
            Space.xl,
            Space.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  copy.editorAddFieldTitle,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: Space.xl),
                AppInputs.text(
                  autofocus: true,
                  maxLength: 30,
                  onChanged: (v) => draft = v.trim(),
                  decoration: InputDecoration(labelText: copy.editorFieldName),
                ),
                const SizedBox(height: Space.md),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(copy.editorSensitive),
                  subtitle: Text(copy.editorSensitiveHelp),
                  value: secret,
                  onChanged: (v) => setSheetState(() => secret = v),
                ),
                SizedBox(
                  width: double.infinity,
                  child: AppButtons.primary(
                    onPressed: () {
                      if (draft.isNotEmpty) {
                        Navigator.pop(ctx, draft);
                      }
                    },
                    child: Text(copy.editorAddField),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (name != null && mounted) {
      if (fields.containsKey(name) || selected!.field(name) != null) {
        feedback(context, copy.editorFieldExists);
      } else {
        setState(
          () =>
              fields[name] = TextEditingController()
                ..addListener(() => widget.onDirty?.call()),
        );
        widget.onDirty?.call();
        if (secret) sensitiveFields.add(name);
      }
    }
  }

  bool changed(String key) =>
      widget.item == null ||
      widget.isDraft ||
      changedTemplate ||
      touched.contains(key);
  bool secret(String key) =>
      sensitiveFields.contains(key) ||
      (selected!.field(key)?.secret ?? VaultItem.sensitive(key));
  void onFieldChanged(String key) {
    touched.add(key);
    derivedFields.remove(key);
    final template = selected!;
    final spec = template.field(key);
    if (spec?.type == FieldType.identityNumber) {
      final number = spec!.normalize(fields[key]!.text);
      if (RegExp(r'^\d{17}[0-9X]$').hasMatch(number) &&
          validIdentityShape(number)) {
        final derived = {
          '性别': int.parse(number[16]).isOdd ? '男' : '女',
          '出生日期':
              '${number.substring(6, 10)}-${number.substring(10, 12)}-${number.substring(12, 14)}',
        };
        for (final e in derived.entries) {
          if (fields.containsKey(e.key) &&
              (!touched.contains(e.key) || derivedFields.contains(e.key))) {
            fields[e.key]!.text = e.value;
            touched.add(e.key);
            derivedFields.add(e.key);
          }
        }
      }
    }
    if (!manualTitle) {
      final suggestion = template.suggestedTitle(values);
      if (suggestion.isNotEmpty) title.text = suggestion;
    }
    setState(() {});
  }

  Future<void> generate(String label) async {
    final c = fields[label]!;
    if (c.text.isNotEmpty &&
        !await confirmAction(
          context,
          title: copy.editorReplacePasswordTitle,
          message: copy.editorReplacePasswordDisclosure,
          action: copy.editorGeneratePassword,
        )) {
      return;
    }
    if (!mounted) return;
    final options = PasswordOptions.fromMap(generator.toMap());
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(copy.generatorTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(copy.generatorLength(options.length)),
                Slider(
                  value: options.length.toDouble(),
                  min: 8,
                  max: 64,
                  divisions: 56,
                  onChanged: (v) => update(() => options.length = v.round()),
                ),
                for (final entry in <(String, bool, void Function(bool))>[
                  (
                    copy.generatorUpper,
                    options.upper,
                    (v) => options.upper = v,
                  ),
                  (
                    copy.generatorLower,
                    options.lower,
                    (v) => options.lower = v,
                  ),
                  (
                    copy.generatorDigits,
                    options.digits,
                    (v) => options.digits = v,
                  ),
                  (
                    copy.generatorSymbols,
                    options.symbols,
                    (v) => options.symbols = v,
                  ),
                  (
                    copy.generatorExclude,
                    options.excludeAmbiguous,
                    (v) => options.excludeAmbiguous = v,
                  ),
                ])
                  SwitchListTile(
                    title: Text(entry.$1),
                    value: entry.$2,
                    onChanged: (v) => update(() => entry.$3(v)),
                  ),
                if (options.groups.isEmpty) Text(copy.generatorEmpty),
              ],
            ),
          ),
          actions: [
            AppButtons.text(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(copy.editorBack),
            ),
            AppButtons.primary(
              onPressed: options.groups.isEmpty
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(copy.editorGeneratePassword),
            ),
          ],
        ),
      ),
    );
    if (accepted != true || !mounted) return;
    generator = options;
    widget.rememberGenerator?.call(options.toMap());
    if (!mounted) return;
    c.text = options.generate();
    onFieldChanged(label);
    feedback(context, copy.editorPasswordGenerated);
  }

  Future<void> save() async {
    // Hidden optional fields still validate, without expanding valid forms.
    final hiddenError = selected!.fields.any(
      (spec) =>
          spec.more &&
          changed(spec.label) &&
          spec.validate(fields[spec.label]?.text ?? '') != null,
    );
    if (hiddenError) {
      moreController.expand();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (!form.currentState!.validate()) {
      final invalid = titleKey.currentState?.hasError == true
          ? titleKey
          : fieldKeys.values
                .where((key) => key.currentState?.hasError == true)
                .firstOrNull;
      if (invalid != null) {
        final name = fieldKeys.entries
            .where((e) => e.value == invalid)
            .firstOrNull
            ?.key;
        (name == null ? titleFocus : fieldFocus[name])?.requestFocus();
        await WidgetsBinding.instance.endOfFrame;
        if (mounted && invalid.currentContext != null) {
          await Scrollable.ensureVisible(
            invalid.currentContext!,
            alignment: 0.2,
            duration: const Duration(milliseconds: 250),
          );
        }
      }
      return;
    }
    final template = selected!;
    final v = <String, String>{};
    for (final e in fields.entries) {
      final spec = template.fields.where((f) => f.label == e.key).firstOrNull;
      // Untouched legacy values survive exactly, including old invalid formats.
      final value = !changed(e.key) && original.containsKey(e.key)
          ? original[e.key]!
          : spec?.normalize(e.value.text) ?? e.value.text;
      if (value.isNotEmpty || original.containsKey(e.key)) v[e.key] = value;
    }
    final notices = <String>[];
    for (final e in v.entries) {
      if (!changed(e.key)) continue;
      final warning = template.fields
          .where((f) => f.label == e.key)
          .firstOrNull
          ?.warning(e.value);
      if (warning != null) {
        notices.add(copy.templateWarningField(e.key, warning));
      }
    }
    if (template.kind == ItemKind.account &&
        [
          '账号',
          '密码',
        ].any((k) => changed(k) && v[k] != null && v[k] != v[k]!.trim())) {
      notices.add(copy.templateWhitespace);
    }
    if (template.id == 'wifi' &&
        ['WPA', 'WPA2'].contains(v['加密方式']) &&
        (changed('密码') || changed('加密方式')) &&
        ((v['密码'] ?? '').length < 8 || (v['密码'] ?? '').length > 63)) {
      notices.add(copy.templateWifiWarning);
    }
    if (template.id == 'cn_id_card') {
      final n = v['身份证号码'] ?? '';
      if (n.length == 18 &&
          validIdentityShape(n) &&
          ['身份证号码', '性别', '出生日期'].any(changed)) {
        final sex = int.parse(n[16]).isOdd ? '男' : '女';
        final birth =
            '${n.substring(6, 10)}-${n.substring(10, 12)}-${n.substring(12, 14)}';
        if ((v['性别'] != null && v['性别'] != sex) ||
            (v['出生日期'] != null && v['出生日期'] != birth)) {
          notices.add(copy.templateIdentityMismatch);
        }
      }
    }
    if (notices.isNotEmpty) {
      final yes = await confirmAction(
        context,
        title: copy.templateConfirmWarnings,
        message: notices.join('\n'),
        action: copy.templateKeepValues,
      );
      if (!yes || !mounted) return;
    }
    final yes = await confirmAction(
      context,
      title: copy.editorSaveTitle,
      message: copy.editorSaveDisclosure(
        title.text.trim(),
        template.kind.label,
        v.length.toString(),
      ),
      action: copy.editorConfirmSave,
    );
    if (!yes || !mounted) return;
    final secrets = {
      for (final key in v.keys)
        if (secret(key)) key,
    };
    widget.save(
      VaultItem(
        id: widget.item?.id ?? widget.newId(),
        title: title.text.trim(),
        kind: template.kind,
        template: template.id,
        fields: Map.unmodifiable(v),
        tags: tags.text
            .split(RegExp('[,，]'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList(),
        favorite: widget.item?.favorite ?? false,
        sensitiveFields: secrets,
      ),
    );
  }

  Widget field(String key) {
    final spec =
        selected!.fields.where((field) => field.label == key).firstOrNull ??
        FieldSpec(key, type: secret(key) ? FieldType.password : FieldType.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: TemplateField(
        key: ValueKey('${selected!.id}:$key'),
        formFieldKey: fieldKeys.putIfAbsent(
          key,
          () => GlobalKey<FormFieldState<String>>(),
        ),
        focusNode: fieldFocus.putIfAbsent(key, FocusNode.new),
        spec: spec,
        controller: fields[key]!,
        sensitive: secret(key),
        onChanged: () => onFieldChanged(key),
        generate:
            spec.type == FieldType.password &&
                spec.autofillRole == AutofillRole.password
            ? () => generate(key)
            : null,
        validator: (value) {
          if (!changed(key)) return null;
          final error = spec.validate(value ?? '');
          if (error != null) return error;
          if (spec.autofillRole == AutofillRole.username &&
              selected!.kind == ItemKind.account &&
              (value ?? '').isEmpty &&
              (fields['密码']?.text ?? '').isEmpty &&
              (fields['登录方式']?.text ?? '密码') == '密码') {
            return copy.templateAccountRequired;
          }
          return null;
        },
      ),
    );
  }

  Widget picker(BuildContext context) {
    const common = [
      'web_account',
      'email_account',
      'bank_card',
      'cn_id_card',
      'passport',
      'driver_license',
      'wifi',
      'note',
    ];
    Widget tiles(Iterable<ItemTemplate> templates) => LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final columns =
            ((constraints.maxWidth + Space.md) / (150 * textScale + Space.md))
                .floor()
                .clamp(1, 3);
        final width =
            (constraints.maxWidth - (columns - 1) * Space.md) / columns;
        return Wrap(
          spacing: Space.md,
          runSpacing: Space.md,
          children: [
            for (final template in templates)
              SizedBox(
                width: width,
                child: ActionCard(
                  icon: template.kind.icon,
                  title: template.name,
                  onTap: () => choose(template),
                  stacked: true,
                ),
              ),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: widget.back,
              tooltip: copy.editorBack,
              icon: const Icon(Icons.close),
            ),
            Expanded(
              child: Text(
                copy.templateChoose,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.md),
        Text(copy.templateChooseHelp),
        SectionTitle(copy.templateCommon),
        tiles(Templates.all.where((t) => common.contains(t.id))),
        const SizedBox(height: Space.lg),
        ExpansionTile(
          title: Text(copy.templateOther),
          children: [
            tiles(
              Templates.all.where(
                (t) =>
                    !common.contains(t.id) &&
                    t.id != 'custom' &&
                    t.id != 'passkey',
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        AppButtons.secondaryIcon(
          onPressed: () => choose(Templates.byId('custom')),
          icon: const Icon(Icons.add),
          label: Text(copy.templateCustom),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (selected == null) return picker(context);
    final template = selected!;
    final core = template.fields
        .where(
          (f) =>
              !f.more ||
              (template.id == 'bank_card' &&
                  f.label == '安全码' &&
                  fields['卡种']?.text == '信用卡'),
        )
        .map((f) => f.label)
        .toList();
    final more = template.fields
        .where((f) => !core.contains(f.label))
        .map((f) => f.label)
        .toList();
    final custom = fields.keys
        .where((key) => !template.fields.any((field) => field.label == key))
        .toList();
    final moreHasValues = more.any((key) => (original[key] ?? '').isNotEmpty);
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: copy.editorBack,
                onPressed: () async {
                  if (await confirmAction(
                        context,
                        title: copy.editorDiscardTitle,
                        message: copy.editorDiscardDisclosure,
                        action: copy.editorDiscard,
                      ) &&
                      mounted) {
                    widget.back();
                  }
                },
                icon: const Icon(Icons.close_rounded),
              ),
              Expanded(
                child: Text(
                  (widget.item == null || widget.isDraft)
                      ? copy.editorNewTitle
                      : copy.editorEditTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              Pill(copy.editorEncrypted),
            ],
          ),
          const PrivacyNotice(),
          const SizedBox(height: Space.xl),
          AppInputs.form(
            key: titleKey,
            focusNode: titleFocus,
            controller: title,
            maxLength: 80,
            onChanged: (_) => manualTitle = true,
            decoration: InputDecoration(labelText: copy.editorName),
            validator: (v) =>
                v == null || v.trim().isEmpty ? copy.editorNameRequired : null,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  template.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              AppButtons.text(
                onPressed: () => setState(() {
                  for (final key in fields.keys) {
                    if (secret(key)) sensitiveFields.add(key);
                  }
                  selected = null;
                }),
                child: Text(copy.templateChange),
              ),
            ],
          ),
          if (widget.assist != null)
            AppButtons.secondaryIcon(
              icon: const Icon(Icons.auto_awesome_outlined),
              label: Text(copy.aiEditorAssist),
              onPressed: () => widget.assist!(
                VaultItem(
                  id: widget.item?.id ?? widget.newId(),
                  title: title.text,
                  kind: template.kind,
                  template: template.id,
                  fields: values,
                  tags: tags.text
                      .split(RegExp(r'[,，]'))
                      .where((s) => s.trim().isNotEmpty)
                      .toList(),
                  sensitiveFields: sensitiveFields,
                ),
              ),
            ),
          SectionTitle(copy.templateCore),
          ...core.map(field),
          if (template.kind == ItemKind.account &&
              (fields['网站']?.text ?? '').isEmpty &&
              (fields['应用包名']?.text ?? '').isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.lg),
              child: Text(copy.templateNoAutofill),
            ),
          if ((fields['密码']?.text ?? '').isNotEmpty)
            Text(
              fields['密码']!.text.length >= 16
                  ? copy.templateStrong
                  : fields['密码']!.text.length >= 10
                  ? copy.templateMedium
                  : copy.templateWeak,
            ),
          if (template.id == 'recovery_codes' && fields['所属服务']?.text == '忆匣')
            Text(
              copy.templateRecoveryNotice,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (more.isNotEmpty)
            ExpansionTile(
              key: ValueKey('${template.id}:more'),
              controller: moreController,
              tilePadding: EdgeInsets.zero,
              title: Text(copy.templateMore),
              initiallyExpanded: moreHasValues,
              children: [
                const SizedBox(height: Space.md),
                ...more.map(field),
              ],
            ),
          if (custom.isNotEmpty) ...[
            SectionTitle(copy.templateExtra),
            ...custom.map(field),
          ],
          AppButtons.secondaryIcon(
            onPressed: addField,
            icon: const Icon(Icons.add_rounded),
            label: Text(copy.editorAddFieldTitle),
          ),
          const SizedBox(height: Space.xl),
          AppInputs.form(
            controller: tags,
            decoration: InputDecoration(
              labelText: copy.editorTags,
              helperText: copy.editorTagsHelp,
            ),
          ),
          const SizedBox(height: Space.xxl),
          SizedBox(
            width: double.infinity,
            child: AppButtons.primaryIcon(
              onPressed: save,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: Text(copy.editorPreviewSave),
            ),
          ),
        ],
      ),
    );
  }
}
