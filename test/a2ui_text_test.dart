import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:running_coach/genui/a2ui_text.dart';

void main() {
  // What the model sent in the before-secure version: a sentence written
  // inside the "children" list.
  const broken = '''
```json
{
  "version": "v0.9",
  "updateComponents": {
    "surfaceId": "program",
    "components": [
      {
        "id": "root",
        "component": "Program",
        "children": [
Volume ini sudah disesuaikan menjadi tiga kali seminggu untuk jarak 10 kilometer.

          "week",
          "card-selasa"
        ]
      }
    ]
  }
}
```''';

  test('repairs a block with prose inside it', () {
    final fixed = A2uiText.repairBrokenBlocks(broken);
    expect(fixed, hasLength(1));
    final json = jsonDecode(fixed.single) as Map<String, dynamic>;
    final comps = (json['updateComponents'] as Map)['components'] as List;
    expect((comps.single as Map)['children'], ['week', 'card-selasa']);
  });

  test('leaves blocks that already parse to genui', () {
    expect(A2uiText.repairBrokenBlocks('```json\n{"a": 1}\n```'), isEmpty);
  });

  test('the coach note keeps only the prose', () {
    expect(
      A2uiText.proseOnly('Halo.\n$broken\nSelamat berlatih.'),
      'Halo.\nVolume ini sudah disesuaikan menjadi tiga kali seminggu '
      'untuk jarak 10 kilometer.\n\nSelamat berlatih.',
    );
  });

  test('normal prose is untouched', () {
    const s = 'Lari santai di hari Selasa.\nIstirahat cukup, ya.';
    expect(A2uiText.proseOnly(s), s);
  });
}
