import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/labels.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class StationDetailScreen extends StatefulWidget {
  const StationDetailScreen({super.key, required this.stationId, this.client});

  final int? stationId;
  final ApiClient? client;

  @override
  State<StationDetailScreen> createState() => _StationDetailScreenState();
}

class _StationDetailScreenState extends State<StationDetailScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late Future<Map<String, dynamic>>? _station = _load();
  late Future<List<Map<String, dynamic>>>? _tariffs = _loadTariffs();

  Future<Map<String, dynamic>>? _load() {
    final id = widget.stationId;
    return id == null || id <= 0 ? null : _api.getStation(id);
  }

  Future<List<Map<String, dynamic>>>? _loadTariffs() => _station?.then(
    (station) =>
        _api.getTariffs(clusterId: (station['cluster_id'] as num?)?.toInt()),
  );

  void _retry() => setState(() {
    _station = _load();
    _tariffs = _loadTariffs();
  });

  Widget _tariffCard(int currentHour) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _tariffs,
        builder: (context, snapshot) {
          final l10n = context.l10n;
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return ApiErrorCard(
              error: snapshot.error!,
              onRetry: () => setState(() => _tariffs = _loadTariffs()),
            );
          }
          final rows = snapshot.data ?? const [];
          final prices = <String, num>{};
          for (final row in rows) {
            final tier = row['tariff_tier']?.toString();
            final price = row['vnd_per_kwh'];
            if (tier != null && price is num) {
              prices.putIfAbsent(tier, () => price);
            }
          }
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TariffStrip(highlightHour: currentHour, tariffs: rows),
                const Gap(8),
                for (final MapEntry(key: tier, value: price) in prices.entries)
                  MutedText(
                    '${tariffBandLabel(tier, l10n)}: ${formatVndPerKwh(price)}',
                    size: 12,
                  ),
                MutedText(l10n.stationDetailTariffFootnote, size: 11),
              ],
            ),
          );
        },
      );

  Future<void> _openDirections(num lat, num lng) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$lat,$lng',
    });
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.stationDetailMapsError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _station,
    builder: (context, snapshot) {
      final l10n = context.l10n;
      final station = snapshot.data;
      final lat = station?['lat'];
      final lng = station?['lng'];
      final ports = (station?['ports'] as List?)?.whereType<Map>() ?? const [];
      final active = station?['status'] == 'ACTIVE';
      return UserScaffold(
        tab: UserTab.map,
        showSimulationTag: false,
        actionBar: station != null && active
            ? GlassActionBar(
                children: [
                  Expanded(
                    flex: 3,
                    child: AppButton(
                      key: const ValueKey('quick-charge'),
                      label: l10n.stationDetailQuickCharge(
                        formatVietnamTime(quickChargeDeparture(DateTime.now())),
                        vehicleSocTarget(_api.currentUser),
                      ),
                      maxLines: 2,
                      icon: AppIcons.ai,
                      radius: 999,
                      fontSize: 13,
                      onPressed: () => context.go(
                        '/booking?stationId=${widget.stationId}&mode=quick',
                      ),
                    ),
                  ),
                  const Gap(8),
                  Expanded(
                    flex: 2,
                    child: AppButton(
                      label: l10n.stationDetailDetailedBooking,
                      radius: 999,
                      fontSize: 13,
                      kind: AppButtonKind.outline,
                      onPressed: () =>
                          context.go('/booking?stationId=${widget.stationId}'),
                    ),
                  ),
                ],
              )
            : null,
        children: [
          MobileHeader(
            title: l10n.stationDetailTitle,
            onBack: () => context.go('/map'),
          ),
          if (_station == null)
            AppCard(child: MutedText(l10n.stationDetailInvalidId))
          else if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            ApiErrorCard(error: snapshot.error!, onRetry: _retry)
          else if (station != null) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (active)
                    Pill.success(l10n.statusStationActive)
                  else
                    Pill(l10n.stationDetailNotActive),
                  const Gap(10),
                  Text(
                    station['name'].toString(),
                    style: AppFonts.display(size: 23),
                  ),
                  const Gap(6),
                  MutedText(
                    station['address']?.toString() ??
                        l10n.stationDetailNoAddress,
                  ),
                  if (station['is_24h'] == true)
                    MutedText(l10n.stationDetailOpen247)
                  else if (station['open_time'] != null &&
                      station['close_time'] != null)
                    MutedText(
                      '${station['open_time']} – ${station['close_time']}',
                    ),
                  if (station['station_power_kw'] case final num kw)
                    MutedText(l10n.stationDetailPowerCap(vnDec(kw))),
                  if ((station['free_ports'], station['port_count']) case (
                    final num free,
                    final num total,
                  ))
                    MutedText(l10n.stationDetailFreePortsNow(free, total)),
                  if (station['current_price_vnd'] case final num price)
                    MutedText(
                      l10n.stationDetailCurrentPrice(formatVndPerKwh(price)),
                    ),
                  if (station['service_fee_vnd'] case final num fee)
                    MutedText(l10n.stationDetailServiceFee(formatVnd(fee))),
                  if (lat is num && lng is num)
                    TextButton.icon(
                      icon: const Icon(Icons.directions_outlined),
                      label: Text(l10n.stationDetailDirections),
                      onPressed: () => _openDirections(lat, lng),
                    ),
                  if (active)
                    TextButton.icon(
                      icon: const Icon(Icons.qr_code_2_outlined),
                      label: Text(l10n.stationDetailWalkInAction),
                      onPressed: () =>
                          context.go('/walk-in?stationId=${widget.stationId}'),
                    ),
                ],
              ),
            ),
            SectionHeader(l10n.stationDetailTariffHeader),
            _tariffCard(vietnamWallTime(DateTime.now()).hour),
            SectionHeader(l10n.stationDetailPortsHeader),
            if (ports.isEmpty)
              AppCard(child: MutedText(l10n.stationDetailNoPorts)),
            for (final port in ports)
              AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const IconBox(AppIcons.plug, size: 38),
                  title: BoldText(
                    '${port['port_code']} · ${port['connector_type']}',
                  ),
                  subtitle: MutedText('${vnNum(port['max_power_kw'])} kW'),
                  trailing: MutedText(
                    portStatusLabel(port['status'], l10n),
                    size: 11,
                  ),
                ),
              ),
          ],
        ],
      );
    },
  );
}
