import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import 'motion.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, this.onPressed, this.loading = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Pressable(
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              onPressed!();
            }
          : null,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.curve,
        height: 52,
        decoration: BoxDecoration(
          color: enabled || loading ? AppColors.accent : AppColors.accent.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(AppRadius.control + 2),
        ),
        alignment: Alignment.center,
        child: AnimatedSwitcher(
          duration: AppMotion.menu,
          switchInCurve: AppMotion.curve,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(a), child: child),
          ),
          child: loading
              ? const SizedBox(
                  key: ValueKey('spin'),
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: AppText.bodyStrong.copyWith(color: Colors.white)),
                    if (icon != null) ...[
                      const SizedBox(width: AppSpace.s8),
                      Icon(icon, size: 18, color: Colors.white),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class QuietButton extends StatelessWidget {
  const QuietButton({super.key, required this.label, this.onPressed, this.icon, this.danger = false});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final fg = danger ? AppColors.dangerInk : AppColors.textPrimary;
    return Pressable(
      onTap: onPressed,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.control + 2),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: AppSpace.s8)],
          Text(label, style: AppText.bodyStrong.copyWith(color: fg)),
        ]),
      ),
    );
  }
}

/// Labelled text field with the web app's focus ring.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.validator,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.autofillHints,
    this.optional = false,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final Iterable<String>? autofillHints;
  final bool optional;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  final _focus = FocusNode();
  late bool _hidden = widget.obscure;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return FormField<String>(
      validator: widget.validator == null ? null : (_) => widget.validator!(widget.controller.text),
      builder: (field) {
        final error = field.errorText;
        final borderColor = error != null
            ? AppColors.danger
            : focused
                ? AppColors.accent
                : AppColors.border;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(widget.label, style: AppText.label),
            if (widget.optional) ...[
              const SizedBox(width: AppSpace.s8),
              Text('необязательно', style: AppText.caption),
            ],
          ]),
          const SizedBox(height: AppSpace.s8),
          AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.curve,
            decoration: BoxDecoration(
              color: focused ? AppColors.card : AppColors.subtle,
              borderRadius: BorderRadius.circular(AppRadius.control + 2),
              border: Border.all(color: borderColor, width: focused ? 1.5 : 1),
              boxShadow: focused
                  ? [BoxShadow(color: (error != null ? AppColors.danger : AppColors.accent).withValues(alpha: 0.14), spreadRadius: 3)]
                  : const [],
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: _hidden,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  onSubmitted: widget.onSubmitted,
                  onChanged: (v) {
                    if (error != null) field.validate();
                    field.didChange(v);
                  },
                  maxLines: widget.obscure ? 1 : widget.maxLines,
                  minLines: widget.minLines,
                  maxLength: widget.maxLength,
                  autofillHints: widget.autofillHints,
                  style: AppText.body,
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: AppText.body.copyWith(color: AppColors.textMuted),
                    border: InputBorder.none,
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: 15),
                  ),
                ),
              ),
              if (widget.obscure)
                IconButton(
                  onPressed: () => setState(() => _hidden = !_hidden),
                  icon: AnimatedSwitcher(
                    duration: AppMotion.fast,
                    transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: a, child: c)),
                    child: Icon(
                      _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      key: ValueKey(_hidden),
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                  ),
                  tooltip: _hidden ? 'Показать пароль' : 'Скрыть пароль',
                ),
            ]),
          ),
          AnimatedSize(
            duration: AppMotion.menu,
            curve: AppMotion.curve,
            alignment: Alignment.topLeft,
            child: error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s8),
                    child: Text(error, style: AppText.caption.copyWith(color: AppColors.dangerInk)),
                  ),
          ),
        ]);
      },
    );
  }
}

enum BannerTone { error, success, info }

/// Inline message that unfolds in place instead of a dialog.
class InlineBanner extends StatelessWidget {
  const InlineBanner({super.key, required this.message, this.tone = BannerTone.error});

  final String? message;
  final BannerTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (tone) {
      BannerTone.error => (AppColors.dangerSoft, AppColors.dangerInk, Icons.error_outline_rounded),
      BannerTone.success => (AppColors.successSoft, AppColors.successInk, Icons.check_circle_outline_rounded),
      BannerTone.info => (AppColors.accentSoft, AppColors.accentInk, Icons.info_outline_rounded),
    };
    return AnimatedSize(
      duration: AppMotion.menu,
      curve: AppMotion.curve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.menu,
        child: message == null
            ? const SizedBox(width: double.infinity, key: ValueKey('none'))
            : Container(
                key: ValueKey(message),
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: AppSpace.s16),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s12),
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.control)),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(child: Text(message!, style: AppText.secondary.copyWith(color: fg))),
                ]),
              ),
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(AppSpace.s20)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.panel),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.card,
      ),
      child: child,
    );
  }
}

class CardHeader extends StatelessWidget {
  const CardHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s16),
      child: Row(children: [
        Expanded(child: Text(title, style: AppText.section)),
        ?trailing,
      ]),
    );
  }
}

enum BadgeTone { neutral, info, success, warning }

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, this.tone = BadgeTone.neutral});

  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, dot) = switch (tone) {
      BadgeTone.neutral => (AppColors.subtle, AppColors.textSecondary, AppColors.textMuted),
      BadgeTone.info => (AppColors.accentSoft, AppColors.accentInk, AppColors.accent),
      BadgeTone.success => (AppColors.successSoft, AppColors.successInk, AppColors.success),
      BadgeTone.warning => (AppColors.warningSoft, AppColors.warningInk, AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: AppSpace.s4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.xs + 6)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: AppText.caption.copyWith(color: fg, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}

/// Signature detail: a mono footnote marker tying a claim to its source.
class SourceMark extends StatelessWidget {
  const SourceMark(this.n, {super.key, this.active = false});

  final int n;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: active ? AppColors.accent : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppRadius.xs - 2),
      ),
      child: Text(
        '$n',
        style: AppText.mono.copyWith(
          color: active ? Colors.white : AppColors.accentInk,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 36, this.inverted = false});

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: inverted ? Colors.white : AppColors.accent, shape: BoxShape.circle),
        child: Text(
          'SS',
          style: AppText.caption.copyWith(
            color: inverted ? AppColors.accent : Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.36,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Text(
        'SkillScope',
        style: AppText.bodyStrong.copyWith(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: inverted ? Colors.white : AppColors.textPrimary,
        ),
      ),
    ]);
  }
}
