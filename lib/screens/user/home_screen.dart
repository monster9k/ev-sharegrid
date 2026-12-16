import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/labels.dart';
import '../../data/notification_feed.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late var _stations = _api.getStations();
  late final _tariffs = _api.getTariffs();
  late var _requests = _api.role == 'USER'
      ? _api.getMyRequests(limit: 1)
      : null;
  late final _inbox = NotificationFeed(_api)..start();
  late final _lifecycle = AppLifecycleListener(
    onHide: _inbox.stop,
    onShow: _inbox.start,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _inbox.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fullName = _api.currentUser?['full_name']?.toString();
    final vehicles = (_api.currentUser?['vehicles'] as List?)?.whereType<Map>();
    final vehicle = vehicles?.firstOrNull;
    return UserScaffold(
      tab: UserTab.home,
      showSimulationTag: false,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MutedText(l10n.homeCityDaNang),
                  Text(
                    fullName == null
                        ? l10n.homeGreetingGeneric
                        : l10n.homeGreetingNamed(fullName),
                    style: AppFonts.display(size: 26),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: _inbox,
              builder: (context, _) {
                final unread = _inbox.unreadCount;
                return CircleIconButton(
                  AppIcons.bell,
                  badge: unread > 0,
                  tooltip: unread > 0
                      ? l10n.homeNotificationsUnread(unread)
                      : l10n.profileNotifications,
                  onTap: () => context.go('/notifications'),
                );
              },
            ),
          ],
        ),
        if (vehicle != null)
          AppCard(
            color: AppColors.sky200,
            onTap: () => context.go('/garage'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BoldText(
                  '${vehicle['nickname'] ?? vehicle['model_name']} · ${vehicle['plate_number'] ?? '—'}',
                  color: AppColors.skyInk,
                ),
                const Gap(4),
                MutedText(
                  '${vehicle['brand']} ${vehicle['model_name']} · ${vehicle['connector_type']}',
                  color: AppColors.skyInk,
                ),
              ],
            ),
          ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _tariffs,
          builder: (context, snapshot) {
            final tariffs = snapshot.data;
            final nowHour = vietnamWallTime(DateTime.now()).hour;
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: BoldText(l10n.homeTariffTitle, size: 16)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sky100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.blue,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const Gap(4),
                            Text(
                              l10n.homeCurrentHour(nowHour),
                              style: AppFonts.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: AppColors.skyInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  TariffStrip(highlightHour: nowHour, tariffs: tariffs),
                  const Gap(10),
                  if (snapshot.hasError)
                    MutedText(l10n.homeTariffLoadFailed, size: 12)
                  else if (tariffs != null)
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        for (final (tier, color, label) in [
                          ('OFF_PEAK', AppColors.offPeak, l10n.tariffOffPeak),
                          ('NORMAL', AppColors.normal, l10n.tariffNormal),
                          ('PEAK', AppColors.peak, l10n.tariffPeak),
                        ])
                          if (_tierPrice(tariffs, tier) case final price?)
                            _TariffLegend(
                              color: color,
                              label: label,
                              price: price,
                            ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
        Row(
          children: [
            for (final (icon, label, route) in [
              (AppIcons.map, l10n.navMap, '/map'),
              (AppIcons.calendar, l10n.homeActionBook, '/booking'),
              (AppIcons.ai, l10n.homeActionSchedule, '/schedule'),
              (AppIcons.car, l10n.homeActionMyVehicles, '/garage'),
            ])
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.go(route),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        IconBox(
                          icon,
                          size: 52,
                          iconSize: 24,
                          bg: AppColors.sky200,
                          fg: AppColors.skyInk,
                        ),
                        const Gap(6),
                        Text(
                          label,
                          style: AppFonts.body(
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        SectionHeader(
          l10n.homeActiveStations,
          action: l10n.homeViewMap,
          onAction: () => context.go('/map'),
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _stations,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return ApiErrorCard(
                error: snapshot.error!,
                onRetry: () => setState(() => _stations = _api.getStations()),
              );
            }
            final stations = (snapshot.data ?? const [])
                .where((station) => station['status'] == 'ACTIVE')
                .take(3)
                .toList();
            if (stations.isEmpty) {
              return AppCard(child: MutedText(l10n.homeNoActiveStations));
            }
            return Column(
              children: [
                for (final station in stations)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconBox(AppIcons.station, size: 40),
                    title: BoldText(
                      station['name']?.toString() ?? l10n.homeStationFallback,
                    ),
                    subtitle: MutedText(station['address']?.toString() ?? '—'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.go('/station/${station['station_id']}'),
                  ),
              ],
            );
          },
        ),
        SectionHeader(
          l10n.homeLatestSchedule,
          action: l10n.navBookings,
          onAction: () => context.go('/sessions'),
        ),
        if (_requests == null)
          SignInCard(l10n.homeSignInForSchedules)
        else
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _requests,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                return ApiErrorCard(
                  error: snapshot.error!,
                  onRetry: () =>
                      setState(() => _requests = _api.getMyRequests(limit: 1)),
                );
              }
              final latest = snapshot.data?.firstOrNull;
              if (latest == null) {
                return AppCard(child: MutedText(l10n.homeNoSchedules));
              }
              final cStart = DateTime.tryParse(
                (latest['charge_start'] ?? latest['charge_window_start'])
                        ?.toString() ??
                    '',
              );
              final cEnd = DateTime.tryParse(
                (latest['charge_end'] ?? latest['charge_window_end'])
                        ?.toString() ??
                    '',
              );
              final port = latest['port_code']?.toString();
              final cost = asNum(
                latest['total_vnd'] ?? latest['estimated_cost_vnd'],
              );
              final summaryLine = cStart != null && cEnd != null
                  ? [
                      l10n.homeChargeSpan(
                        formatVietnamTime(cStart),
                        formatVietnamTime(cEnd),
                      ),
                      formatVietnamShortDate(cStart),
                      if (port != null && port.isNotEmpty)
                        l10n.homePortLabel(port),
                      if (cost != null) formatVnd(cost),
                    ].join(' · ')
                  : null;
              return AppCard(
                onTap: () =>
                    context.go('/schedule?requestId=${latest['request_id']}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: BoldText(
                            '${requestRef(latest['request_id'], l10n)} · ${latest['station_name'] ?? l10n.homeStationFallback}',
                          ),
                        ),
                        const Gap(8),
                        Pill(requestStatusLabel(latest['status'], l10n)),
                      ],
                    ),
                    if (summaryLine != null) ...[
                      const Gap(6),
                      Text(
                        summaryLine,
                        style: AppFonts.body(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AppColors.skyInk,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

String? _tierPrice(List<Map<String, dynamic>> rows, String tier) {
  final prices = {
    for (final row in rows)
      if (row['tariff_tier']?.toString().toUpperCase() == tier)
        if (row['vnd_per_kwh'] case final num price) price.round(),
  }.toList()..sort();
  if (prices.isEmpty) return null;
  final range = prices.length == 1
      ? vnInt(prices.first)
      : '${vnInt(prices.first)}–${vnInt(prices.last)}';
  return '$range ${vndPerKwhUnit()}';
}

class _TariffLegend extends StatelessWidget {
  const _TariffLegend({
    required this.color,
    required this.label,
    required this.price,
  });

  final Color color;
  final String label;
  final String price;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const Gap(5),
      Text(
        '$label: $price',
        style: AppFonts.body(size: 11, color: AppColors.body),
      ),
    ],
  );
}
