import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_client.dart';
import '../../core/app_scope.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page.dart';

class MentorReviewScreen extends StatefulWidget {
  const MentorReviewScreen({super.key});

  @override
  State<MentorReviewScreen> createState() => _MentorReviewScreenState();
}

class _MentorReviewScreenState extends State<MentorReviewScreen> {
  final _form = GlobalKey<FormState>();
  final _organization = TextEditingController();
  final _skill = TextEditingController();
  final _comment = TextEditingController();
  final _picker = ImagePicker();

  List<Specialty> _specialties = const [];
  List<String> _suggestions = const [];
  Specialty? _specialty;
  String? _photoPath;
  bool _sending = false;
  String? _error;
  MentorReview? _sent;

  static const _commentMax = 1000;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_specialties.isEmpty) _loadOptions();
  }

  @override
  void dispose() {
    _organization.dispose();
    _skill.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final repo = AppScope.read(context).reviews;
    try {
      final list = await repo.specialties();
      if (!mounted || list.isEmpty) return;
      final first = list.first;
      final sugg = await repo.skillSuggestions(first.code);
      if (!mounted) return;
      setState(() {
        _specialties = list;
        _specialty = first;
        _suggestions = sugg;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pickSpecialty() async {
    final picked = await showModalBottomSheet<Specialty>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.panel))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
            child: Text('Специальность', style: AppText.section),
          ),
          for (final s in _specialties)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              title: Text(s.title, style: AppText.body),
              subtitle: Text(s.code, style: AppText.mono),
              trailing: s.code == _specialty?.code ? const Icon(Icons.check_rounded, color: AppColors.accent) : null,
              onTap: () => Navigator.pop(context, s),
            ),
          const SizedBox(height: AppSpace.s12),
        ]),
      ),
    );
    if (picked != null) setState(() => _specialty = picked);
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.panel))),
      builder: (_) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _SheetAction(icon: Icons.photo_camera_outlined, label: 'Сфотографировать', onTap: () => Navigator.pop(context, ImageSource.camera)),
          _SheetAction(icon: Icons.photo_library_outlined, label: 'Выбрать из галереи', onTap: () => Navigator.pop(context, ImageSource.gallery)),
          const SizedBox(height: AppSpace.s12),
        ]),
      ),
    );
    if (source == null) return;
    try {
      final file = await _picker.pickImage(source: source, maxWidth: 2000, imageQuality: 85);
      if (file != null && mounted) setState(() => _photoPath = file.path);
    } on PlatformException {
      if (mounted) setState(() => _error = 'Нет доступа к камере или галерее');
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate() || _specialty == null) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final review = await AppScope.read(context).reviews.submit(MentorReviewDraft(
            specialtyCode: _specialty!.code,
            organization: _organization.text.trim(),
            skillText: _skill.text.trim(),
            comment: _comment.text.trim(),
            photoPath: _photoPath,
          ));
      HapticFeedback.mediumImpact();
      if (mounted) setState(() => _sent = review);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _reset() {
    // Organization is kept: the same mentor writes from the same workplace.
    _skill.clear();
    _comment.clear();
    setState(() {
      _photoPath = null;
      _sent = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: AnimatedSwitcher(
        duration: AppMotion.enter,
        switchInCurve: AppMotion.curve,
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(a), child: c),
        ),
        child: _sent == null
            ? KeyedSubtree(key: const ValueKey('form'), child: _buildForm())
            : _SentView(key: const ValueKey('sent'), review: _sent!, specialty: _specialty!, onAnother: _reset),
      ),
    );
  }

  Widget _buildForm() {
    return AppPage(
      title: 'Отзыв наставника',
      subtitle: 'Какого навыка не хватило практиканту. Отзыв попадёт в подсчёт навыков специальности',
      showDemoBadge: true,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          sliver: SliverToBoxAdapter(
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Reveal(
                  index: 0,
                  child: SurfaceCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Специальность', style: AppText.label),
                      const SizedBox(height: AppSpace.s8),
                      _SpecialtyTile(specialty: _specialty, onTap: _specialties.length > 1 ? _pickSpecialty : null),
                      const SizedBox(height: AppSpace.s20),
                      AppTextField(
                        label: 'Где вы работаете',
                        controller: _organization,
                        hint: 'Предприятие, где практикант проходил практику',
                        textInputAction: TextInputAction.next,
                        maxLength: 120,
                        validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Укажите предприятие' : null,
                      ),
                      const SizedBox(height: AppSpace.s20),
                      AppTextField(
                        label: 'Навык или формулировка',
                        controller: _skill,
                        hint: 'Как это сказали на производстве',
                        textInputAction: TextInputAction.next,
                        maxLength: 200,
                        validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Опишите навык хотя бы парой слов' : null,
                      ),
                      if (_suggestions.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s12),
                        _Suggestions(
                          items: _suggestions,
                          controller: _skill,
                        ),
                      ],
                    ]),
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Reveal(
                  index: 1,
                  child: SurfaceCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      AppTextField(
                        label: 'Комментарий',
                        controller: _comment,
                        hint: 'Что практикант не смог сделать и как это проявилось',
                        maxLines: 6,
                        minLines: 4,
                        maxLength: _commentMax,
                        keyboardType: TextInputType.multiline,
                        validator: (v) => (v?.trim().length ?? 0) < 10 ? 'Добавьте пару предложений' : null,
                      ),
                      const SizedBox(height: AppSpace.s8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ValueListenableBuilder(
                          valueListenable: _comment,
                          builder: (_, v, _) => Text(
                            '${v.text.length} / $_commentMax',
                            style: AppText.mono.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Reveal(
                  index: 2,
                  child: SurfaceCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('Фото вакансии или документа', style: AppText.label),
                        const SizedBox(width: AppSpace.s8),
                        Text('необязательно', style: AppText.caption),
                      ]),
                      const SizedBox(height: AppSpace.s12),
                      _PhotoSlot(
                        path: _photoPath,
                        onPick: _pickPhoto,
                        onRemove: () => setState(() => _photoPath = null),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
                InlineBanner(message: _error),
                Reveal(
                  index: 3,
                  child: PrimaryButton(
                    label: 'Отправить отзыв',
                    icon: Icons.send_rounded,
                    loading: _sending,
                    onPressed: _specialty == null ? null : _submit,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _SpecialtyTile extends StatelessWidget {
  const _SpecialtyTile({required this.specialty, this.onTap});

  final Specialty? specialty;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(AppSpace.s12),
        decoration: BoxDecoration(
          color: AppColors.subtle,
          borderRadius: BorderRadius.circular(AppRadius.control + 2),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(AppRadius.control - 2)),
            child: const Icon(Icons.school_outlined, size: 20, color: AppColors.textSecondary),
          ),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: specialty == null
                ? Text('Загрузка…', style: AppText.secondary)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(specialty!.title, style: AppText.bodyStrong.copyWith(fontSize: 14), maxLines: 2),
                    const SizedBox(height: 2),
                    Text(specialty!.code, style: AppText.mono),
                  ]),
          ),
          if (onTap != null) const Icon(Icons.unfold_more_rounded, size: 18, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

/// Known skill names: tapping one fills the field, so wording stays consistent.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.items, required this.controller});

  final List<String> items;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (_, value, _) => Wrap(spacing: AppSpace.s8, runSpacing: AppSpace.s8, children: [
        for (final s in items)
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              controller.text = value.text == s ? '' : s;
              controller.selection = TextSelection.collapsed(offset: controller.text.length);
            },
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.curve,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: value.text == s ? AppColors.accentSoft : AppColors.card,
                borderRadius: BorderRadius.circular(AppRadius.control - 2),
                border: Border.all(color: value.text == s ? AppColors.accent : AppColors.border),
              ),
              child: Text(
                s,
                style: AppText.caption.copyWith(
                  fontSize: 13,
                  color: value.text == s ? AppColors.accentInk : AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.path, required this.onPick, required this.onRemove});

  final String? path;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.enter,
      switchInCurve: AppMotion.curve,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: c),
      ),
      child: path == null
          ? Pressable(
              key: const ValueKey('empty'),
              onTap: onPick,
              scale: 0.98,
              child: CustomPaint(
                painter: _DashedBorder(),
                child: SizedBox(
                  height: 112,
                  width: double.infinity,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.add_a_photo_outlined, size: 22, color: AppColors.textSecondary),
                    const SizedBox(height: AppSpace.s8),
                    Text('Добавить фото', style: AppText.bodyStrong.copyWith(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text('Камера или галерея', style: AppText.caption),
                  ]),
                ),
              ),
            )
          : ClipRRect(
              key: ValueKey(path),
              borderRadius: BorderRadius.circular(AppRadius.card - 4),
              child: Stack(children: [
                Image.file(File(path!), height: 180, width: double.infinity, fit: BoxFit.cover),
                Positioned(
                  top: AppSpace.s8,
                  right: AppSpace.s8,
                  child: Row(children: [
                    _ImageAction(icon: Icons.refresh_rounded, label: 'Заменить фото', onTap: onPick),
                    const SizedBox(width: AppSpace.s8),
                    _ImageAction(icon: Icons.close_rounded, label: 'Убрать фото', onTap: onRemove),
                  ]),
                ),
              ]),
            ),
    );
  }
}

