import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/vault_item.dart';
import '../design/components.dart';
import '../platform/platform_bridge.dart';
import '../services/ai_service.dart';
import '../services/secure_http.dart';

class AiPage extends StatefulWidget {
  const AiPage({
    super.key,
    required this.vault,
    required this.open,
    required this.review,
    this.imageMode = false,
    this.initialText = '',
    this.image,
    this.mime = 'image/jpeg',
  });
  final VaultRepository vault;
  final ValueChanged<String> open;
  final ValueChanged<VaultItem> review;
  final bool imageMode;
  final String initialText, mime;
  final Uint8List? image;
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  late final input = TextEditingController(text: widget.initialText);
  final service = AiService();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    service.close();
    input.dispose();
    widget.image?.fillRange(0, widget.image!.length, 0);
    super.dispose();
  }

  Future<void> extract() async {
    final settings = widget.vault.settings;
    final vision = widget.image != null;
    final name = vision && settings['separateVision'] == true
        ? 'visionConfig'
        : 'textConfig';
    final config = AiConfig.fromJson(
      Map<String, dynamic>.from(settings[name] as Map? ?? {}),
    );
    try {
      config.validate();
    } on ServiceFailure catch (e) {
      feedback(context, e.message);
      return;
    }
    if (input.text.trim().isEmpty && widget.image == null) {
      feedback(context, '请输入资料或选择图片。');
      return;
    }
    if (!await confirmAction(
      context,
      title: '发送本次资料给 AI？',
      message:
          '接收方：${Uri.parse(config.baseUrl).host}\n仅发送下方文字${vision ? '和这张图片' : ''}。云端会看到明文，本地删除图片不等于服务商删除。提取后仍需你核对保存。',
      action: '发送并提取',
    )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await service.extract(
        config,
        input.text,
        image: widget.image,
        mime: widget.mime,
      );
      if (!mounted) return;
      final audit = List<Map<String, dynamic>>.from(
        (widget.vault.settings['aiAudit'] as List? ?? []).map(
          (v) => Map<String, dynamic>.from(v as Map),
        ),
      );
      audit.insert(0, {
        'at': DateTime.now().toUtc().toIso8601String(),
        'type': vision ? 'image' : 'text',
        'status': 'success',
      });
      widget.vault.updateSettings({'aiAudit': audit.take(30).toList()});
      widget.review(result.item(widget.vault.newId()));
    } on ServiceFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = '提取未完成，请重新解锁或重试。');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(bool camera) async {
    try {
      await PlatformBridge.pickImage(camera: camera);
    } catch (_) {
      if (mounted) feedback(context, '无法打开图片入口，请检查系统相机或文件选择器。');
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.imageMode ? '图片识别' : 'AI 智能助手',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 10),
      const Text('把零散资料整理成字段。识别结果由你检查、修改和保存。'),
      const SizedBox(height: 24),
      if (widget.image != null) ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            widget.image!,
            height: 190,
            width: double.infinity,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 10),
        const Text('图片仅在本次解锁会话内保留。'),
      ],
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: busy ? null : () => pick(false),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('选择图片'),
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : () => pick(true),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('拍照识别'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: input,
        minLines: 4,
        maxLines: 9,
        maxLength: 30000,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(
          labelText: '本次要整理的资料',
          hintText: '例如：记住家里的 Wi-Fi 名称和密码…',
          alignLabelWithHint: true,
        ),
      ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: busy ? null : extract,
          icon: busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_outlined),
          label: Text(busy ? '正在提取…' : '提取并预览字段'),
        ),
      ),
      TextButton(
        onPressed: () => widget.open('models'),
        child: const Text('模型、密钥与提示词设置'),
      ),
      const PrivacyNotice(),
    ],
  );
}
