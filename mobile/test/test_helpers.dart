import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rantau_plus/core/widgets/labeled_field.dart';

final testBaseUrl = Uri.parse('http://127.0.0.1:8080');

http.Response payload(Map<String, Object?> data, [int status = 200]) =>
    http.Response(
      jsonEncode({'data': data}),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response apiError(int status, String code, String message) =>
    http.Response(
      jsonEncode({
        'error': {'code': code, 'message': message},
      }),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, Object?> tokens(String suffix) => {
  'access_token': 'access-$suffix',
  'refresh_token': 'refresh-$suffix',
};

/// Field di bawah label [LabeledField], atau field biasa dengan labelText.
Finder fieldFor(String label) {
  final labeled = find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextFormField),
  );
  return labeled.evaluate().isNotEmpty
      ? labeled
      : find.widgetWithText(TextFormField, label);
}

extension AppTester on WidgetTester {
  void useTallScreen() {
    view.physicalSize = const Size(900, 1600);
    view.devicePixelRatio = 1;
    addTearDown(view.resetPhysicalSize);
    addTearDown(view.resetDevicePixelRatio);
  }

  Future<void> tapText(String text) => tapOn(find.text(text));

  Future<void> tapOn(Finder target) async {
    await ensureVisible(target);
    await tap(target);
    await pumpAndSettle();
  }

  Future<void> enter(String label, String value) async {
    final field = fieldFor(label);
    await ensureVisible(field);
    await enterText(field, value);
    await pumpAndSettle();
  }
}
