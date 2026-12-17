import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../theme/app_theme.dart';
import '../../theme/tokens.dart';
import 'controls.dart';

/// Large-title page: the title scrolls away, a compact one fades into the bar.
class AppPage extends StatefulWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.slivers,
    this.subtitle,
    this.onRefresh,
    this.showDemoBadge = false,
  });

  final String title;
  final String? subtitle;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;
  final bool showDemoBadge;

  @override
  State<AppPage> createState() => _AppPageState();
}

class _AppPageState extends State<AppPage> {
  final _scroll = ScrollController();
  bool _compact = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final c = _scroll.offset > 56;
      if (c != _compact) setState(() => _compact = c);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final demo = widget.showDemoBadge && AppConfig.useMocks;

    Widget scroll = CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(child: SizedBox(height: top + 56)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.title, style: AppText.display),
              if (widget.subtitle != null) ...[
                const SizedBox(height: AppSpace.s8),
                Text(widget.subtitle!, style: AppText.secondary),
              ],
            ]),
          ),
        ),
        ...widget.slivers,
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s32)),
      ],
    );

    if (widget.onRefresh != null) {
      scroll = RefreshIndicator(
        onRefresh: widget.onRefresh!,
        color: AppColors.accent,
        backgroundColor: AppColors.card,
        edgeOffset: top + 56,
        child: scroll,
      );
    }

    return Stack(children: [
      scroll,
      // Top bar: transparent at rest, gains a surface and hairline on scroll.
      AnimatedContainer(
        duration: AppMotion.menu,
        curve: AppMotion.curve,
        height: top + 56,
        padding: EdgeInsets.only(top: top, left: AppSpace.s20, right: AppSpace.s20),
        decoration: BoxDecoration(
          color: _compact ? AppColors.card : AppColors.page,
          border: Border(bottom: BorderSide(color: _compact ? AppColors.border : AppColors.page)),
        ),
        child: Row(children: [
          Expanded(
            child: AnimatedOpacity(
              opacity: _compact ? 1 : 0,
              duration: AppMotion.menu,
              child: AnimatedSlide(
                offset: _compact ? Offset.zero : const Offset(0, 0.3),
                duration: AppMotion.menu,
                curve: AppMotion.curve,
                child: Text(widget.title, style: AppText.section, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
          if (demo) const StatusBadge(label: 'Демоданные', tone: BadgeTone.warning),
        ]),
      ),
    ]);
  }
}

String formatRuDate(DateTime d, {bool year = true}) {
  const months = [
    'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
    'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
  ];
  final base = '${d.day} ${months[d.month - 1]}';
  return year ? '$base ${d.year}' : base;
}