class _ImageAction extends StatelessWidget {
  const _ImageAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(AppRadius.card - 4));
    canvas.drawRRect(rrect, Paint()..color = AppColors.subtle);
    final paint = Paint()
      ..color = AppColors.borderStrong
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      for (double d = 0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      leading: Icon(icon, size: 22, color: AppColors.textSecondary),
      title: Text(label, style: AppText.body),
      onTap: onTap,
    );
  }
}

/// Confirmation after sending: a check that draws itself, then the summary.
class _SentView extends StatelessWidget {
  const _SentView({super.key, required this.review, required this.specialty, required this.onAnother});

  final MentorReview review;
  final Specialty specialty;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Spacer(),
          const Center(child: _DrawnCheck()),
          const SizedBox(height: AppSpace.s24),
          Reveal(index: 2, child: Text('Отзыв отправлен', style: AppText.title, textAlign: TextAlign.center)),
          const SizedBox(height: AppSpace.s8),
          Reveal(
            index: 3,
            child: Text(
              'Навык учтётся в карточке специальности после сопоставления формулировок',
              style: AppText.secondary,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          Reveal(
            index: 4,
            child: SurfaceCard(
              padding: const EdgeInsets.all(AppSpace.s16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(review.skillText, style: AppText.bodyStrong),
                const SizedBox(height: AppSpace.s4),
                Text(review.organization, style: AppText.secondary),
                const SizedBox(height: AppSpace.s4),
                Text('${specialty.code} · ${formatRuDate(review.createdAt)}', style: AppText.mono),
                if (review.photoUrl != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  Row(children: [
                    const Icon(Icons.image_outlined, size: 16, color: AppColors.textMuted),
                    const SizedBox(width: AppSpace.s4),
                    Text('Фото приложено', style: AppText.caption),
                  ]),
                ],
              ]),
            ),
          ),
          const Spacer(),
          Reveal(index: 5, child: QuietButton(label: 'Написать ещё отзыв', icon: Icons.add_rounded, onPressed: onAnother)),
        ]),
      ),
    );
  }
}

class _DrawnCheck extends StatefulWidget {
  const _DrawnCheck();

  @override
  State<_DrawnCheck> createState() => _DrawnCheckState();
}

class _DrawnCheckState extends State<_DrawnCheck> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final circle = AppMotion.curve.transform((_c.value / 0.5).clamp(0, 1));
        final tick = AppMotion.curve.transform(((_c.value - 0.35) / 0.65).clamp(0, 1));
        return Transform.scale(
          scale: 0.85 + 0.15 * circle,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Color.lerp(AppColors.card, AppColors.successSoft, circle),
              shape: BoxShape.circle,
            ),
            child: CustomPaint(painter: _TickPainter(tick)),
          ),
        );
      },
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.65)
      ..lineTo(size.width * 0.7, size.height * 0.38);
    final paint = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), paint);
    }
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.t != t;
}
