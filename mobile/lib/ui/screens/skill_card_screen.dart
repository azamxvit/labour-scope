import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_scope.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import '../widgets/controls.dart';
import '../widgets/motion.dart';
import '../widgets/page.dart';

/// Read-only card of the priority skill: evidence, module change, check task.
class SkillCardScreen extends StatefulWidget {
  const SkillCardScreen({super.key});

  @override
  State<SkillCardScreen> createState() => _SkillCardScreenState();
}

class _SkillCardScreenState extends State<SkillCardScreen> {
  SkillCard? _card;
  String? _error;
  int _load = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_card == null && _error == null) _fetch();
  }

  Future<void> _fetch() async {
    try {
      final card = await AppScope.read(context).skills.priority();
      if (!mounted) return;
      setState(() {
        _card = card;
        _error = null;
        _load++;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    return AppPage(
      title: 'Приоритетный навык',
      subtitle: card == null ? null : '${card.specialty.code} · ${card.region}',
      showDemoBadge: true,
      onRefresh: _fetch,
      slivers: [
        if (card == null && _error == null)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
          )
        else if (card == null)
          SliverFillRemaining(hasScrollBody: false, child: _ErrorState(message: _error!, onRetry: _fetch))
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            sliver: SliverList.list(
              key: ValueKey(_load),
              children: [
                Reveal(index: 0, child: _EvidenceHero(card: card)),
                const SizedBox(height: AppSpace.s16),
                Reveal(index: 1, child: _Sources(sources: card.sources)),
                const SizedBox(height: AppSpace.s16),
                Reveal(index: 2, child: _ModuleChangeCard(change: card.moduleChange)),
                const SizedBox(height: AppSpace.s16),
                Reveal(index: 3, child: _CheckTaskCard(task: card.checkTask)),
              ],
            ),
          ),
      ],
    );
  }
}

/// The moment of the screen: the number of distinct employers, set large.
class _EvidenceHero extends StatelessWidget {
  const _EvidenceHero({required this.card});

  final SkillCard card;

  @override
  Widget build(BuildContext context) {
    // Guarded: the backend can report zero vacancies before counts are populated,
    // and a dedup slip can put vacancyCount above totalVacancies.
    final share = card.totalVacancies > 0
        ? (card.vacancyCount / card.totalVacancies).clamp(0.0, 1.0)
        : 0.0;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpace.s24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(card.name, style: AppText.title),
        const SizedBox(height: AppSpace.s24),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          CountUp(value: card.employerCount, style: AppText.figure.copyWith(color: AppColors.accent)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${_plural(card.employerCount, 'разный работодатель', 'разных работодателя', 'разных работодателей')} называют этот навык',
                style: AppText.secondary,
              ),
            ),
          ),
        ]),
        const SizedBox(height: AppSpace.s24),
        Row(children: [
          Text('Доля вакансий', style: AppText.label),
          const Spacer(),
          Text(
            '${card.vacancyCount} из ${card.totalVacancies}',
            style: AppText.label.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ]),
        const SizedBox(height: AppSpace.s8),
        _AnimatedBar(value: share),
        const SizedBox(height: AppSpace.s8),
        Text('Дубли вакансий исключены из подсчёта', style: AppText.caption),
        if (card.aliases.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s20),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpace.s16),
          Text('Объединённые формулировки', style: AppText.label),
          const SizedBox(height: AppSpace.s8),
          Wrap(spacing: AppSpace.s8, runSpacing: AppSpace.s8, children: [
            for (final a in card.aliases)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.subtle,
                  borderRadius: BorderRadius.circular(AppRadius.xs + 2),
                ),
                child: Text(a, style: AppText.caption.copyWith(color: AppColors.textSecondary, fontSize: 13)),
              ),
          ]),
        ],
      ]),
    );
  }
}

class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 8,
        color: AppColors.subtle,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration: const Duration(milliseconds: 1100),
          curve: AppMotion.curve,
          builder: (_, v, _) => FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: v,
            child: Container(color: AppColors.accent),
          ),
        ),
      ),
    );
  }
}

class _Sources extends StatefulWidget {
  const _Sources({required this.sources});

  final List<SkillSource> sources;

  @override
  State<_Sources> createState() => _SourcesState();
}

