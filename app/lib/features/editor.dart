import 'package:flutter/material.dart';

import 'dart:math';

import '../domain/vault_item.dart';
import '../design/components.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    this.item,
    required this.save,
    required this.back,
    required this.newId,
  });
  final VaultItem? item;
  final ValueChanged<VaultItem> save;
  final VoidCallback back;
  final String Function() newId;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final form = GlobalKey<FormState>();
  late final TextEditingController title, tags;
  late ItemKind kind;
  final Map<String, TextEditingController> fields = {};
  final Set<String> sensitiveFields = {};
  @override
  void initState() {
    super.initState();
    title = TextEditingController(text: widget.item?.title);
    tags = TextEditingController(text: widget.item?.tags.join('，'));
    kind = widget.item?.kind ?? ItemKind.account;
    sensitiveFields.addAll(widget.item?.sensitiveFields ?? {});
    for (final label in {...kind.fields, ...?widget.item?.fields.keys}) {
      fields[label] = TextEditingController(text: widget.item?.fields[label]);
    }
  }

  @override
  void dispose() {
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
            24,
            8,
            24,
            24 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('添加自定义字段', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 20),
                TextField(
                  autofocus: true,
                  maxLength: 30,
                  onChanged: (v) => draft = v.trim(),
                  decoration: const InputDecoration(labelText: '字段名称'),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('敏感字段'),
                  subtitle: const Text('默认隐藏，排除在搜索索引之外'),
                  value: secret,
                  onChanged: (v) => setSheetState(() => secret = v),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (draft.isNotEmpty) {
                        Navigator.pop(ctx, draft);
                      }
                    },
                    child: const Text('添加字段'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (name != null && mounted) {
      if (fields.containsKey(name)) {
        feedback(context, '此字段已存在');
      } else {
        setState(() => fields[name] = TextEditingController());
        if (secret) sensitiveFields.add(name);
      }
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) {
      return;
    }
    // Exact credential values must survive unchanged, including whitespace.
    final values = {for (final e in fields.entries) e.key: e.value.text};
    final yes = await confirmAction(
      context,
      title: '确认加密保存资料',
      message:
          '名称：${title.text.trim()}\n分类：${kind.label}\n字段：${values.length} 项\n\n将加密保存在这台设备，不会发送至 AI。',
      action: '确认保存',
    );
    if (!yes || !mounted) {
      return;
    }
    widget.save(
      VaultItem(
        id: widget.item?.id ?? widget.newId(),
        title: title.text.trim(),
        kind: kind,
        fields: Map.unmodifiable(values),
        tags: tags.text
            .split(RegExp('[,，]'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList(),
        favorite: widget.item?.favorite ?? false,
        sensitiveFields: sensitiveFields,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: '返回',
              onPressed: () async {
                if (await confirmAction(
                      context,
                      title: '放弃本次编辑？',
                      message: '尚未确认的内容不会保存。',
                      action: '放弃编辑',
                    ) &&
                    mounted) {
                  widget.back();
                }
              },
              icon: const Icon(Icons.close_rounded),
            ),
            Expanded(
              child: Text(
                widget.item == null ? '新建资料' : '编辑资料',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const Pill('加密保存'),
          ],
        ),
        const PrivacyNotice(),
        const SizedBox(height: 20),
        TextFormField(
          controller: title,
          maxLength: 80,
          decoration: const InputDecoration(labelText: '资料名称'),
          validator: (v) => v == null || v.trim().isEmpty ? '请填写资料名称' : null,
        ),
        const SizedBox(height: 18),
        DropdownButtonFormField<ItemKind>(
          initialValue: kind,
          decoration: const InputDecoration(labelText: '资料类型'),
          items: ItemKind.values
              .map((k) => DropdownMenuItem(value: k, child: Text(k.label)))
              .toList(),
          onChanged: (k) {
            if (k == null) {
              return;
            }
            setState(() {
              kind = k;
              // Preserve entered/custom fields when changing the template.
              for (final label in k.fields) {
                fields.putIfAbsent(label, TextEditingController.new);
              }
            });
          },
        ),
        const SectionTitle('结构化字段'),
        ...fields.entries.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              controller: e.value,
              obscureText:
                  sensitiveFields.contains(e.key) || VaultItem.sensitive(e.key),
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              maxLines:
                  sensitiveFields.contains(e.key) || VaultItem.sensitive(e.key)
                  ? 1
                  : (e.key == '内容' || e.key == '备注' ? 4 : 1),
              decoration: InputDecoration(
                labelText: e.key,
                suffixIcon: e.key == '密码'
                    ? IconButton(
                        tooltip: '生成 24 位随机密码',
                        icon: const Icon(Icons.casino_outlined),
                        onPressed: () async {
                          if (e.value.text.isNotEmpty &&
                              !await confirmAction(
                                context,
                                title: '替换当前输入的密码？',
                                message: '将生成新的随机密码，保存前仍可修改。',
                                action: '生成密码',
                              )) {
                            return;
                          }
                          if (!context.mounted) return;
                          const alphabet =
                              'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%+-_';
                          final random = Random.secure();
                          e.value.text = List.generate(
                            24,
                            (_) => alphabet[random.nextInt(alphabet.length)],
                          ).join();
                          feedback(context, '已生成随机密码，请确认后保存');
                        },
                      )
                    : null,
                helperText:
                    sensitiveFields.contains(e.key) ||
                        VaultItem.sensitive(e.key)
                    ? '敏感字段 · 不加入搜索索引'
                    : null,
              ),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: addField,
          icon: const Icon(Icons.add_rounded),
          label: const Text('添加自定义字段'),
        ),
        const SizedBox(height: 20),
        TextFormField(
          controller: tags,
          decoration: const InputDecoration(
            labelText: '标签',
            helperText: '使用逗号分隔，例如：工作，设计',
          ),
        ),
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: save,
            icon: const Icon(Icons.check_rounded, size: 20),
            label: const Text('预览并确认保存'),
          ),
        ),
      ],
    ),
  );
}
