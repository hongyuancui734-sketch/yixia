import 'package:flutter/material.dart';

import '../application/credential_flow.dart';
import '../data/vault_repository.dart';
import '../design/components.dart';
import '../design/theme.dart';
import '../domain/vault_item.dart';
import '../localization.dart';
import '../platform/credential_bridge.dart';
import 'editor.dart';

class CredentialPage extends StatefulWidget {
  const CredentialPage({super.key, required this.vault, required this.request});
  final VaultRepository vault;
  final Map<String, dynamic> request;
  @override
  State<CredentialPage> createState() => _CredentialPageState();
}

class _CredentialPageState extends State<CredentialPage> {
  late final flow = CredentialFlow(widget.vault, widget.request);
  VaultItem? draft;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (widget.request['mode'] == 'enumerate') {
      WidgetsBinding.instance.addPostFrameCallback((_) => run(flow.enumerate));
    } else if (widget.request['mode'] == 'create' &&
        flow.options.single['type'] == 'password') {
      draft = flow.passwordDraft();
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => error = copy.credentialFailed);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final option = flow.options.first;
    final creating = widget.request['mode'] == 'create';
    final items = creating || widget.request['mode'] == 'enumerate'
        ? <VaultItem>[]
        : flow
              .candidates(option)
              .where((i) => i.id == widget.request['itemId'])
              .toList();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) CredentialBridge.cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(copy.credentialTitle),
          automaticallyImplyLeading: false,
          actions: [
            AppButtons.text(
              onPressed: busy ? null : CredentialBridge.cancel,
              child: Text(copy.commonCancel),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.page),
          child: AbsorbPointer(
            absorbing: busy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  copy.credentialTarget(
                    (option['rpId'] ?? option['origin'] ?? option['package'])
                        .toString(),
                  ),
                ),
                const SizedBox(height: Space.lg),
                if (busy) const LinearProgressIndicator(),
                if (error != null)
                  StatePanel(
                    icon: Icons.error_outline,
                    title: copy.credentialFailed,
                    message: error!,
                  ),
                if (draft != null)
                  EditorPage(
                    key: ValueKey(draft!.id),
                    item: draft,
                    isDraft: true,
                    newId: widget.vault.newId,
                    back: CredentialBridge.cancel,
                    save: (item) => run(() => flow.savePassword(item)),
                  ),
                if (creating && draft == null)
                  Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          copy.credentialCreatePasskey,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(option['username'] as String? ?? ''),
                        const SizedBox(height: Space.lg),
                        Text(copy.credentialStorageHelp),
                        const SizedBox(height: Space.lg),
                        AppButtons.primary(
                          onPressed: () => run(flow.createPasskey),
                          child: Text(copy.credentialCreatePasskey),
                        ),
                      ],
                    ),
                  ),
                if (!creating && widget.request['mode'] == 'get') ...[
                  if (items.isEmpty)
                    StatePanel(
                      icon: Icons.key_off_outlined,
                      title: copy.credentialNoMatch,
                      message: copy.credentialNoMatchHelp,
                    ),
                  for (final item in items)
                    Surface(
                      child: appListTile(
                        leading: const Icon(Icons.key_outlined),
                        title: Text(item.title),
                        subtitle: Text(item.subtitle),
                        onTap: () => run(() => flow.select(item)),
                      ),
                    ),
                  Text(copy.credentialSelectHelp),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CredentialProviderSetting extends StatefulWidget {
  const CredentialProviderSetting({super.key});
  @override
  State<CredentialProviderSetting> createState() =>
      _CredentialProviderSettingState();
}

class _CredentialProviderSettingState extends State<CredentialProviderSetting>
    with WidgetsBindingObserver {
  late Future<Map<String, dynamic>> state;
  @override
  void initState() {
    super.initState();
    state = CredentialBridge.status();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState value) {
    if (value == AppLifecycleState.resumed) {
      setState(() => state = CredentialBridge.status());
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: state,
    builder: (context, snapshot) {
      final data = snapshot.data;
      final supported = data?['supported'] == true;
      return appListTile(
        leading: const Icon(Icons.vpn_key_outlined),
        title: Text(copy.credentialProvider),
        subtitle: Text(
          data == null
              ? copy.credentialStatusLoading
              : !supported
              ? copy.credentialUnsupported
              : data['enabled'] == true
              ? copy.credentialEnabled
              : copy.credentialDisabled,
        ),
        onTap: !supported
            ? null
            : () async {
                try {
                  await CredentialBridge.settings();
                } catch (_) {
                  if (context.mounted) feedback(context, copy.credentialFailed);
                }
              },
      );
    },
  );
}
