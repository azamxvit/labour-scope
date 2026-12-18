import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:skillscope/core/app_scope.dart';
import 'package:skillscope/core/auth_controller.dart';
import 'package:skillscope/main.dart';

/// End-to-end against a running backend (default admin / admin123).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester t, [int ms = 1200]) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump();
    }
  }

  Future<void> waitFor(WidgetTester t, Finder f) async {
    for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await t.pump();
    }
    expect(f, findsWidgets);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t, 700);
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await settle(t, 300);
    await t.tap(f);
  }

  Future<void> type(WidgetTester t, int index, String text) async {
    final f = find.byType(TextField).at(index);
    await t.ensureVisible(f);
    await settle(t, 300);
    await t.enterText(f, text);
  }

  testWidgets('login → skill card → review → profile → 401 back to login', (t) async {
    final services = AppServices.create();
    await services.tokens.clear();
    await services.auth.restore();
    await t.pumpWidget(SkillScopeApp(services: services));
    await binding.convertFlutterSurfaceToImage();
    await waitFor(t, find.text('Войти'));
    await settle(t);
    await binding.takeScreenshot('01_login');

    // Wrong password shows the translated server error.
    await type(t, 0, 'admin');
    await type(t, 1, 'wrong');
    await tapText(t, 'Войти');
    await waitFor(t, find.text('Неверное имя пользователя или пароль'));
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await binding.takeScreenshot('02_login_error');

    await tapText(t, 'Регистрация');
    await settle(t);
    await binding.takeScreenshot('03_register');
    await tapText(t, 'Вход');
    await settle(t);

    // Re-typing via the platform keyboard is flaky in drive on the simulator;
    // field editing after a mode switch is covered by test/auth_screen_test.dart.
    t.widget<TextField>(find.byType(TextField).at(1)).controller!.text = 'admin123';
    await tapText(t, 'Войти');
    await waitFor(t, find.text('Фрагменты источников'));
    expect(services.auth.status, AuthStatus.signedIn);
    await settle(t, 1500);
    await binding.takeScreenshot('04_skill_card');

    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
    await settle(t);
    await binding.takeScreenshot('05_skill_card_scrolled');

    await tapText(t, 'Отзыв');
    await settle(t);
    await binding.takeScreenshot('06_review_form');

    await tapText(t, 'Отправить отзыв');
    await settle(t, 600);
    await binding.takeScreenshot('07_review_validation');

    // Fields in order: organization, skill, comment.
    t.widget<TextField>(find.byType(TextField).at(0)).controller!.text = 'ТЭЦ-3';
    t.widget<TextField>(find.byType(TextField).at(1)).controller!.text = 'Диагностика промышленных контроллеров';
    t.widget<TextField>(find.byType(TextField).at(2)).controller!.text = ('Практикант не смог прочитать диагностический буфер ПЛК на линии розлива');
    FocusManager.instance.primaryFocus?.unfocus();
    await tapText(t, 'Отправить отзыв');
    await waitFor(t, find.text('Отзыв отправлен'));
    await settle(t, 1500);
    await binding.takeScreenshot('08_review_sent');

    await tapText(t, 'Профиль');
    await settle(t);
    await binding.takeScreenshot('09_profile');
    await tapText(t, 'Смена пароля');
    await settle(t);
    await binding.takeScreenshot('10_profile_password');

    // Simulate an expired token: the next protected call gets 401.
    await services.tokens.write('expired.token.value');
    await services.auth.refreshProfile().catchError((_) {});
    await waitFor(t, find.text('Сессия истекла, войдите снова'));
    expect(services.auth.status, AuthStatus.signedOut);
    await settle(t);
    await binding.takeScreenshot('11_session_expired');
  });
}
