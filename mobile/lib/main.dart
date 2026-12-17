import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_scope.dart';
import 'core/auth_controller.dart';
import 'theme/app_theme.dart';
import 'theme/tokens.dart';
import 'ui/home_shell.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/widgets/controls.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  final services = AppServices.create()..auth.restore();
  runApp(SkillScopeApp(services: services));
}

class SkillScopeApp extends StatelessWidget {
  const SkillScopeApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        title: 'SkillScope',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}

/// Routes by session state. A 401 anywhere flips the state and lands here on login.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = AppScope.of(context).auth.status;
    return AnimatedSwitcher(
      duration: AppMotion.enter,
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.curve,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.985, end: 1.0).animate(a), child: child),
      ),
      child: switch (status) {
        AuthStatus.unknown => const _Splash(key: ValueKey('splash')),
        AuthStatus.signedOut => const AuthScreen(key: ValueKey('auth')),
        AuthStatus.signedIn => const HomeShell(key: ValueKey('home')),
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.accent,
      body: Center(child: BrandMark(inverted: true, size: 44)),
    );
  }
}
