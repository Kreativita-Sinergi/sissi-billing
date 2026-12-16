import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/features/auth/login_page.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets('kolom server lokal kosong bila masih memakai server internet', (
    tester,
  ) async {
    await pumpPage(tester, const LoginPage());
    await tester.tap(find.textContaining('Server internet'));
    await settle(tester);
    await tester.tap(find.text('Server lokal'));
    await settle(tester);
    final field = tester.widget<EditableText>(
      find.byType(EditableText).last,
    );
    expect(field.controller.text, isEmpty);

    await tester.enterText(find.byType(EditableText).last, 'ftp://x');
    await tester.tap(find.text('Simpan'));
    await settle(tester);
    expect(find.textContaining('Alamat belum benar'), findsOneWidget);
  });
}
