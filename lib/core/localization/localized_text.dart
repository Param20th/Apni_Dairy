import 'package:flutter/widgets.dart';

extension LocalizedText on BuildContext {
  bool get isEnglish => Localizations.localeOf(this).languageCode == 'en';

  String copy({required String hi, required String en}) => isEnglish ? en : hi;
}
