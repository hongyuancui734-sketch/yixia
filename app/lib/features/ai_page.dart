import '../localization.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../domain/vault_item.dart';
import '../design/components.dart';
import '../platform/platform_bridge.dart';
import '../services/ai_service.dart';
import '../services/ai_workspace.dart';
import '../domain/draft_mapping.dart';
import '../services/secure_http.dart';

class AiPage extends StatefulWidget {
  const AiPage({
    super.key,
    required this.vault,
    required this.review,
    required this.rememberText,
    this.imageMode = false,
    this.initialText = '',
    this.image,
    this.mime = 'image/jpeg',
    this.initialTask = AiTask.extract,
    this.sourceDraft,
    this.selectItem,
    this.service,
    this.initialResult,
    this.resultsChanged,
    this.taskChanged,
    this.busyChanged,
    this.now,
  });
  final VaultRepository vault;
  final ValueChanged<VaultItem> review;
  final ValueChanged<String> rememberText;
  final bool imageMode;
  final String initialText, mime;
  final Uint8List? image;
  final AiTask initialTask;
  final VaultItem? sourceDraft;
  final ValueChanged<VaultItem>? selectItem;
  final AiService? service;
  final AiWorkspaceResult? initialResult;
  final ValueChanged<AiWorkspaceResult?>? resultsChanged;
  final ValueChanged<AiTask>? taskChanged;
  final ValueChanged<bool>? busyChanged;
  final DateTime Function()? now;
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> with WidgetsBindingObserver {
  late final input = TextEditingController(text: widget.initialText);
  late final service = widget.service ?? AiService();
  late final workspace = AiWorkspace(widget.vault, service, now: widget.now);
  late AiTask task = widget.initialTask;
  late String inputDay;
  late AiWorkspaceResult? result = widget.initialResult;

  @override
  void initState() {
    super.initState();
    inputDay = workspace.day;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) workspace.prepare();
    });
  }

  bool busy = false;
  String? error;
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    service.close();
    input.dispose();
    widget.image?.fillRange(0, widget.image!.length, 0);
    super.dispose();
  }

  bool clearPreviousDay({bool preserveInput = false}) {
    workspace.prepare();
    if (inputDay == workspace.day) return false;
    inputDay = workspace.day;
    if (!preserveInput) input.clear();
    widget.rememberText(input.text);
    setState(() => result = null);
    widget.resultsChanged?.call(null);
    return true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) clearPreviousDay();
  }

  Future<void> extract() async {
    if (clearPreviousDay()) {
      feedback(context, copy.aiDailyCleared);
      return;
    }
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
    if (task == AiTask.extract &&
        input.text.trim().isEmpty &&
        widget.image == null) {
      feedback(context, copy.aiInputRequired);
      return;
    }
    if (!await confirmAction(
      context,
      title: copy.aiSendTitle,
      message: task != AiTask.extract
          ? copy.aiVaultDisclosure
          : copy.aiSendDisclosure(
              (Uri.parse(config.baseUrl).host).toString(),
              (vision ? copy.aiImageIncluded : '').toString(),
            ),
      action: copy.aiSendAction,
    )) {
      return;
    }
    if (!mounted) return;
    widget.busyChanged?.call(true);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (task == AiTask.extract) {
        final extracted = await service.extract(
          config,
          input.text,
          image: widget.image,
          mime: widget.mime,
        );
        if (!mounted) return;
        workspace.record(vision ? 'image' : 'text');
        final source = widget.sourceDraft;
        final item = extracted.item(source?.id ?? widget.vault.newId());
        widget.review(
          source == null ? item : mergeAiDraft(source, item, raw: input.text),
        );
      } else {
        final scope = widget.sourceDraft == null
            ? widget.vault.items
            : [widget.sourceDraft!];
        final value = await workspace.run(config, task, input.text, scope);
        if (mounted) {
          setState(() => result = value);
          widget.resultsChanged?.call(value);
        }
      }
    } on ServiceFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => error = copy.aiExtractionFailed);
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.busyChanged?.call(false);
      }
    }
  }

  Future<void> pick(bool camera) async {
    try {
      await PlatformBridge.pickImage(camera: camera);
    } catch (_) {
      if (mounted) feedback(context, copy.aiImagePickerFailed);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.imageMode ? copy.aiImageTitle : copy.aiAssistantTitle,
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 10),
      Text(copy.aiTaskIntroduction),
      const SizedBox(height: 16),
      if (!widget.imageMode)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mode in AiTask.values)
              ChoiceChip(
                label: Text(switch (mode) {
                  AiTask.extract => copy.aiModeExtract,
                  AiTask.search => copy.aiModeSearch,
                  AiTask.organize => copy.aiModeOrganize,
                  AiTask.maintain => copy.aiModeMaintain,
                }),
                selected: task == mode,
                onSelected: busy
                    ? null
                    : (_) => setState(() {
                        task = mode;
                        result = null;
                        widget.resultsChanged?.call(null);
                        widget.taskChanged?.call(mode);
                      }),
              ),
          ],
        ),
      const SizedBox(height: 24),
      if (widget.sourceDraft != null) Text(copy.aiReviewNotice),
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
        Text(copy.aiImageSessionNotice),
      ],
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: busy ? null : () => pick(false),
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(copy.aiPickImage),
          ),
          OutlinedButton.icon(
            onPressed: busy ? null : () => pick(true),
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(copy.aiTakePhoto),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: input,
        onTap: () => clearPreviousDay(),
        onChanged: (value) {
          // Accessibility/IME edits may arrive without a pointer tap. Keep
          // this new input while discarding yesterday's results and history.
          clearPreviousDay(preserveInput: true);
          widget.rememberText(value);
        },
        minLines: 4,
        maxLines: 9,
        maxLength: 30000,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: copy.aiInputLabel,
          hintText: copy.aiInputHint,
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
          label: Text(
            busy
                ? copy.aiExtracting
                : task == AiTask.extract
                ? copy.aiExtractPreview
                : copy.aiRunTask,
          ),
        ),
      ),
      if (result case final value?) ...[
        const SizedBox(height: 16),
        Text(copy.aiReviewNotice),
        if (value.matches.isEmpty && value.proposals.isEmpty)
          Text(copy.aiNoResults),
        for (final item in value.matches)
          ItemTile(item, onTap: () => widget.selectItem?.call(item)),
        for (final proposal in value.proposals)
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  proposal.item.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(proposal.reason),
                OutlinedButton(
                  onPressed: () => widget.review(proposal.item),
                  child: Text(copy.aiReviewProposal),
                ),
              ],
            ),
          ),
      ],
      const PrivacyNotice(),
    ],
  );
}
