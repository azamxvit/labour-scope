import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/app_scope.dart';
import '../../core/config.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final user = services.auth.user;
    if (user == null) return const SizedBox.shrink();

    return AppPage(
      title: 'Профиль',
      onRefresh: () async {
        try {
          await services.auth.refreshProfile();
        } on ApiException {
          // 401 is handled globally; other errors keep the cached profile.
        }
      },
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          sliver: SliverList.list(children: [
            Reveal(
              index: 0,
              child: SurfaceCard(
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.accentSoft, shape: BoxShape.circle),
                    child: Text(
                      user.initials,
                      style: AppText.section.copyWith(color: AppColors.accentInk),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(user.displayName, style: AppText.section),
                      const SizedBox(height: 2),
                      Text('@${user.username}', style: AppText.mono.copyWith(fontSize: 13)),
                    ]),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            Reveal(
              index: 1,
              child: SurfaceCard(
                padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s8),
                child: Column(children: [
                  const CardHeader(
                    title: 'Данные аккаунта',
                    trailing: Icon(Icons.shield_outlined, size: 18, color: AppColors.textMuted),
                  ),
                  _InfoRow(icon: Icons.alternate_email_rounded, label: 'Email', value: user.email),
                  const Divider(height: 1, color: AppColors.border),
                  _InfoRow(icon: Icons.badge_outlined, label: 'Полное имя', value: user.fullName ?? '—'),
                  const Divider(height: 1, color: AppColors.border),
                  _InfoRow(icon: Icons.event_outlined, label: 'Дата регистрации', value: formatRuDate(user.createdAt)),
                ]),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            const Reveal(index: 2, child: _ChangePasswordCard()),
            const SizedBox(height: AppSpace.s24),
            Reveal(
              index: 3,
              child: QuietButton(
                label: 'Выйти',
                icon: Icons.logout_rounded,
                danger: true,
                onPressed: () => _confirmLogout(context),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            Center(child: Text(AppConfig.apiBase, style: AppText.mono)),
          ]),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.panel)),
        title: Text('Выйти из аккаунта?', style: AppText.section),
        content: Text('Для входа понадобятся имя пользователя и пароль', style: AppText.secondary),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена', style: AppText.bodyStrong.copyWith(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Выйти', style: AppText.bodyStrong.copyWith(color: AppColors.dangerInk)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) AppScope.read(context).auth.logout();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: AppColors.subtle, borderRadius: BorderRadius.circular(AppRadius.control)),
          child: Icon(icon, size: 18, color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: AppText.caption),
            const SizedBox(height: 2),
            Text(value, style: AppText.bodyStrong.copyWith(fontSize: 14), overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }
}

/// Collapsed by default; the form unfolds in place.
class _ChangePasswordCard extends StatefulWidget {
  const _ChangePasswordCard();

  @override
  State<_ChangePasswordCard> createState() => _ChangePasswordCardState();
}

class _ChangePasswordCardState extends State<_ChangePasswordCard> {
  final _form = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _open = false;
  bool _loading = false;
  String? _message;
  BannerTone _tone = BannerTone.error;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await AppScope.read(context).auth.changePassword(_old.text, _new.text);
      HapticFeedback.mediumImpact();
      _old.clear();
      _new.clear();
      _confirm.clear();
      setState(() {
        _tone = BannerTone.success;
        _message = 'Пароль обновлён';
      });
    } on ApiException catch (e) {
      setState(() {
        _tone = BannerTone.error;
        _message = e.message;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() {
            _open = !_open;
            _message = null;
          }),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Row(children: [
              Expanded(child: Text('Смена пароля', style: AppText.section)),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: AppMotion.menu,
                curve: AppMotion.curve,
                child: const Icon(Icons.expand_more_rounded, size: 20, color: AppColors.textMuted),
              ),
            ]),
          ),
        ),
        AnimatedSize(
          duration: AppMotion.enter,
          curve: AppMotion.curve,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
                  child: Form(
                    key: _form,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      AppTextField(
                        label: 'Текущий пароль',
                        controller: _old,
                        obscure: true,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v?.isEmpty ?? true) ? 'Введите текущий пароль' : null,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      AppTextField(
                        label: 'Новый пароль',
                        controller: _new,
                        obscure: true,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            (v?.length ?? 0) < 4 ? 'Пароль должен содержать не менее 4 символов' : null,
                      ),
                      const SizedBox(height: AppSpace.s16),
                      AppTextField(
                        label: 'Повторите новый пароль',
                        controller: _confirm,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        validator: (v) => v != _new.text ? 'Пароли не совпадают' : null,
                      ),
                      const SizedBox(height: AppSpace.s20),
                      InlineBanner(message: _message, tone: _tone),
                      PrimaryButton(label: 'Обновить пароль', loading: _loading, onPressed: _submit),
                    ]),
                  ),
                ),
        ),
      ]),
    );
  }
}
