import 'dart:convert';
import 'dart:io';

import 'package:birikim_portfoy/src/core/localization/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('privacy policy language checklist covers every app language', () {
    final documentLanguages = (jsonDecode(
      File('tool/privacy_policy_languages.json').readAsStringSync(),
    ) as List<dynamic>).cast<String>();
    final appTags = appLanguages.map((language) => language.tag).toList();
    expect(documentLanguages.toSet().length, documentLanguages.length,
        reason: 'Duplicate privacy policy languages should be removed.');
    expect(appTags.toSet().length, appTags.length,
        reason: 'Duplicate app language tags should be removed.');
    expect(documentLanguages.toSet(), appTags.toSet(),
        reason: 'Update and review the public privacy policy in every supported '
            'language, then update the checklist. See docs/privacy-policy-maintenance.md.');
  });
}
