import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'screens/mentor_review_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/skill_card_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _tabs = [
    (Icons.insights_outlined, Icons.insights_rounded, 'Навык'),
    (Icons.rate_review_outlined, Icons.rate_review_rounded, 'Отзыв'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Профиль'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Stack(children: [
          for (var i = 0; i < 3; i++)
            _TabLayer(
              active: i == _index,
              child: switch (i) {
                0 => const SkillCardScreen(),
                1 => const MentorReviewScreen(),
                _ => const ProfileScreen(),
              },
            ),
        ]),
        bottomNavigationBar: _BottomBar(
          index: _index,
          tabs: _tabs,
          onTap: (i) {
            if (i == _index) return;
            HapticFeedback.selectionClick();
            setState(() => _index = i);
          },
        ),
      ),
    );
  }
}

/// Keeps each tab alive and crossfades between them with a short rise.
class _TabLayer extends StatelessWidget {
  const _TabLayer({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // The fade runs outside TickerMode, so a hidden tab still finishes fading out;
    // only the tab's own animations pause while it is hidden.
    return IgnorePointer(
      ignoring: !active,
      child: AnimatedOpacity(
        opacity: active ? 1 : 0,
        duration: AppMotion.menu,
        curve: AppMotion.curve,
        child: AnimatedSlide(
          offset: active ? Offset.zero : const Offset(0, 0.015),
          duration: AppMotion.enter,
          curve: AppMotion.curve,
          child: TickerMode(enabled: active, child: ExcludeSemantics(excluding: !active, child: child)),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.tabs, required this.onTap});

  final int index;
  final List<(IconData, IconData, String)> tabs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / tabs.length;
            return Stack(children: [
              // Sliding indicator under the active tab.
              AnimatedPositioned(
                duration: AppMotion.enter,
                curve: AppMotion.curve,
                left: w * index + (w - 56) / 2,
                top: 8,
                child: Container(
                  width: 56,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
              Row(children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: _BarItem(tab: tabs[i], active: i == index),
                    ),
                  ),
              ]),
            ]);
          }),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.tab, required this.active});

  final (IconData, IconData, String) tab;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.accentInk : AppColors.textMuted;
    return Semantics(
      selected: active,
      button: true,
      label: tab.$3,
      child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
        const SizedBox(height: 11),
        AnimatedSwitcher(
          duration: AppMotion.fast,
          transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: FadeTransition(opacity: a, child: c)),
          child: Icon(active ? tab.$2 : tab.$1, key: ValueKey(active), size: 22, color: color),
        ),
        const SizedBox(height: 8),
        AnimatedDefaultTextStyle(
          duration: AppMotion.fast,
          style: AppText.caption.copyWith(color: color, fontWeight: active ? FontWeight.w600 : FontWeight.w500, fontSize: 11),
          child: Text(tab.$3),
        ),
      ]),
    );
  }
}
