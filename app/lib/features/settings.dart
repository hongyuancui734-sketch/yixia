import 'package:flutter/material.dart';

import '../design/components.dart';
import '../application/vault_controller.dart';
import '../security/failure.dart';
import '../data/vault_repository.dart';
import '../services/ai_service.dart';
import '../services/secure_http.dart';
import '../platform/platform_bridge.dart';

class ModelPreferences extends ChangeNotifier {
  ModelPreferences([this.vault]);
  final VaultRepository? vault;
}

class ModelPage extends StatefulWidget {
  const ModelPage({super.key, required this.preferences});
  final ModelPreferences preferences;
  @override
  State<ModelPage> createState() => _ModelPageState();
}

class _ModelPageState extends State<ModelPage> {
  final text = List.generate(4, (_) => TextEditingController());
  final vision = List.generate(4, (_) => TextEditingController());
  final service = AiService();
  bool separate = false, busy = false;
  String protocol = 'OpenAI 兼容', visionProtocol = 'OpenAI 兼容';
  @override
  void initState() {
    super.initState();
    final settings = widget.preferences.vault?.settings ?? {};
    separate = settings['separateVision'] == true;
    void load(String name, List<TextEditingController> fields) {
      final c = AiConfig.fromJson(
        Map<String, dynamic>.from(settings[name] as Map? ?? {}),
      );
      final values = [c.baseUrl, c.model, c.apiKey, c.prompt];
      for (var i = 0; i < 4; i++) {
        fields[i].text = values[i];
      }
      if (name == 'textConfig') {
        protocol = c.protocol;
      } else {
        visionProtocol = c.protocol;
      }
    }

    load('textConfig', text);
    load('visionConfig', vision);
  }

  AiConfig config(List<TextEditingController> f, String p) => AiConfig(
    baseUrl: f[0].text.trim(),
    model: f[1].text.trim(),
    apiKey: f[2].text.trim(),
    prompt: f[3].text,
    protocol: p,
  );
  @override
  void dispose() {
    service.close();
    for (final c in [...text, ...vision]) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    try {
      SecureHttp.endpoint(text[0].text);
      if (separate) SecureHttp.endpoint(vision[0].text);
      widget.preferences.vault!.updateSettings({
        'textConfig': config(text, protocol).toJson(),
        'visionConfig': config(vision, visionProtocol).toJson(),
        'separateVision': separate,
      });
      feedback(context, '模型配置和 Key 已加密保存');
    } catch (_) {
      feedback(context, '保存失败，请检查 HTTPS 地址和解锁状态。');
    }
  }

