import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/api.dart';
import '../l10n/l10n.dart';
import '../theme.dart';
import 'common.dart';
import 'language_switcher.dart';

/// Provides the router's session to the shared account menu.
class PortalSession extends InheritedNotifier<ApiClient> {
  const PortalSession({
    super.key,
    required ApiClient client,
    required super.child,
  }) : super(notifier: client);

  static ApiClient of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PortalSession>()?.notifier ??
      apiClient;
}

enum Portal { host, admin }

class _NavItem {
  const _NavItem(this.route, this.icon, this.label);
  final String route;
  final IconData icon;
  final String label;
}

List<_NavItem> _hostItems(AppLocalizations l10n) => [
  _NavItem('/host/stations', AppIcons.station, l10n.hostNavStations),
  _NavItem('/host/ports', AppIcons.tool, l10n.hostNavPorts),
  _NavItem('/host/schedule', AppIcons.calendar, l10n.hostNavSchedule),
  _NavItem('/host/report', AppIcons.chart, l10n.hostNavReport),
];

List<_NavItem> _adminItems(AppLocalizations l10n) => [
  _NavItem('/admin/clusters', Icons.hub_outlined, l10n.adminNavClusters),
  _NavItem('/admin/review', Icons.fact_check_outlined, l10n.adminNavReview),
  _NavItem('/admin/tariff', AppIcons.money, l10n.adminNavTariff),
  _NavItem('/admin/solver', Icons.monitor_heart_outlined, l10n.adminNavSolver),
  _NavItem('/admin/benchmark', Icons.science_outlined, l10n.adminNavBenchmark),
  _NavItem('/admin/forecast', AppIcons.chart, l10n.adminNavForecast),
  _NavItem('/admin/audit', Icons.history_outlined, l10n.adminNavAudit),
];

const _defaultSimulationLabel = '__default__';

class WebShell extends StatelessWidget {
  const WebShell({
    super.key,
    required this.portal,
    required this.route,
    required this.eyebrow,
    required this.title,
    required this.children,
    this.actions = const [],
    this.simulationLabel = _defaultSimulationLabel,
  });

