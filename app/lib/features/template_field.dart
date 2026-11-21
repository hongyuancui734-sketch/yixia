import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/bank_data.dart';
import '../domain/templates.dart';
import '../localization.dart';
import '../design/components.dart';

/// Shared field renderer; pages own controllers and saving, not field semantics.
class TemplateField extends StatefulWidget {
  const TemplateField({
    super.key,
    required this.spec,
    required this.controller,
    required this.sensitive,
    required this.onChanged,
    this.validator,
    this.formFieldKey,
    this.focusNode,
    this.generate,
  });
  final GlobalKey<FormFieldState<String>>? formFieldKey;
  final FocusNode? focusNode;
  final FieldSpec spec;
  final TextEditingController controller;
  final bool sensitive;
  final VoidCallback onChanged;
  final FormFieldValidator<String>? validator;
  final VoidCallback? generate;
  @override
  State<TemplateField> createState() => _TemplateFieldState();
}

class _TemplateFieldState extends State<TemplateField> {
  bool visible = false;
  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final secret = widget.sensitive;
    if (spec.type == FieldType.singleChoice &&
        spec.options.contains(widget.controller.text)) {
      return DropdownButtonFormField<String>(
        key: widget.formFieldKey,
        focusNode: widget.focusNode,
        validator: widget.validator,
        initialValue: widget.controller.text,
        isExpanded: true,
        decoration: InputDecoration(labelText: spec.label),
        items: spec.options
            .map((v) => DropdownMenuItem(value: v, child: Text(v)))
            .toList(),
        onChanged: (v) {
          if (v != null) {
            widget.controller.text = v;
            widget.onChanged();
          }
        },
      );
    }
    final warning = spec.warning(widget.controller.text);
    final keyboard = switch (spec.type) {
      FieldType.cardNumber ||
      FieldType.expiry ||
      FieldType.number ||
      FieldType.identityNumber => TextInputType.text,
      FieldType.phone => TextInputType.phone,
      FieldType.email => TextInputType.emailAddress,
      FieldType.url => TextInputType.url,
      FieldType.date => TextInputType.datetime,
      FieldType.multiline || FieldType.dateRange => TextInputType.multiline,
      _ =>
        spec.autofillRole == AutofillRole.username
            ? TextInputType.emailAddress
            : TextInputType.text,
    };
    final actualKeyboard =
        [
          FieldType.cardNumber,
          FieldType.expiry,
          FieldType.number,
        ].contains(spec.type)
        ? TextInputType.number
        : keyboard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppInputs.form(
          key: widget.formFieldKey,
          focusNode: widget.focusNode,
          controller: widget.controller,
          obscureText: secret && !visible,
          keyboardType: actualKeyboard,
          autocorrect: !secret,
          enableSuggestions: !secret,
          maxLines: secret ? 1 : (spec.type == FieldType.multiline ? 4 : 1),
          inputFormatters: [
            if ([
              FieldType.cardNumber,
              FieldType.expiry,
              FieldType.phone,
              FieldType.identityNumber,
            ].contains(spec.type))
              TemplateInputFormatter(spec),
          ],
          validator: widget.validator ?? (value) => spec.validate(value ?? ''),
          onChanged: (_) => widget.onChanged(),
          decoration: InputDecoration(
            labelText: spec.label,
            hintText: spec.hint,
            helperText:
                warning ?? (secret ? copy.editorSensitiveFieldHelp : null),
            helperMaxLines: 3,
            suffixIcon: secret || widget.generate != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.generate != null)
                        IconButton(
                          tooltip: copy.editorGeneratePasswordTooltip,
                          onPressed: widget.generate,
                          icon: const Icon(Icons.casino_outlined),
                        ),
                      if (secret)
                        IconButton(
                          tooltip: visible
                              ? copy.detailHideField(spec.label)
                              : copy.detailShowField(spec.label),
                          onPressed: () => setState(() => visible = !visible),
                          icon: Icon(
                            visible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                    ],
                  )
                : null,
          ),
        ),
        if (spec.suggestions.isNotEmpty ||
            (spec.type == FieldType.singleChoice &&
                !spec.options.contains(widget.controller.text)))
          AppButtons.textIcon(
            icon: const Icon(Icons.arrow_drop_down),
            label: Text(copy.templateChooseValue),
            onPressed: () async {
              final values = spec.suggestions.isNotEmpty
                  ? spec.suggestions
                  : spec.options;
              final value = await showModalBottomSheet<String>(
                context: context,
                showDragHandle: true,
                useSafeArea: true,
                isScrollControlled: values.length > 12,
                builder: (context) => _SuggestionSheet(values: values),
              );
              if (value != null && mounted) {
                widget.controller.text = value;
                widget.onChanged();
              }
            },
          ),
      ],
    );
  }
}

/// 常用选项选择表：短名单直接列全；长名单（如开户银行）带搜索框，
/// 筛选支持中文子串，银行另支持全拼与拼音首字母（见 bank_data.dart）。
class _SuggestionSheet extends StatefulWidget {
  const _SuggestionSheet({required this.values});

  final List<String> values;

  @override
  State<_SuggestionSheet> createState() => _SuggestionSheetState();
}

class _SuggestionSheetState extends State<_SuggestionSheet> {
  var query = '';

  @override
  Widget build(BuildContext context) {
    final searchable = widget.values.length > 12;
    if (!searchable) {
      return ListView(
        shrinkWrap: true,
        children: [
          for (final value in widget.values)
            appListTile(
              title: Text(value),
              onTap: () => Navigator.pop(context, value),
            ),
        ],
      );
    }
    final filtered = [
      for (final value in widget.values)
        if (suggestionMatchesQuery(value, query)) value,
    ];
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.72,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: copy.suggestionSearchHint,
              ),
              onChanged: (value) => setState(() => query = value),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final value = filtered[index];
                return appListTile(
                  title: Text(value),
                  onTap: () => Navigator.pop(context, value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class TemplateInputFormatter extends TextInputFormatter {
  TemplateInputFormatter(this.spec);
  final FieldSpec spec;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    // Delete a separator together with its preceding digit, rather than trapping the cursor.
    var text = newValue.text;
    if (oldValue.text.length == text.length + 1 &&
        newValue.selection.isCollapsed &&
        newValue.selection.baseOffset > 0 &&
        newValue.selection.baseOffset < oldValue.text.length &&
        [' ', '/'].contains(oldValue.text[newValue.selection.baseOffset]) &&
        [
          FieldType.cardNumber,
          FieldType.phone,
          FieldType.expiry,
        ].contains(spec.type)) {
      final offset = newValue.selection.baseOffset;
      text = text.replaceRange(offset - 1, offset, '');
    }
    final normalized = spec.normalize(text);
    final result = spec.type == FieldType.expiry
        ? normalized
        : spec.display(normalized);
    final before = newValue.selection.baseOffset.clamp(0, text.length);
    final count = text
        .substring(0, before)
        .replaceAll(RegExp(r'[\s/]'), '')
        .length;
    var offset = 0;
    var seen = 0;
    while (offset < result.length && seen < count) {
      if (!RegExp(r'[\s/]').hasMatch(result[offset])) seen++;
      offset++;
    }
    return TextEditingValue(
      text: result,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
