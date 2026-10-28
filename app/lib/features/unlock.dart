import 'package:flutter/material.dart';

import '../application/vault_controller.dart';
import '../design/components.dart';
import '../design/theme.dart';
import 'recovery_page.dart';

class UnlockPage extends StatefulWidget {
  const UnlockPage({super.key, required this.controller});
  final VaultController controller;
  @override
  State<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<UnlockPage> {
  final password = TextEditingController(), repeat = TextEditingController();
  final form = GlobalKey<FormState>();
  bool visible = false, acknowledged = false;
  @override
  void dispose() {
    password.clear();
    repeat.clear();
    password.dispose();
    repeat.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || widget.controller.busy) return;
    final setup = widget.controller.status == VaultStatus.setup;
    if (setup && !acknowledged) return;
    final value = password.text;
    password.clear();
    repeat.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    if (setup) {
      await widget.controller.create(value);
    } else {
      await widget.controller.unlock(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final setup = controller.status == VaultStatus.setup;
    final failure = controller.status == VaultStatus.failure;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Pill('忆匣 · 私人资料库', icon: Icons.all_inbox_outlined),
                    const SizedBox(height: 38),
                    Icon(
                      setup ? Icons.key_rounded : Icons.lock_outline_rounded,
                      size: 52,
                      color: Palette.accent,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      failure
                          ? '资料库暂不可用'
                          : setup
                          ? '为重要的事，\n设置一把钥匙。'
                          : '欢迎回来。\n解锁你的私人空间。',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      setup ? '设置主密码' : '主密码解锁',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '本地解锁 · 无需联网',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextButton.icon(
                      onPressed: controller.busy
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    RecoveryPage(controller: controller),
                              ),
                            ),
                      icon: const Icon(Icons.restore),
                      label: const Text('从加密备份恢复'),
                    ),
                    const SizedBox(height: 28),
                    if (controller.status == VaultStatus.loading)
                      const Center(child: CircularProgressIndicator())
                    else if (!failure) ...[
                      TextFormField(
                        controller: password,
                        enabled: !controller.busy,
                        obscureText: !visible,
                        autocorrect: false,
                        enableSuggestions: false,
                        enableIMEPersonalizedLearning: false,
                        decoration: InputDecoration(
                          labelText: '主密码',
                          helperText: setup ? '至少 12 个字符，建议使用较长的独有词组' : null,
                          suffixIcon: IconButton(
                            tooltip: visible ? '隐藏主密码' : '显示主密码',
                            onPressed: () => setState(() => visible = !visible),
                            icon: Icon(
                              visible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => (value ?? '').isEmpty
                            ? '请输入主密码'
                            : setup && value!.runes.length < 12
                            ? '主密码至少 12 个字符'
                            : null,
                        onFieldSubmitted: (_) {
                          if (!setup) submit();
                        },
                      ),
                      if (setup) ...[
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: repeat,
                          enabled: !controller.busy,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableIMEPersonalizedLearning: false,
                          decoration: const InputDecoration(
                            labelText: '再次输入主密码',
                          ),
                          validator: (value) =>
                              value == password.text ? null : '两次输入不一致',
                        ),
                        const SizedBox(height: 20),
                        Surface(
                          child: Text(
                            '请妥善记住主密码，并及时导出加密备份、单独保管恢复码。忘记主密码后可用备份恢复；没有备份、可用主密码或生物识别时，无法找回资料。',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            '我已理解本地存储与无法找回的风险',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: acknowledged,
                          onChanged: controller.busy
                              ? null
                              : (v) =>
                                    setState(() => acknowledged = v ?? false),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: controller.busy || (setup && !acknowledged)
                              ? null
                              : submit,
                          icon: controller.busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  setup
                                      ? Icons.lock_rounded
                                      : Icons.lock_open_rounded,
                                  size: 20,
                                ),
                          label: Text(
                            controller.busy
                                ? '正在安全处理…'
                                : setup
                                ? '创建加密资料库'
                                : '解锁资料库',
                          ),
                        ),
                      ),
                      if (!setup && controller.biometricEnabled) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: controller.busy
                                ? null
                                : controller.unlockBiometric,
                            icon: const Icon(Icons.fingerprint_rounded),
                            label: const Text('使用指纹 / 人脸解锁'),
                          ),
                        ),
                      ],
                    ],
                    if (controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 20),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            controller.error!.message,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    if (failure)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: OutlinedButton(
                          onPressed: controller.initialize,
                          child: const Text('重新检查原文件'),
                        ),
                      ),
                    const SizedBox(height: 32),
                    Text(
                      '本地加密保存\n仅在解锁期间访问资料',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