  final Portal portal;
  final String route;
  final String eyebrow;
  final String title;
  final List<Widget> children;
  final List<Widget> actions;
  final String? simulationLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= 960;
    final sidebar = _Sidebar(portal: portal, route: route);
    final resolvedSimLabel = simulationLabel == _defaultSimulationLabel
        ? l10n.commonSimulatedData
        : simulationLabel;
    final content = ListView(
      padding: EdgeInsets.fromLTRB(wide ? 32 : 16, 28, wide ? 32 : 16, 40),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MutedText(eyebrow, weight: FontWeight.w600),
                    if (resolvedSimLabel case final label?) SimTag(text: label),
                  ],
                ),
                const Gap(4),
                Text(title, style: AppFonts.display(size: wide ? 30 : 24)),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [...actions, const LanguageTogglePill()],
            ),
          ],
        ),
        for (final c in children) ...[const Gap(20), c],
      ],
    );

    return Scaffold(
      backgroundColor: AppColors.webBg,
      drawer: wide ? null : Drawer(width: 280, child: sidebar),
      appBar: wide
          ? null
          : AppBar(
              backgroundColor: Colors.white.withValues(alpha: .85),
              surfaceTintColor: Colors.transparent,
              title: Text(
                portal == Portal.host
                    ? l10n.portalHostTitle
                    : l10n.portalAdminTitle,
                style: AppFonts.display(size: 17),
              ),
            ),
      body: Stack(
        children: [
          const _Blobs(),
          Row(
            children: [
              if (wide) SizedBox(width: 260, child: sidebar),
              Expanded(child: content),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatefulWidget {
  const _Sidebar({required this.portal, required this.route});
  final Portal portal;
  final String route;

  @override
  State<_Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<_Sidebar> {
  static final _offsets = <Portal, double>{};
  late final _scroll = ScrollController(
    initialScrollOffset: _offsets[widget.portal] ?? 0,
  )..addListener(_remember);

  void _remember() => _offsets[widget.portal] = _scroll.offset;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final portal = widget.portal;
    final route = widget.route;
    final session = PortalSession.of(context);
    final items = portal == Portal.host ? _hostItems(l10n) : _adminItems(l10n);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .78),
            border: const Border(right: BorderSide(color: AppColors.border)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
          child: SafeArea(
            child: CustomScrollView(
              key: const ValueKey('portal-sidebar-scroll'),
              controller: _scroll,
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 0, 6, 20),
                        child: Row(
                          children: [
                            const BrandMark(size: 38),
                            const Gap(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'EV ShareGrid',
                                    style: AppFonts.display(size: 17),
                                  ),
                                  MutedText(
                                    portal == Portal.host
                                        ? l10n.portalHostSubtitle
                                        : l10n.portalAdminSubtitle,
                                    size: 11,
                                    weight: FontWeight.w600,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (final it in items) ...[
                        _SideLink(item: it, selected: it.route == route),
                        const Gap(6),
                      ],
                      const Spacer(),
                      const Gap(8),
                      const Divider(color: AppColors.border, height: 1),
                      const Gap(14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: AppColors.blue,
                              child: Text(
                                portal == Portal.host
                                    ? l10n.portalHostAvatar
                                    : l10n.portalAdminAvatar,
                                style: AppFonts.body(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const Gap(10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  BoldText(
                                    session.currentUser?['full_name']
                                            ?.toString() ??
                                        (portal == Portal.host
                                            ? l10n.portalHostFallbackName
                                            : l10n.portalAdminFallbackName),
                                    size: 13,
                                    maxLines: 1,
                                  ),
                                  MutedText(
                                    session.currentUser?['email']?.toString() ??
                                        '',
                                    size: 11,
                                    maxLines: 1,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(10),
                      TextButton.icon(
                        onPressed: () => context.go('/home'),
                        icon: const Icon(Icons.phone_iphone_rounded, size: 18),
                        label: Text(l10n.portalOpenUserApp),
                      ),
                      TextButton.icon(
                        onPressed: session.logout,
                        icon: const Icon(Icons.logout, size: 18),
                        label: Text(l10n.commonSignOut),
                      ),
                    ],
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

class _SideLink extends StatelessWidget {
  const _SideLink({required this.item, required this.selected});
  final _NavItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.skyInk : AppColors.body;
    return Material(
      color: selected ? AppColors.sky200 : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
            Navigator.of(context).pop();
          }
          context.go(item.route);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(item.icon, size: 20, color: fg),
                const Gap(12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.body(
                      size: 14,
                      weight: FontWeight.w600,
                      color: fg,
                    ),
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

class _Blobs extends StatelessWidget {
  const _Blobs();
  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
          child: Stack(
            children: [
              Positioned(
                left: MediaQuery.sizeOf(context).width * .22,
                top: -220,
                child: _circle(640),
              ),
              Positioned(right: -120, top: 520, child: _circle(520)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circle(double s) => Container(
    width: s,
    height: s,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.sky200.withValues(alpha: .75),
    ),
  );
}

/// Logo: ô vuông xanh, tia sét trắng, chấm đỏ.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.blue,
        borderRadius: BorderRadius.circular(size * .29),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(AppIcons.bolt, color: Colors.white, size: size * .6),
          Positioned(
            right: size * .14,
            top: size * .14,
            child: Container(
              width: size * .15,
              height: size * .15,
              decoration: const BoxDecoration(
                color: AppColors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Thẻ kính cho trang web (card .62 + blur).
class WebCard extends StatelessWidget {
  const WebCard({
    super.key,
    required this.children,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
    this.gap = 14,
  });
  final String? title;
  final Widget? trailing;
  final List<Widget> children;
  final EdgeInsets padding;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A0B1B3F),
            blurRadius: 36,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withValues(alpha: .85)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title!,
                            style: AppFonts.display(size: 19),
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0 || title != null) SizedBox(height: gap),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô KPI dạng kính cho web.
class WebKpi extends StatelessWidget {
  const WebKpi(this.label, this.value, {super.key, this.note, this.noteColor});
  final String label;
  final String value;
  final String? note;
  final Color? noteColor;

  @override
  Widget build(BuildContext context) {
    return WebCard(
      padding: const EdgeInsets.all(16),
      gap: 4,
      children: [
        MutedText(label, size: 12, weight: FontWeight.w600),
        Text(value, style: AppFonts.numbers(size: 26)),
        if (note != null)
          MutedText(
            note!,
            size: 12,
            weight: FontWeight.w600,
            color: noteColor ?? AppColors.muted,
          ),
      ],
    );
  }
}

/// Lưới tự co giãn: mỗi ô tối thiểu [minWidth].
class AutoGrid extends StatelessWidget {
  const AutoGrid({
    super.key,
    required this.children,
    this.minWidth = 180,
    this.gap = 12,
  });
  final List<Widget> children;
  final double minWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = ((c.maxWidth + gap) / (minWidth + gap)).floor().clamp(
          1,
          children.length,
        );
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final ch in children) SizedBox(width: w, child: ch)],
        );
      },
    );
  }
}

/// Ô nhập kiểu form web (nhãn + giá trị).
class WebField extends StatelessWidget {
  const WebField(this.label, this.value, {super.key, this.suffix});
  final String label;
  final String value;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MutedText(label, size: 12, weight: FontWeight.w700),
        const Gap(6),
        TextFormField(
          initialValue: value,
          style: AppFonts.body(size: 14, weight: FontWeight.w600),
          decoration: InputDecoration(
            isDense: true,
            suffixText: suffix,
            fillColor: Colors.white.withValues(alpha: .8),
          ),
        ),
      ],
    );
  }
}
