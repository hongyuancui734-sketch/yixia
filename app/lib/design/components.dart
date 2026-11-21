import '../localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/vault_item.dart';
import '../domain/templates.dart';
import '../security/failure.dart';
import 'theme.dart';

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = Space.cardInsets,
    this.onTap,
    this.color,
    this.border,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color, border;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: color ?? Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Corners.surface),
      side: border == null ? BorderSide.none : BorderSide(color: border!),
    ),
    clipBehavior: Clip.antiAlias,
    child: onTap == null
        ? Padding(padding: padding, child: child)
        : InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = Palette.accent, this.icon});
  final String text;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final foreground = Theme.of(context).brightness == Brightness.dark
        ? color
        : HSLColor.fromColor(color).withLightness(.38).toColor();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.sm,
        vertical: Space.xs,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .04),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: Space.xs),
          ],
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: foreground,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xl, bottom: Space.md),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (action != null)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 32),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: onTap,
            child: Text(action!, style: Theme.of(context).textTheme.labelLarge),
          ),
      ],
    ),
  );
}

class ItemAvatar extends StatelessWidget {
  const ItemAvatar(this.item, {super.key, this.size = 48});
  final VaultItem item;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: item.kind.color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(size * .28),
    ),
    child: Icon(item.kind.icon, color: item.kind.color, size: size * .47),
  );
}

class ItemTile extends StatelessWidget {
  const ItemTile(this.item, {super.key, required this.onTap});
  final VaultItem item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.sm),
    child: Surface(
      onTap: onTap,
      child: Row(
        children: [
          ItemAvatar(item),
          const SizedBox(width: Space.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (expirationLabel(item.templateSpec, item.fields)
                    case final status?)
                  Text(
                    status,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
              ],
            ),
          ),
          if (item.favorite)
            Padding(
              padding: const EdgeInsets.only(left: Space.sm),
              child: Icon(
                Icons.star_rounded,
                color: Theme.of(context).colorScheme.primary,
                size: 16,
              ),
            ),
          const SizedBox(width: Space.sm),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    ),
  );
}

void feedback(BuildContext context, String message) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  String? action,
  String? cancel,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(cancel ?? copy.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(ctx).colorScheme.error,
                  )
                : null,
            child: Text(action ?? copy.commonConfirm),
          ),
        ],
      ),
    ) ??
    false;

class PrivacyNotice extends StatelessWidget {
  const PrivacyNotice({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.xl, bottom: Space.sm),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 14,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Text(
            copy.commonPrivacyNotice,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}

class StatePanel extends StatelessWidget {
  const StatePanel({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
    this.loading = false,
  });
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;
  final bool loading;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        vertical: Space.section,
        horizontal: Space.card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const CircularProgressIndicator()
          else
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: Space.lg),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: Space.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: Space.lg),
              child: OutlinedButton(onPressed: onAction, child: Text(action!)),
            ),
        ],
      ),
    ),
  );
}

bool runVaultAction(BuildContext context, VoidCallback action) {
  try {
    action();
    return true;
  } on VaultFailure catch (e) {
    SafeLog.record(SecurityEvent.operationFailed, e.code);
    feedback(context, e.message);
    return false;
  }
}