class _SourcesState extends State<_Sources> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeader(
          title: 'Фрагменты источников',
          trailing: Text('${widget.sources.length}', style: AppText.mono.copyWith(fontSize: 13)),
        ),
        for (var i = 0; i < widget.sources.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          _SourceRow(
            n: i + 1,
            source: widget.sources[i],
            open: _open == i,
            onTap: () => setState(() => _open = _open == i ? null : i),
          ),
        ],
      ]),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.n, required this.source, required this.open, required this.onTap});

  final int n;
  final SkillSource source;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: SourceMark(n, active: open)),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(source.employer, style: AppText.bodyStrong.copyWith(fontSize: 14))),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: AppMotion.menu,
                  curve: AppMotion.curve,
                  child: const Icon(Icons.expand_more_rounded, size: 18, color: AppColors.textMuted),
                ),
              ]),
              const SizedBox(height: AppSpace.s4),
              Text(
                '${source.kind.label} · ${formatRuDate(source.date, year: false)}',
                style: AppText.caption,
              ),
              const SizedBox(height: AppSpace.s8),
              // The quote is clipped to two lines and unfolds on tap.
              AnimatedSize(
                duration: AppMotion.enter,
                curve: AppMotion.curve,
                alignment: Alignment.topLeft,
                child: Container(
                  padding: const EdgeInsets.only(left: AppSpace.s12),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(color: open ? AppColors.accent : AppColors.borderStrong, width: 2),
                    ),
                  ),
                  child: Text(
                    '«${source.quote}»',
                    maxLines: open ? null : 2,
                    overflow: open ? TextOverflow.visible : TextOverflow.ellipsis,
                    style: AppText.secondary.copyWith(color: AppColors.textPrimary.withValues(alpha: 0.82)),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ModuleChangeCard extends StatelessWidget {
  const _ModuleChangeCard({required this.change});

  final ModuleChange change;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHeader(
          title: 'Правка модуля',
          trailing: change.hours > 0 ? StatusBadge(label: '+${change.hours} ч', tone: BadgeTone.info) : null,
        ),
        Text('${change.moduleCode} · ${change.moduleTitle}', style: AppText.bodyStrong.copyWith(fontSize: 14)),
        const SizedBox(height: AppSpace.s16),
        _OutcomeBlock(label: 'Сейчас', text: change.currentOutcome, proposed: false),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Row(children: [
            const SizedBox(width: AppSpace.s16),
            Icon(Icons.arrow_downward_rounded, size: 16, color: AppColors.textMuted),
          ]),
        ),
        _OutcomeBlock(label: 'Предлагаем', text: change.proposedOutcome, proposed: true),
      ]),
    );
  }
}

class _OutcomeBlock extends StatelessWidget {
  const _OutcomeBlock({required this.label, required this.text, required this.proposed});

  final String label;
  final String text;
  final bool proposed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: proposed ? AppColors.accentSoft : AppColors.subtle,
        borderRadius: BorderRadius.circular(AppRadius.card - 4),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          label,
          style: AppText.caption.copyWith(
            color: proposed ? AppColors.accentInk : AppColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          text,
          style: AppText.secondary.copyWith(color: proposed ? AppColors.textPrimary : AppColors.textSecondary),
        ),
      ]),
    );
  }
}

class _CheckTaskCard extends StatelessWidget {
  const _CheckTaskCard({required this.task});

  final CheckTask task;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CardHeader(title: 'Проверочное задание', trailing: Icon(Icons.memory_rounded, size: 18, color: AppColors.textMuted)),
        Text(task.title, style: AppText.bodyStrong),
        const SizedBox(height: AppSpace.s8),
        Text(task.description, style: AppText.secondary),
        const SizedBox(height: AppSpace.s16),
        Text('Критерии', style: AppText.label),
        const SizedBox(height: AppSpace.s8),
        for (var i = 0; i < task.criteria.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 24,
                child: Text('${i + 1}.', style: AppText.mono.copyWith(fontSize: 13, height: 1.6)),
              ),
              Expanded(child: Text(task.criteria[i], style: AppText.secondary.copyWith(color: AppColors.textPrimary))),
            ]),
          ),
      ]),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.cloud_off_rounded, size: 28, color: AppColors.textMuted),
        const SizedBox(height: AppSpace.s12),
        Text('Не удалось загрузить карточку', style: AppText.section),
        const SizedBox(height: AppSpace.s4),
        Text(message, style: AppText.secondary, textAlign: TextAlign.center),
        const SizedBox(height: AppSpace.s20),
        SizedBox(width: 200, child: QuietButton(label: 'Повторить', icon: Icons.refresh_rounded, onPressed: onRetry)),
      ]),
    );
  }
}

String _plural(int n, String one, String few, String many) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
  return many;
}