  Future<void> test(bool image) async {
    setState(() => busy = true);
    try {
      final c = image && separate
          ? config(vision, visionProtocol)
          : config(text, protocol);
      await service.complete(c, '连接测试：请只回复 OK。这是虚构测试，不含私人资料。');
      if (mounted) feedback(context, '连接成功，模型已返回内容');
    } on ServiceFailure catch (e) {
      if (mounted) feedback(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget fields(
    List<TextEditingController> f,
    String p,
    ValueChanged<String> change,
  ) => Surface(
    child: Column(
      children: [
        TextField(
          controller: f[0],
          decoration: const InputDecoration(labelText: 'Base URL'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: f[2],
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'API Key',
            helperText: '只保存在加密保险箱中',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: f[1],
          decoration: const InputDecoration(labelText: '模型 ID'),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: p,
          decoration: const InputDecoration(labelText: '接口协议'),
          items: [
            'OpenAI 兼容',
            'Anthropic',
          ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) {
            if (v != null) change(v);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: f[3],
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: '自定义提示词（可留空）',
            alignLabelWithHint: true,
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('AI 模型配置', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      const Text('默认豆包 Pro；文字与图片可共用一套服务。'),
      const SectionTitle('文字模型'),
      fields(text, protocol, (v) => setState(() => protocol = v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('图片模型独立配置'),
        value: separate,
        onChanged: (v) => setState(() => separate = v),
      ),
      if (separate) ...[
        const SectionTitle('图片识别模型'),
        fields(
          vision,
          visionProtocol,
          (v) => setState(() => visionProtocol = v),
        ),
      ],
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: busy ? null : () => test(false),
            child: Text(busy ? '连接中…' : '测试文字连接'),
          ),
          if (separate)
            OutlinedButton(
              onPressed: busy ? null : () => test(true),
              child: const Text('测试图片模型连接'),
            ),
        ],
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: save, child: const Text('加密保存配置')),
      ),
      const SizedBox(height: 16),
      const Text('测试只发送虚构文字。实际提取每次先确认接收方；图片能力请用一张虚构测试卡验证。提示词初始为空。'),
      const SectionTitle('最近提取记录'),
      for (final entry
          in (widget.preferences.vault?.settings['aiAudit'] as List? ?? [])
              .take(5))
        Text(
          '${entry['at']} · ${entry['type'] == 'image' ? '图片' : '文字'} · ${entry['status']}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      const Text('只记录时间、类型和结果，不记录资料正文。', style: TextStyle(fontSize: 11)),
      const PrivacyNotice(),
    ],
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.light,
    required this.changeTheme,
    required this.preferences,
    required this.open,
  });
  final VaultController controller;
  final bool light;
  final VoidCallback changeTheme;
  final ModelPreferences preferences;
  final ValueChanged<String> open;

  Future<void> securityAction(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } on VaultFailure catch (e) {
      SafeLog.record(SecurityEvent.operationFailed, e.code);
      if (context.mounted) feedback(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('安全与同步', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text('资料加密保存在此设备，完全离线可用。', style: Theme.of(context).textTheme.bodySmall),
      const SectionTitle('解锁与保护'),
      Surface(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            const ListTile(
              leading: Icon(Icons.key_outlined),
              title: Text('主密码已设置'),
              subtitle: Text('用于解封此设备上的资料库', style: TextStyle(fontSize: 11)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint_rounded),
              title: const Text('指纹 / 人脸解锁'),
              subtitle: const Text(
                '仅支持系统强生物识别；不可用时使用主密码',
                style: TextStyle(fontSize: 11),
              ),
              value: controller.biometricEnabled,
              onChanged: controller.busy
                  ? null
                  : (value) => securityAction(
                      context,
                      value
                          ? controller.enableBiometric
                          : controller.disableBiometric,
                    ),
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('无操作自动锁定'),
              subtitle: const Text(
                '切后台保留会话；闲置超时或重新启动需解锁',
                style: TextStyle(fontSize: 11),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButtonFormField<int>(
                initialValue: controller.lockMinutes,
                decoration: const InputDecoration(labelText: '锁定时间'),
                items: [1, 5, 15]
                    .map(
                      (n) => DropdownMenuItem(value: n, child: Text('$n 分钟')),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    runVaultAction(context, () => controller.setLockMinutes(v));
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              secondary: const Icon(Icons.screenshot_monitor_outlined),
              title: const Text('截屏与录屏保护'),
              subtitle: const Text(
                '防止系统截屏、录屏与任务预览泄露',
                style: TextStyle(fontSize: 11),
              ),
              value: controller.screenProtection,
              onChanged: (value) async {
                if (!value &&
                    !await confirmAction(
                      context,
                      title: '允许截屏与录屏？',
                      message: '关闭后，系统截图、录屏和投屏可能捕获当前解锁资料。',
                      action: '允许截屏',
                    )) {
                  return;
                }
                if (context.mounted) {
                  await securityAction(
                    context,
                    () => controller.setScreenProtection(value),
                  );
                }
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: controller.lock,
          icon: const Icon(Icons.lock_outline_rounded),
          label: const Text('立即锁定资料库'),
        ),
      ),
      ListTile(
        leading: const Icon(Icons.password),
        title: const Text('更改主密码'),
        onTap: () => changePasswordDialog(context, controller),
      ),
      const SectionTitle('Android 系统集成'),
      ListTile(
        leading: const Icon(Icons.auto_fix_high),
        title: const Text('启用系统自动填写'),
        onTap: () => systemAction(context, PlatformBridge.autofillSettings),
      ),
      ListTile(
        leading: const Icon(Icons.shortcut),
        title: const Text('添加桌面长按快捷方式'),
        onTap: () => systemAction(context, PlatformBridge.shortcuts),
      ),
      ListTile(
        leading: const Icon(Icons.notifications_none),
        title: const Text('显示隐私状态通知'),
        subtitle: const Text('只显示打开入口，不显示任何密码或验证码'),
        onTap: () => systemAction(context, () => PlatformBridge.notify('')),
      ),
      const SectionTitle('外观'),
      Surface(
        padding: const EdgeInsets.all(4),
        child: SwitchListTile(
          secondary: const Icon(Icons.contrast_rounded),
          title: const Text('浅色外观'),
          value: light,
          onChanged: (_) => changeTheme(),
        ),
      ),
      const SectionTitle('连接与配置'),
      ListTile(
        leading: const Icon(Icons.auto_awesome_outlined),
        title: const Text('AI 模型配置'),
        subtitle: const Text(
          '豆包 Pro · 可配置文字与图片模型',
          style: TextStyle(fontSize: 11),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('models'),
      ),
      ListTile(
        leading: const Icon(Icons.alternate_email_rounded),
        title: const Text('邮箱授权管理'),
        subtitle: Text(
          '已配置 ${(controller.repository?.settings['mailAccounts'] as List? ?? []).length} 个邮箱',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('mail'),
      ),
      const SectionTitle('同步与恢复'),
      ListTile(
        leading: const Icon(Icons.cloud_sync_outlined),
        title: const Text('加密备份、恢复与 WebDAV 同步'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => open('backup'),
      ),
      const PrivacyNotice(),
    ],
  );
}

Future<void> systemAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    if (context.mounted) feedback(context, '已请求系统操作');
  } catch (_) {
    if (context.mounted) feedback(context, '系统操作不可用，请在 Android 设置中检查。');
  }
}

Future<void> changePasswordDialog(
  BuildContext context,
  VaultController controller,
) async {
  final old = TextEditingController(),
      next = TextEditingController(),
      repeat = TextEditingController();
  final accepted = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('更改主密码'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: old,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: '当前主密码'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: next,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: '新主密码（至少 12 字符）'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: repeat,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: '再次输入新主密码'),
            ),
            const SizedBox(height: 12),
            const Text('更改后需重新启用生物识别；已有备份仍使用各自的备份口令。'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (next.text == repeat.text && next.text.runes.length >= 12) {
              Navigator.pop(ctx, true);
            } else {
              feedback(ctx, '新密码至少 12 字符，且两次输入须一致');
            }
          },
          child: const Text('确认更改'),
        ),
      ],
    ),
  );
  try {
    if (accepted == true) {
      await controller.changePassword(old.text, next.text);
      if (context.mounted) feedback(context, '主密码已更新');
    }
  } on VaultFailure catch (e) {
    if (context.mounted) feedback(context, e.message);
  } finally {
    old.dispose();
    next.dispose();
    repeat.dispose();
  }
}