/// Page-local actions and inputs use the same native controls and theme.
/// Factories preserve native form keys, semantics, focus and widget identity.
abstract final class AppButtons {
  static FilledButton primary({
    Key? key,
    required VoidCallback? onPressed,
    required Widget child,
    ButtonStyle? style,
  }) =>
      FilledButton(key: key, onPressed: onPressed, style: style, child: child);
  static FilledButton primaryIcon({
    Key? key,
    required VoidCallback? onPressed,
    required Widget label,
    Widget? icon,
    ButtonStyle? style,
  }) => FilledButton.icon(
    key: key,
    onPressed: onPressed,
    style: style,
    icon: icon,
    label: label,
  );
  static OutlinedButton secondary({
    Key? key,
    required VoidCallback? onPressed,
    required Widget child,
    ButtonStyle? style,
  }) => OutlinedButton(
    key: key,
    onPressed: onPressed,
    style: style,
    child: child,
  );
  static OutlinedButton secondaryIcon({
    Key? key,
    required VoidCallback? onPressed,
    required Widget label,
    Widget? icon,
    ButtonStyle? style,
  }) => OutlinedButton.icon(
    key: key,
    onPressed: onPressed,
    style: style,
    icon: icon,
    label: label,
  );
  static TextButton text({
    Key? key,
    required VoidCallback? onPressed,
    required Widget child,
    ButtonStyle? style,
  }) => TextButton(key: key, onPressed: onPressed, style: style, child: child);
  static TextButton textIcon({
    Key? key,
    required VoidCallback? onPressed,
    required Widget label,
    Widget? icon,
    ButtonStyle? style,
  }) => TextButton.icon(
    key: key,
    onPressed: onPressed,
    style: style,
    icon: icon,
    label: label,
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(
    this.title, {
    super.key,
    this.subtitle,
    this.leading,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final Widget? leading, trailing;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (leading != null) ...[leading!, const SizedBox(width: Space.sm)],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            if (subtitle != null) ...[
              const SizedBox(height: Space.sm),
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
    ],
  );
}

class ActionCard extends StatelessWidget {
  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.stacked = false,
  });
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool stacked;
  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (subtitle != null) ...[
          const SizedBox(height: Space.xs),
          Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
    final symbol = Icon(
      icon,
      size: 24,
      color: Theme.of(context).colorScheme.primary,
    );
    return Surface(
      onTap: onTap,
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                symbol,
                const SizedBox(height: Space.md),
                text,
              ],
            )
          : Row(
              children: [
                symbol,
                const SizedBox(width: Space.lg),
                Expanded(child: text),
                const SizedBox(width: Space.sm),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
    );
  }
}

abstract final class AppInputs {
  static TextField text({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    bool? enabled,
    bool autofocus = false,
    bool obscureText = false,
    bool autocorrect = true,
    bool enableSuggestions = true,
    bool enableIMEPersonalizedLearning = true,
    int? maxLength,
    int? maxLines = 1,
    TextInputType? keyboardType,
    InputDecoration? decoration,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) => TextField(
    key: key,
    controller: controller,
    focusNode: focusNode,
    enabled: enabled,
    autofocus: autofocus,
    obscureText: obscureText,
    autocorrect: autocorrect,
    enableSuggestions: enableSuggestions,
    enableIMEPersonalizedLearning: enableIMEPersonalizedLearning,
    maxLength: maxLength,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: decoration,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
  static TextFormField form({
    Key? key,
    TextEditingController? controller,
    FocusNode? focusNode,
    bool? enabled,
    bool autofocus = false,
    bool obscureText = false,
    bool autocorrect = true,
    bool enableSuggestions = true,
    bool enableIMEPersonalizedLearning = true,
    int? maxLength,
    int? maxLines = 1,
    TextInputType? keyboardType,
    InputDecoration? decoration,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onFieldSubmitted,
    List<TextInputFormatter>? inputFormatters,
  }) => TextFormField(
    key: key,
    controller: controller,
    focusNode: focusNode,
    enabled: enabled,
    autofocus: autofocus,
    obscureText: obscureText,
    autocorrect: autocorrect,
    enableSuggestions: enableSuggestions,
    enableIMEPersonalizedLearning: enableIMEPersonalizedLearning,
    maxLength: maxLength,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: decoration,
    validator: validator,
    onChanged: onChanged,
    onFieldSubmitted: onFieldSubmitted,
    inputFormatters: inputFormatters,
  );
}

ListTile appListTile({
  Key? key,
  Widget? leading,
  Widget? title,
  Widget? subtitle,
  Widget? trailing,
  VoidCallback? onTap,
}) => ListTile(
  key: key,
  leading: leading,
  title: title,
  subtitle: subtitle,
  trailing: trailing,
  onTap: onTap,
);

class QuickAction extends StatelessWidget {
  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.hint,
    required this.width,
    required this.tap,
  });
  final IconData icon;
  final String label, hint;
  final double width;
  final VoidCallback tap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: ActionCard(
      icon: icon,
      title: label,
      subtitle: hint,
      onTap: tap,
      stacked: true,
    ),
  );
}
