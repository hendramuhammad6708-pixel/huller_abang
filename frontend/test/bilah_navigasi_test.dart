import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huller_abang/core/app_theme.dart';
import 'package:huller_abang/core/sesi.dart';
import 'package:huller_abang/home_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<void> masuk(WidgetTester tester, String role) async {
    SharedPreferences.setMockInitialValues({});
    Sesi.instance.api.klien = MockClient((req) async {
      final sukses = req.url.path.endsWith('/login');
      return http.Response(
        jsonEncode({
          'success': sukses,
          'message': 'ok',
          'data': sukses
              ? {
                  'token': 't',
                  'user': {
                    'id': 1,
                    'nama': 'Uji',
                    'username': 'uji',
                    'role': role,
                    'aktif': true,
                  },
                }
              : null,
        }),
        sukses ? 200 : 500,
      );
    });
    await Sesi.instance.login('uji', 'rahasia');

    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HomeShell()),
    );
    await tester.pumpAndSettle();
  }

  Finder diBilah(String teks) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(teks),
  );

  testWidgets('owner: 3 menu utama dan sisanya lewat Lainnya', (tester) async {
    await masuk(tester, 'owner');

    expect(find.byType(NavigationDestination), findsNWidgets(4));
    for (final label in ['Beranda', 'Padi', 'Jemur', 'Lainnya']) {
      expect(diBilah(label), findsOneWidget);
    }

    await tester.tap(diBilah('Lainnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Operator'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Operator'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
  });

  testWidgets('operator: tetap 2 menu tanpa Lainnya', (tester) async {
    await masuk(tester, 'operator');

    expect(find.byType(NavigationDestination), findsNWidgets(2));
    expect(diBilah('Lainnya'), findsNothing);
    expect(diBilah('Padi Masuk'), findsOneWidget);
  });
}
