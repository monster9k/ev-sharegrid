import 'package:flutter/widgets.dart';

import '../data/locale_controller.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

AppLocalizations get currentL10n =>
    lookupAppLocalizations(appLocaleController.value);

extension L10nContext on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? currentL10n;
}
