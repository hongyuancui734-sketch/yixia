import '../localization.dart';
import 'credential_page.dart';
import '../design/theme.dart';

import 'package:flutter/material.dart';

import '../design/components.dart';
import '../utils/time_format.dart';
import '../application/vault_controller.dart';
import '../security/failure.dart';
import '../data/vault_repository.dart';
import '../services/ai_service.dart';
import '../services/ai_prompts.dart';
import '../services/ai_workspace.dart';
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
  final text = List.generate(3, (_) => TextEditingController());
  final vision = List.generate(3, (_) => TextEditingController());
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
      final values = [c.baseUrl, c.model, c.apiKey];
      for (var i = 0; i < 3; i++) {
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
        'visionConfig': {
          ...config(vision, visionProtocol).toJson(),
          'prompt': AiPrompts.vision,
        },
        'separateVision': separate,
      });
      feedback(context, copy.settingsModelConfigSaved);
    } catch (_) {
      feedback(context, copy.settingsModelConfigSaveFailed);
    }
  }

  Future<void> test(bool image) async {
    setState(() => busy = true);
    try {
      final vault = widget.preferences.vault;
      if (vault != null) AiWorkspace(vault, service).prepare();
      final c = image && separate
          ? config(vision, visionProtocol)
          : config(text, protocol);
      await service.complete(c, '连接测试：请只回复 OK。这是虚构测试，不含私人资料。');
      if (mounted) feedback(context, copy.settingsModelConnectionSucceeded);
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
          decoration: InputDecoration(
            labelText: copy.settingsEndpointLabel,
            helperText: copy.settingsEndpointHelp,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: f[2],
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: InputDecoration(
            labelText: copy.settingsKeyLabel,
            helperText: copy.settingsKeyHelp,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: f[1],
          decoration: InputDecoration(
            labelText: copy.settingsModelLabel,
            helperText: copy.settingsModelHelp,
            helperMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: p,
          decoration: InputDecoration(
            labelText: copy.settingsProtocolLabel,
            helperText: copy.settingsProtocolHelp,
            helperMaxLines: 3,
          ),
          items: ['OpenAI 兼容', 'Anthropic']
              .map(
                (v) => DropdownMenuItem(
                  value: v,
                  child: Text(
                    v == 'Anthropic'
                        ? copy.settingsProtocolAnthropic
                        : copy.settingsProtocolOpenAi,
                  ),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) change(v);
          },
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        copy.settingsAiTitle,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 8),
      Text(copy.settingsAiIntroduction),
      SectionTitle(copy.settingsTextModelSection),
      fields(text, protocol, (v) => setState(() => protocol = v)),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(copy.settingsSeparateVision),
        subtitle: Text(copy.settingsSeparateVisionHelp),
        value: separate,
        onChanged: (v) => setState(() => separate = v),
      ),
      if (separate) ...[
        SectionTitle(copy.settingsVisionModelSection),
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
            child: Text(
              busy ? copy.settingsConnecting : copy.settingsTestTextConnection,
            ),
          ),
          if (separate)
            OutlinedButton(
              onPressed: busy ? null : () => test(true),
              child: Text(copy.settingsTestVisionConnection),
            ),
        ],
      ),
      const SizedBox(height: 16),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: save,
          child: Text(copy.settingsSaveModelConfig),
        ),
      ),
      const SizedBox(height: 16),
      Text(copy.settingsModelTestNotice),
      SectionTitle(copy.settingsAiAuditSection),
      for (final entry
          in (widget.preferences.vault?.settings['aiAudit'] as List? ?? [])
              .take(5))
        Text(
          copy.settingsAiAudit(
            (formatStoredTime(entry['at'] as String? ?? '')).toString(),
            (entry['type'] == 'image'
                    ? copy.settingsAuditImage
                    : copy.settingsAuditText)
                .toString(),
            (entry['status']).toString(),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      Text(copy.settingsAuditPrivacy, style: TextStyle(fontSize: 11)),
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
      PageHeading(copy.settingsTitle, subtitle: copy.settingsIntroduction),
      SectionTitle(copy.settingsProtectionSection),
      Surface(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            appListTile(
              leading: Icon(Icons.key_outlined),
              title: Text(copy.settingsPasswordConfigured),
              subtitle: Text(
                copy.settingsPasswordPurpose,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint_rounded),
              title: Text(copy.settingsBiometric),
              subtitle: Text(
                copy.settingsBiometricHelp,
                style: Theme.of(context).textTheme.bodySmall,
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
            appListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(copy.settingsIdleLock),
              subtitle: Text(
                copy.settingsIdleLockHelp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: DropdownButtonFormField<int>(
                initialValue: controller.lockMinutes,
                decoration: InputDecoration(
                  labelText: copy.settingsLockDurationLabel,
                ),
                items: [1, 5, 15]
                    .map(
                      (n) => DropdownMenuItem(
                        value: n,
                        child: Text(copy.settingsLockMinutes((n).toString())),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    runVaultAction(context, () => controller.setLockMinutes(v));
                  }
                },
              ),
            ),
            const SizedBox(height: Space.lg),
            SwitchListTile(
              secondary: const Icon(Icons.screenshot_monitor_outlined),
              title: Text(copy.settingsScreenProtection),
              subtitle: Text(
                copy.settingsScreenProtectionHelp,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              value: controller.screenProtection,
              onChanged: (value) async {
                if (!value &&
                    !await confirmAction(
                      context,
                      title: copy.settingsAllowCaptureTitle,
                      message: copy.settingsAllowCaptureDisclosure,
                      action: copy.settingsAllowCapture,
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
      const SizedBox(height: Space.xl),
      SizedBox(
        width: double.infinity,
        child: AppButtons.primaryIcon(
          onPressed: controller.lock,
          icon: const Icon(Icons.lock_outline_rounded),
          label: Text(copy.settingsLockNow),
        ),
      ),
      appListTile(
        leading: const Icon(Icons.password),
        title: Text(copy.settingsChangePassword),
        onTap: () => changePasswordDialog(context, controller),
      ),
      SectionTitle(copy.settingsIntegrationSection),
      const CredentialProviderSetting(),
      appListTile(
        leading: const Icon(Icons.auto_fix_high),
        title: Text(copy.settingsEnableAutofill),
        onTap: () => systemAction(context, PlatformBridge.autofillSettings),
      ),
      appListTile(
        leading: const Icon(Icons.shortcut),
        title: Text(copy.settingsAddShortcuts),
        onTap: () => systemAction(context, PlatformBridge.shortcuts),
      ),
      appListTile(
        leading: const Icon(Icons.notifications_none),
        title: Text(copy.settingsShowNotification),
        subtitle: Text(copy.settingsNotificationPrivacy),
        onTap: () => systemAction(context, () => PlatformBridge.notify('')),
      ),
      SectionTitle(copy.settingsAppearanceSection),
      Surface(
        padding: EdgeInsets.zero,
        child: SwitchListTile(
          secondary: const Icon(Icons.contrast_rounded),
          title: Text(copy.settingsLightTheme),
          value: light,
          onChanged: (_) => changeTheme(),
        ),
      ),
      SectionTitle(copy.settingsConnectionsSection),
      appListTile(
        leading: const Icon(Icons.auto_awesome_outlined),
        title: Text(copy.settingsAiTitle),
        subtitle: Text(
          copy.settingsAiSettingsSummary,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('models'),
      ),
      appListTile(
        leading: const Icon(Icons.alternate_email_rounded),
        title: Text(copy.settingsOpenMailSettings),
        subtitle: Text(
          copy.settingsMailboxCount(
            ((controller.repository?.settings['mailAccounts'] as List? ?? [])
                    .length)
                .toString(),
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => open('mail'),
      ),
      SectionTitle(copy.settingsSyncSection),
      appListTile(
        leading: const Icon(Icons.cloud_sync_outlined),
        title: Text(copy.settingsOpenBackup),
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
    if (context.mounted) feedback(context, copy.settingsSystemRequested);
  } catch (_) {
    if (context.mounted) feedback(context, copy.settingsSystemUnavailable);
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
      title: Text(copy.settingsChangePassword),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: old,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: copy.settingsCurrentPasswordLabel,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: next,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: copy.settingsNewPasswordLabel,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: repeat,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: copy.settingsRepeatPasswordLabel,
              ),
            ),
            const SizedBox(height: 12),
            Text(copy.settingsChangePasswordNotice),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(copy.settingsCancelChange),
        ),
        FilledButton(
          onPressed: () {
            if (next.text == repeat.text && next.text.runes.length >= 12) {
              Navigator.pop(ctx, true);
            } else {
              feedback(ctx, copy.settingsPasswordInvalid);
            }
          },
          child: Text(copy.settingsConfirmPasswordChange),
        ),
      ],
    ),
  );
  try {
    if (accepted == true) {
      await controller.changePassword(old.text, next.text);
      if (context.mounted) feedback(context, copy.settingsPasswordChanged);
    }
  } on VaultFailure catch (e) {
    if (context.mounted) feedback(context, e.message);
  } finally {
    old.dispose();
    next.dispose();
    repeat.dispose();
  }
}
