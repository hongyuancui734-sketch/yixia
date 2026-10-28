import 'package:flutter/material.dart';

import '../design/components.dart';
import '../application/vault_controller.dart';
import '../security/failure.dart';

class ModelPreferences extends ChangeNotifier {
  bool separateVision = false;
  String baseUrl = '', model = '', protocol = 'OpenAI 兼容';
  String visionUrl = '', visionModel = '', visionProtocol = 'OpenAI 兼容';
  String textPrompt = '', imagePrompt = '';
  // No API key is retained by the phase-one application.
  int lockMinutes = 5;
  void setLockMinutes(int value) {
    lockMinutes = value;
    notifyListeners();
  }
}

class ModelPage extends StatefulWidget {
  const ModelPage({super.key, required this.preferences});
  final ModelPreferences preferences;
  @override
  State<ModelPage> createState() => _ModelPageState();
}

class _ModelPageState extends State<ModelPage> {
  late final TextEditingController url,
      model,
      visionUrl,
      visionModel,
      textPrompt,
      imagePrompt;
  final keyInput = TextEditingController(), visionKey = TextEditingController();
  late String protocol, visionProtocol;
  late bool separate;
  @override
  void initState() {
    super.initState();
    final p = widget.preferences;
    url = TextEditingController(text: p.baseUrl);
    model = TextEditingController(text: p.model);
    visionUrl = TextEditingController(text: p.visionUrl);
    visionModel = TextEditingController(text: p.visionModel);
    textPrompt = TextEditingController(text: p.textPrompt);
    imagePrompt = TextEditingController(text: p.imagePrompt);
    protocol = p.protocol;
    visionProtocol = p.visionProtocol;
    separate = p.separateVision;
  }

  @override
  void dispose() {
    for (final c in [
      url,
      model,
      visionUrl,
      visionModel,
      textPrompt,
      imagePrompt,
      keyInput,
      visionKey,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void save() {
    for (final c in [url, if (separate) visionUrl]) {
      if (c.text.isNotEmpty &&
          (Uri.tryParse(c.text)?.scheme != 'https' ||
              (Uri.tryParse(c.text)?.host.isEmpty ?? true))) {
        feedback(context, 'Base URL 需要有效的 HTTPS 地址');
        return;
      }
    }
    final p = widget.preferences;
    p.baseUrl = url.text.trim();
    p.model = model.text.trim();
    p.protocol = protocol;
    p.separateVision = separate;
    p.visionUrl = visionUrl.text.trim();
    p.visionModel = visionModel.text.trim();
    p.visionProtocol = visionProtocol;
    p.textPrompt = textPrompt.text;
    p.imagePrompt = imagePrompt.text;
    keyInput.clear();
    visionKey.clear();
    feedback(context, '模型预览配置已保存至本次会话；API Key 已清空，不作保存');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('AI 模型配置', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text('两个角色，清晰分工。服务商由你选择。', style: Theme.of(context).textTheme.bodySmall),
      const PrivacyNotice(),
      const SectionTitle('文字模型'),
      _config(
        url,
        model,
        keyInput,
        protocol,
        (v) => setState(() => protocol = v),
      ),
      const SizedBox(height: 18),
      Surface(
        padding: const EdgeInsets.all(8),
        child: SwitchListTile(
          title: const Text('图片模型独立配置', style: TextStyle(fontSize: 14)),
          subtitle: const Text(
            '默认与文字模型共用同一套 API',
            style: TextStyle(fontSize: 11),
          ),
          value: separate,
          onChanged: (v) => setState(() => separate = v),
        ),
      ),
      if (separate) ...[
        const SectionTitle('图片识别模型'),
        _config(
          visionUrl,
          visionModel,
          visionKey,
          visionProtocol,
          (v) => setState(() => visionProtocol = v),
        ),
      ],
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: () => feedback(context, '连接测试未接入：阶段三才会发起真实 API 请求'),
        icon: const Icon(Icons.cable_rounded),
        label: const Text('测试连接 · 尚未接入'),
      ),
      const SectionTitle('提示词管理'),
      Text(
        '初始内容为空，由你自行填写。当前版本仅支持会话内编辑保存，不发送任何请求。',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 14),
      TextField(
        controller: textPrompt,
        maxLines: 5,
        decoration: const InputDecoration(
          labelText: '文字提示词编辑器',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: imagePrompt,
        maxLines: 5,
        decoration: const InputDecoration(
          labelText: '图片提示词编辑器',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: save, child: const Text('保存预览配置')),
      ),
      const SizedBox(height: 18),
      Text(
        '外部处理边界：启用云端 AI 后，当前任务所选资料会发给所配置服务商。同步端到端加密不覆盖该处理过程。API Key 的系统安全存储与调用审计尚未实施。',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
  Widget _config(
    TextEditingController u,
    TextEditingController m,
    TextEditingController k,
    String p,
    ValueChanged<String> changed,
  ) => Surface(
    child: Column(
      children: [
        TextField(
          controller: u,
          decoration: const InputDecoration(
            labelText: 'Base URL',
            hintText: 'https://…',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: k,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'API Key',
            helperText: '请勿输入真实密钥；本阶段不保存',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: m,
          decoration: const InputDecoration(labelText: '模型 ID'),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: p,
          decoration: const InputDecoration(labelText: '接口协议类型'),
          items: [
            'OpenAI 兼容',
            'Anthropic',
            '自定义（待适配）',
          ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (v) {
            if (v != null) {
              changed(v);
            }
          },
        ),
      ],
    ),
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
              subtitle: const Text('切到后台会立即锁定', style: TextStyle(fontSize: 11)),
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
        subtitle: const Text('预览配置 · 尚未接入 API', style: TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('models'),
      ),
      ListTile(
        leading: const Icon(Icons.alternate_email_rounded),
        title: const Text('邮箱授权管理'),
        subtitle: const Text('尚未连接邮箱', style: TextStyle(fontSize: 11)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('mail'),
      ),
      const SectionTitle('同步与恢复'),
      const Surface(
        child: Text('当前没有云同步、恢复密钥或可信设备恢复。卸载、清除应用数据或丢失设备密钥可能永久失去资料。请妥善保管主密码。'),
      ),
      const PrivacyNotice(),
    ],
  );
}
