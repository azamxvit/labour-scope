import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skillscope/core/app_scope.dart';
import 'package:skillscope/ui/screens/auth_screen.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('fields stay editable after switching modes', (t) async {
    await t.binding.setSurfaceSize(const Size(402, 874));
    final services = AppServices.create();
    await t.pumpWidget(AppScope(services: services, child: const MaterialApp(home: AuthScreen())));
    await t.pump(const Duration(seconds: 1));
    await t.enterText(find.byType(TextField).at(1), 'wrong');
    await t.tap(find.text('Регистрация'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(TextField), findsNWidgets(4));
    await t.tap(find.text('Вход'));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(TextField), findsNWidgets(2));
    await t.enterText(find.byType(TextField).at(1), 'admin123');
    expect(t.widget<TextField>(find.byType(TextField).at(1)).controller!.text, 'admin123');
  });
}
