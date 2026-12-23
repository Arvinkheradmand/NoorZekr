import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../core/store.dart';

/// Small shared UI translation helper for app-owned interface copy.
/// Quran translations remain data-driven and are handled by TranslationModel.
String uiText(BuildContext context, String en, String fa, String ar) {
  final language = context.watch<AppStore>().languageCode;
  return switch (language) {
    'fa' => fa,
    'ar' => ar,
    _ => en,
  };
}
