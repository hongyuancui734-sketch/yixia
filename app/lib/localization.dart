import 'package:flutter/widgets.dart';

import 'l10n/app_localizations.dart';

/// The product language is fixed, including messages outside a widget tree.
/// Delegates and the context-free accessor share the generated implementation.
abstract final class AppLocalization {
  static const locale = Locale('zh');
  static const localizationsDelegates = AppLocalizations.localizationsDelegates;
  static const supportedLocales = AppLocalizations.supportedLocales;
  static final messages = lookupAppLocalizations(locale);
}

AppLocalizations get copy => AppLocalization.messages;
