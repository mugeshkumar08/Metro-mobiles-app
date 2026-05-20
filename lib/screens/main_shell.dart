import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/luxe_background.dart';
import '../widgets/premium_surface.dart';
import 'exchange_screen.dart';
import 'expenses_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'sales_screen.dart';

/// Shared destinations for shell rail + mobile dock.
const List<_ShellNavItem> _kShellNavItems = [
  _ShellNavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
  _ShellNavItem(
    Icons.point_of_sale_outlined,
    Icons.point_of_sale_rounded,
    'Sales',
  ),
  _ShellNavItem(Icons.payments_outlined, Icons.payments_rounded, 'Expenses'),
  _ShellNavItem(
    Icons.swap_horiz_outlined,
    Icons.swap_horiz_rounded,
    'Exchange',
  ),
  _ShellNavItem(
    Icons.history_toggle_off_outlined,
    Icons.history_rounded,
    'History',
  ),
];

class _ShellNavItem {
  const _ShellNavItem(this.icon, this.selectedIcon, this.label);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

Future<void> _confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('Are you sure you want to sign out?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('No'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Yes'),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  if (ok == true) {
    await context.read<AuthService>().logout();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _titles = ['Home', 'Sales', 'Expenses', 'Exchange', 'History'];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 820;

    final body = IndexedStack(
      index: _index,
      children: const [
        HomeScreen(),
        SalesScreen(),
        ExpensesScreen(),
        ExchangeScreen(),
        HistoryScreen(),
      ],
    );

    return Scaffold(
      body: LuxeBackground(
        child: SafeArea(
          child: useRail
              ? Row(
                  children: [
                    _SideRail(
                      index: _index,
                      onChanged: (i) => setState(() => _index = i),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TopBar(title: _titles[_index], tabIndex: _index),
                          Expanded(child: body),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(title: _titles[_index], tabIndex: _index),
                    Expanded(child: body),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: _MobileFooterDock(
                        index: _index,
                        onChanged: (i) => setState(() => _index = i),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final extended = MediaQuery.sizeOf(context).width >= 1100;
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: _GradientChromeRing(
        radius: 23,
        child: GlassPanel(
          borderRadius: BorderRadius.circular(22),
          blurSigma: 22,
          padding: EdgeInsets.zero,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.55),
            width: 1,
          ),
          child: SizedBox(
            width: extended ? 232 : 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    extended ? 14 : 12,
                    16,
                    extended ? 14 : 12,
                    12,
                  ),
                  child: _RailBrandMark(extended: extended, textStyle: t),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: AppTheme.cardBorderLite.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
                    itemCount: _kShellNavItems.length,
                    itemBuilder: (context, i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: _RailNavTile(
                          item: _kShellNavItems[i],
                          selected: index == i,
                          extended: extended,
                          onTap: () {
                            if (index != i) HapticFeedback.selectionClick();
                            onChanged(i);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Visible chrome ring so the rail reads as “new” vs flat glass alone.
class _GradientChromeRing extends StatelessWidget {
  const _GradientChromeRing({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.accent.withValues(alpha: 0.55),
            AppTheme.accentDeep.withValues(alpha: 0.25),
            AppTheme.white.withValues(alpha: 0.85),
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RailBrandMark extends StatelessWidget {
  const _RailBrandMark({required this.extended, required this.textStyle});

  final bool extended;
  final TextTheme textStyle;

  @override
  Widget build(BuildContext context) {
    final iconBox = Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.accent, AppTheme.accentDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const Icon(
        Icons.storefront_rounded,
        color: Colors.white,
        size: 26,
      ),
    );

    if (!extended) {
      return Center(child: iconBox);
    }

    return Row(
      children: [
        iconBox,
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SRI METRO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle.labelSmall?.copyWith(
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'MOBILES',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RailNavTile extends StatelessWidget {
  const _RailNavTile({
    required this.item,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final _ShellNavItem item;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final icon = Icon(
      selected ? item.selectedIcon : item.icon,
      size: extended ? 24 : 22,
      color: selected ? AppTheme.accentDeep : AppTheme.navUnselected,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: AppTheme.accent.withValues(alpha: 0.12),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          padding: EdgeInsets.symmetric(
            horizontal: extended ? 12 : 8,
            vertical: extended ? 12 : 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      AppTheme.accent.withValues(alpha: 0.14),
                      AppTheme.accentSoft.withValues(alpha: 0.35),
                    ],
                  )
                : null,
            border: Border.all(
              color: selected
                  ? AppTheme.accent.withValues(alpha: 0.22)
                  : Colors.transparent,
              width: 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.accent.withValues(alpha: 0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: extended
              ? Row(
                  children: [
                    _RailSelectionAccent(visible: selected),
                    const SizedBox(width: 12),
                    icon,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w900
                              : FontWeight.w600,
                          letterSpacing: -0.2,
                          color: selected
                              ? AppTheme.accentDeep
                              : AppTheme.navUnselected,
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? AppTheme.accent.withValues(alpha: 0.12)
                          : Colors.transparent,
                      border: Border.all(
                        color: selected
                            ? AppTheme.accent.withValues(alpha: 0.2)
                            : Colors.transparent,
                      ),
                    ),
                    child: icon,
                  ),
                ),
        ),
      ),
    );
  }
}

class _RailSelectionAccent extends StatelessWidget {
  const _RailSelectionAccent({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: AppMotion.fast,
      child: Container(
        width: 4,
        height: 22,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.accent, AppTheme.accentDeep],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.tabIndex});

  final String title;
  final int tabIndex;

  static const List<String> _tabHints = [
    'Balances · today’s pulse',
    'Retail & service checkout',
    'Cash & online outflow',
    'Old device exchange & buyback',
    'Today’s sales & expenses',
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final icon = _kShellNavItems[tabIndex.clamp(0, _kShellNavItems.length - 1)]
        .selectedIcon;
    final hint = _tabHints[tabIndex.clamp(0, _tabHints.length - 1)];
    final light = Theme.of(context).brightness == Brightness.light;

    final bar = Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 28,
              offset: const Offset(0, 12),
              spreadRadius: -6,
            ),
            BoxShadow(
              color: AppTheme.accent.withValues(alpha: 0.09),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: light ? 22 : 0,
              sigmaY: light ? 22 : 0,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: light
                    ? AppTheme.glassFill
                    : AppTheme.surfaceInner.withValues(alpha: 0.94),
                border: Border.all(
                  color: light
                      ? Colors.white.withValues(alpha: 0.72)
                      : Colors.white.withValues(alpha: 0.12),
                  width: 1,
                ),
                gradient: light
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.55),
                          AppTheme.glassFill.withValues(alpha: 0.85),
                        ],
                      )
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _TopBarMark(icon: icon),
                        const SizedBox(width: 14),
                        Container(
                          width: 1,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppTheme.accent.withValues(alpha: 0),
                                AppTheme.accent.withValues(alpha: 0.35),
                                AppTheme.accentDeep.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SRI METRO MOBILES',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.labelSmall?.copyWith(
                                  letterSpacing: 1.25,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                  color: AppTheme.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                title,
                                style: t.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.85,
                                  height: 1.05,
                                  color: light
                                      ? AppTheme.textPrimaryLight
                                      : AppTheme.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hint,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall?.copyWith(
                                  color: light
                                      ? AppTheme.textSecondaryLight
                                      : AppTheme.textSecondaryLight.withValues(
                                          alpha: 0.85,
                                        ),
                                  height: 1.25,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: Colors.transparent,
                          child: Tooltip(
                            message: 'Sign out',
                            child: InkWell(
                              onTap: () => _confirmLogout(context),
                              borderRadius: BorderRadius.circular(18),
                              child: Ink(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: light
                                      ? Colors.white.withValues(alpha: 0.55)
                                      : Colors.white.withValues(alpha: 0.08),
                                  border: Border.all(
                                    color: AppTheme.cardBorderLite.withValues(
                                      alpha: light ? 1 : 0.35,
                                    ),
                                  ),
                                  boxShadow: light
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.04,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Icon(
                                  Icons.logout_rounded,
                                  size: 21,
                                  color: light
                                      ? AppTheme.textPrimaryLight
                                      : AppTheme.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 2,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.accent.withValues(alpha: 0),
                            AppTheme.accent.withValues(alpha: 0.45),
                            AppTheme.accentDeep.withValues(alpha: 0.35),
                            AppTheme.accent.withValues(alpha: 0),
                          ],
                          stops: const [0.0, 0.35, 0.65, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return bar;
  }
}

/// Gradient squircle mark — matches shell identity, reads “premium app” not generic toolbar.
class _TopBarMark extends StatelessWidget {
  const _TopBarMark({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.accent, AppTheme.accentDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.accent.withValues(alpha: 0.38),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.35),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.5),
                  width: 0.5,
                ),
              ),
            ),
          ),
          Icon(icon, color: Colors.white, size: 26),
        ],
      ),
    );
  }
}

/// Bottom tab strip (mobile only) — light glass + sliding pill; nav chrome is the side rail + top bar.
class _MobileFooterDock extends StatelessWidget {
  const _MobileFooterDock({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 32,
            offset: const Offset(0, 16),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: AppTheme.accent.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: GlassPanel(
        borderRadius: BorderRadius.circular(30),
        blurSigma: 24,
        elevated: false,
        padding: const EdgeInsets.fromLTRB(7, 9, 7, 9),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final n = _kShellNavItems.length;
            final w = constraints.maxWidth;
            final seg = w / n;

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                AnimatedPositioned(
                  duration: AppMotion.medium,
                  curve: AppMotion.emphasized,
                  left: seg * index,
                  top: 0,
                  bottom: 0,
                  width: seg,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: AnimatedContainer(
                        duration: AppMotion.fast,
                        curve: AppMotion.standard,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.white.withValues(alpha: 0.72),
                              AppTheme.accentSoft.withValues(alpha: 0.9),
                            ],
                          ),
                          border: Border.all(
                            color: AppTheme.accent.withValues(alpha: 0.22),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accent.withValues(alpha: 0.14),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: _DockTile(
                          item: _kShellNavItems[i],
                          selected: index == i,
                          onTap: () {
                            if (index != i) {
                              HapticFeedback.selectionClick();
                            }
                            onChanged(i);
                          },
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DockTile extends StatelessWidget {
  const _DockTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _ShellNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: AppTheme.accent.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 24,
                color: selected ? AppTheme.accentDeep : AppTheme.navUnselected,
              ),
              const SizedBox(height: 5),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelSmall?.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.2,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? AppTheme.accentDeep
                      : AppTheme.navUnselected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
