import 'package:flutter/material.dart';

import '../data/vault_repository.dart';
import '../design/components.dart';
import '../domain/autofill.dart';
import '../localization.dart';

Future<void> confirmReturnedAutofill(
  BuildContext context,
  VaultRepository vault,
  AutofillLoginAttempt attempt,
) async {
  if (!attempt.beginQuestion()) return;
  final confirmed = await confirmAction(
    context,
    title: copy.autofillLoginQuestion,
    message: copy.autofillLoginExplanation,
    action: copy.autofillLoginSucceeded,
    cancel: copy.autofillLoginFailed,
  );
  final links = attempt.answer(confirmed: confirmed);
  if (!context.mounted || links.isEmpty) return;
  // A lock/disposal while the question was visible invalidates the write.
  try {
    vault.recordAutofillOutcome(links, succeeded: true, pageError: false);
  } catch (_) {
    // An unanswered/expired session must never learn after unlocking again.
  }
}
