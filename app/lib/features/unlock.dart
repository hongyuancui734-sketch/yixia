import '../localization.dart';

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
            padding: const EdgeInsets.symmetric(
              horizontal: Space.xl,
              vertical: Space.xxl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(copy.unlockBrand, icon: Icons.all_inbox_outlined),
                    const SizedBox(height: Space.xxl),
                    Icon(
                      setup ? Icons.key_rounded : Icons.lock_outline_rounded,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: Space.xl),
                    Text(
                      failure
                          ? copy.unlockUnavailable
                          : setup
                          ? copy.unlockSetupGreeting
                          : copy.unlockGreeting,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: Space.md),
                    Text(
                      setup ? copy.unlockSetupTitle : copy.unlockPasswordTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      copy.unlockOfflineNotice,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    AppButtons.textIcon(
                      onPressed: controller.busy
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    RecoveryPage(controller: controller),
                              ),
                            ),
                      icon: const Icon(Icons.restore),
                      label: Text(copy.unlockRecoverBackup),
                    ),
                    const SizedBox(height: Space.xl),
                    if (controller.status == VaultStatus.loading)
                      const Center(child: CircularProgressIndicator())
                    else if (!failure) ...[
                      AppInputs.form(
                        controller: password,
                        enabled: !controller.busy,
                        obscureText: !visible,
                        autocorrect: false,
                        enableSuggestions: false,
                        enableIMEPersonalizedLearning: false,
                        decoration: InputDecoration(
                          labelText: copy.unlockMasterPassword,
                          helperText: setup ? copy.unlockPasswordHelp : null,
                          suffixIcon: IconButton(
                            tooltip: visible
                                ? copy.unlockHidePassword
                                : copy.unlockShowPassword,
                            onPressed: () => setState(() => visible = !visible),
                            icon: Icon(
                              visible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => (value ?? '').isEmpty
                            ? copy.unlockPasswordRequired
                            : setup && value!.runes.length < 12
                            ? copy.unlockPasswordTooShort
                            : null,
                        onFieldSubmitted: (_) {
                          if (!setup) submit();
                        },
                      ),
                      if (setup) ...[
                        const SizedBox(height: Space.lg),
                        AppInputs.form(
                          controller: repeat,
                          enabled: !controller.busy,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableIMEPersonalizedLearning: false,
                          decoration: InputDecoration(
                            labelText: copy.unlockRepeatPassword,
                          ),
                          validator: (value) => value == password.text
                              ? null
                              : copy.unlockPasswordMismatch,
                        ),
                        const SizedBox(height: Space.xl),
                        Surface(
                          child: Text(
                            copy.unlockRecoveryWarning,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            copy.unlockAcknowledgeRisk,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          value: acknowledged,
                          onChanged: controller.busy
                              ? null
                              : (v) =>
                                    setState(() => acknowledged = v ?? false),
                        ),
                      ],
                      const SizedBox(height: Space.xl),
                      SizedBox(
                        width: double.infinity,
                        child: AppButtons.primaryIcon(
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
                                ? copy.unlockProcessing
                                : setup
                                ? copy.unlockCreateVault
                                : copy.unlockUnlockVault,
                          ),
                        ),
                      ),
                      if (!setup && controller.biometricEnabled) ...[
                        const SizedBox(height: Space.md),
                        SizedBox(
                          width: double.infinity,
                          child: AppButtons.secondaryIcon(
                            onPressed: controller.busy
                                ? null
                                : controller.unlockBiometric,
                            icon: const Icon(Icons.fingerprint_rounded),
                            label: Text(copy.unlockBiometric),
                          ),
                        ),
                      ],
                    ],
                    if (controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: Space.xl),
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
                        padding: const EdgeInsets.only(top: Space.lg),
                        child: AppButtons.secondary(
                          onPressed: controller.initialize,
                          child: Text(copy.unlockRecheckFile),
                        ),
                      ),
                    const SizedBox(height: Space.xxl),
                    Text(
                      copy.unlockPrivacyNotice,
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
