import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';

enum AuthMode { login, register }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _email = TextEditingController();
  final _fullName = TextEditingController();

  late final _sheet = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();

  AuthMode _mode = AuthMode.login;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final auth = AppScope.read(context).auth;
    if (auth.sessionExpired) _error = 'Сессия истекла, войдите снова';
  }

  @override
  void dispose() {
    _sheet.dispose();
    for (final c in [_username, _password, _email, _fullName]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isLogin => _mode == AuthMode.login;

  void _switch(AuthMode m) {
    if (m == _mode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _mode = m;
      _error = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = AppScope.read(context).auth;
    try {
      if (_isLogin) {
        await auth.login(_username.text, _password.text);
      } else {
        await auth.register(
          email: _email.text,
          username: _username.text,
          password: _password.text,
          fullName: _fullName.text,
        );
      }
      TextInput.finishAutofillContext();
    } on ApiException catch (e) {
      HapticFeedback.mediumImpact();
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    final top = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.accent,
        resizeToAvoidBottomInset: true,
        body: Column(children: [
          // Header collapses while typing, so the form keeps the screen.
          AnimatedContainer(
            duration: AppMotion.enter,
            curve: AppMotion.curve,
            padding: EdgeInsets.fromLTRB(AppSpace.s24, top + AppSpace.s24, AppSpace.s24, AppSpace.s32),
            width: double.infinity,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Reveal(child: BrandMark(inverted: true)),
              AnimatedSize(
                duration: AppMotion.enter,
                curve: AppMotion.curve,
                alignment: Alignment.topLeft,
                child: keyboard ? const SizedBox(width: double.infinity) : const _Intro(),
              ),
            ]),
          ),
          Expanded(
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                  .animate(CurvedAnimation(parent: _sheet, curve: AppMotion.curve)),
              child: FadeTransition(
                opacity: _sheet,
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s24, AppSpace.s24, AppSpace.s24),
                      child: _buildForm(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _ModeSwitch(mode: _mode, onChanged: _switch),
          const SizedBox(height: AppSpace.s24),
          AnimatedSwitcher(
            duration: AppMotion.menu,
            transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
            layoutBuilder: (current, previous) =>
                Stack(alignment: Alignment.topLeft, children: [...previous, ?current]),
            child: Column(
              key: ValueKey(_mode),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_isLogin ? 'Вход в аккаунт' : 'Новый аккаунт', style: AppText.title),
                const SizedBox(height: AppSpace.s4),
                Text(
                  _isLogin ? 'Тот же логин, что и в веб-версии' : 'Для методиста или наставника практики',
                  style: AppText.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          InlineBanner(message: _error),
          // Registration-only fields unfold above the shared ones.
          AnimatedSize(
            duration: AppMotion.enter,
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: _isLogin
                ? const SizedBox(width: double.infinity)
                : Column(children: [
                    AppTextField(
                      label: 'Полное имя',
                      optional: true,
                      controller: _fullName,
                      hint: 'Айгерим Сапарова',
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                    ),
                    const SizedBox(height: AppSpace.s16),
                    AppTextField(
                      label: 'Email',
                      controller: _email,
                      hint: 'name@college.kz',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      validator: (v) {
                        if (_isLogin) return null;
                        final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '');
                        return ok ? null : 'Введите корректный email';
                      },
                    ),
                    const SizedBox(height: AppSpace.s16),
                  ]),
          ),
          AppTextField(
            label: 'Имя пользователя',
            controller: _username,
            hint: 'Введите имя пользователя',
            textInputAction: TextInputAction.next,
            autofillHints: [_isLogin ? AutofillHints.username : AutofillHints.newUsername],
            validator: (v) => (v?.trim().isEmpty ?? true) ? 'Введите имя пользователя' : null,
          ),
          const SizedBox(height: AppSpace.s16),
          AppTextField(
            label: 'Пароль',
            controller: _password,
            hint: _isLogin ? 'Введите пароль' : 'Не менее 4 символов',
            obscure: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            autofillHints: [_isLogin ? AutofillHints.password : AutofillHints.newPassword],
            validator: (v) {
              if (v == null || v.isEmpty) return 'Введите пароль';
              if (!_isLogin && v.length < 4) return 'Пароль должен содержать не менее 4 символов';
              return null;
            },
          ),
          const SizedBox(height: AppSpace.s32),
          PrimaryButton(
            label: _isLogin ? 'Войти' : 'Создать аккаунт',
            icon: Icons.arrow_forward_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
        ]),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    final onAccent = Colors.white.withValues(alpha: 0.78);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s40),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Reveal(
          index: 1,
          child: Text(
            'Что ждут работодатели — и какой модуль обновить',
            style: AppText.display.copyWith(color: Colors.white),
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        Reveal(
          index: 2,
          child: Text(
            'Вакансии и отзывы наставников, сведённые к навыкам специальности',
            style: AppText.secondary.copyWith(color: onAccent, fontSize: 15),
          ),
        ),
        const SizedBox(height: AppSpace.s16),
        Reveal(
          index: 3,
          child: Text('07140100 · Павлодарская область', style: AppText.mono.copyWith(color: onAccent)),
        ),
      ]),
    );
  }
}

/// Two-option segmented control with a sliding thumb.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final AuthMode mode;
  final ValueChanged<AuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(AppRadius.control + 2)),
      child: Stack(children: [
        AnimatedAlign(
          duration: AppMotion.menu,
          curve: AppMotion.curve,
          alignment: mode == AuthMode.login ? Alignment.centerLeft : Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            heightFactor: 1,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.control - 2),
                boxShadow: AppShadow.card,
              ),
            ),
          ),
        ),
        Row(children: [
          for (final (m, label) in [(AuthMode.login, 'Вход'), (AuthMode.register, 'Регистрация')])
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(m),
                child: Center(
                  child: AnimatedDefaultTextStyle(
                    duration: AppMotion.fast,
                    style: AppText.label.copyWith(
                      fontSize: 14,
                      color: m == mode ? AppColors.textPrimary : AppColors.textMuted,
                    ),
                    child: Text(label),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
