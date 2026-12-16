import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/file_save.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import '../admin/admin_common.dart';

/// H4 – Báo cáo tháng của một trạm (`GET /host/reports/monthly`) và tải CSV.
class HostReportScreen extends StatefulWidget {
  const HostReportScreen({super.key, this.stationId, this.month, this.client});

  final int? stationId;

  /// `YYYY-MM`; defaults to the current month in Vietnam time.
  final String? month;
  final ApiClient? client;

  @override
  State<HostReportScreen> createState() => _HostReportScreenState();
}

class _HostReportScreenState extends PortalRowsState<HostReportScreen> {
  static final _monthPattern = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');

  ApiClient get _api => widget.client ?? apiClient;
  late final String _month = _validMonth(widget.month);
  (int, String)? _reportKey;
  Future<Map<String, dynamic>>? _report;

  @override
  Future<List<PortalRow>> loadRows() => _api.getHostStations();

  static String _monthOf(DateTime instant) {
    final local = vietnamWallTime(instant);
    return '${local.year}-${local.month.toString().padLeft(2, '0')}';
  }

  static String _validMonth(String? month) =>
      month != null && _monthPattern.hasMatch(month)
      ? month
      : _monthOf(DateTime.now());

  /// The last 12 months (Vietnam time), newest first, plus [_month].
  List<String> get _months {
    final now = vietnamWallTime(DateTime.now());
    final months = [
      for (var i = 0; i < 12; i++)
        _monthOf(DateTime.utc(now.year, now.month - i, 15)),
    ];
    if (!months.contains(_month)) months.insert(0, _month);
    return months;
  }

  Future<Map<String, dynamic>> _reportFor(int stationId) {
    final key = (stationId, _month);
    if (_reportKey != key || _report == null) {
      _reportKey = key;
      _report = _api.getHostMonthlyReport(stationId, _month);
    }
    return _report!;
  }

  void _go({required int stationId, String? month}) =>
      context.go('/host/report?stationId=$stationId&month=${month ?? _month}');

  Future<void> _downloadCsv(int stationId) {
    final filename = 'bao-cao-tram-$stationId-$_month.csv';
    return perform(
      () async {
        final csv = await _api.getHostMonthlyReportCsv(stationId, _month);
        return {'downloaded': await saveTextFile(filename, csv)};
      },
      (result) => result['downloaded'] == true
          ? currentL10n.hostReportCsvDownloaded(filename)
          : currentL10n.hostReportCsvCopied(filename),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.host,
      route: '/host/report',
      eyebrow: l10n.portalHostTitle,
      title: l10n.hostNavReport,
      simulationLabel: null,
      children: [
        ...operationFeedback,
        dataPane((stations) {
          if (stations.isEmpty) {
            return AppCard(child: MutedText(l10n.hostNoStationsAccount));
          }
          final station = HostStationMemory.pick(stations, widget.stationId);
          if (station == null) {
            return AppCard(
              child: TextButton(
                onPressed: () => context.go('/host/stations'),
                child: Text(l10n.hostStationNotOwnedBack),
              ),
            );
          }
          final stationId = (station['station_id'] as num).toInt();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 320,
                    child: PortalStationPicker(
                      stations: stations,
                      stationId: stationId,
                      onChanged: (id) => _go(stationId: id),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      initialValue: _month,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.hostReportMonthLabel,
                      ),
                      items: [
                        for (final month in _months)
                          DropdownMenuItem(value: month, child: Text(month)),
                      ],
                      onChanged: (month) {
                        if (month != null) {
                          _go(stationId: stationId, month: month);
                        }
                      },
                    ),
                  ),
                  WebBtn(
                    l10n.hostReportDownloadCsv,
                    icon: Icons.download_outlined,
                    onTap: working ? null : () => _downloadCsv(stationId),
                  ),
                ],
              ),
              const Gap(16),
              FutureBuilder<Map<String, dynamic>>(
                future: _reportFor(stationId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return ApiErrorCard(
                      error: snapshot.error!,
                      onRetry: () => setState(() => _report = null),
                    );
                  }
                  final report = snapshot.data;
                  if (report == null) return const LinearProgressIndicator();
                  return _ReportView(report: report);
                },
              ),
            ],
          );
        }),
      ],
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView({required this.report});

  final Map<String, dynamic> report;

  Map<String, dynamic> _part(String key) => report[key] is Map
      ? Map<String, dynamic>.from(report[key] as Map)
      : const {};

  static String _n(Object? value) {
    if (value is! num) return '—';
    return value == value.roundToDouble() ? vnInt(value) : vnDec(value, 1);
  }

  static String _money(Object? value) => value is num ? formatVnd(value) : '—';

  static String _pct(Object? rate) =>
      rate is num ? '${_n((rate * 1000).round() / 10)}%' : '—';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final requests = _part('requests');
    final energy = _part('energy');
    final cost = _part('cost');
    final peak = _part('peak');
    final onTime = _part('on_time');
    final noShow = _part('no_show');
    final fee = _part('service_fee');
    final simulated = report['is_simulated'] == true;
    final peakAt = DateTime.tryParse('${peak['peak_slot_start']}');
    final withoutReference = cost['requests_without_reference'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (simulated)
          AppCard(
            child: Row(
              children: [
                SimTag(text: l10n.commonSimTag),
                const Gap(8),
                Expanded(
                  child: MutedText(
                    '${report['simulated_note'] ?? l10n.hostReportSimFallbackNote}',
                  ),
                ),
              ],
            ),
          ),
        const Gap(12),
        AutoGrid(
          minWidth: 220,
          children: [
            WebKpi(
              l10n.hostReportKpiRequests,
              _n(requests['total']),
              note: l10n.hostReportKpiRequestsNote(
                _n(requests['done']),
                _n(requests['no_show']),
                _n(requests['cancelled']),
                _n(requests['failed']),
                _n(requests['open']),
              ),
            ),
            WebKpi(
              l10n.hostReportKpiEnergy,
              '${_n(energy['total_kwh'])} kWh',
              note: energy['is_simulated'] == true
                  ? l10n.hostReportKpiSessionsSim(_n(energy['sessions']))
                  : l10n.hostReportKpiSessions(_n(energy['sessions'])),
            ),
            WebKpi(
              l10n.hostReportKpiSavings,
              _money(cost['savings_vnd']),
              note: l10n.hostReportKpiSavingsNote(
                _money(cost['scheduled_cost_vnd']),
                _money(cost['charge_now_cost_vnd']),
              ),
            ),
            WebKpi(
              l10n.hostReportKpiPeak,
              '${_n(peak['peak_kw'])} kW',
              note: l10n.hostReportKpiPeakNote(
                _n(peak['peak_kw']),
                peakAt == null
                    ? ''
                    : l10n.hostReportKpiPeakAt(
                        formatVietnamTime(peakAt),
                        formatChargingDate(vietnamWallTime(peakAt)),
                      ),
                _n(peak['peak_pct_of_cap']),
                _n(peak['station_power_kw']),
                _n(peak['slots_over_cap']),
              ),
            ),
            WebKpi(
              l10n.hostReportKpiOnTime,
              _pct(onTime['rate']),
              note: l10n.hostReportKpiOnTimeNote(
                _n(onTime['on_time']),
                _n(onTime['done']),
              ),
            ),
            WebKpi(
              l10n.hostReportKpiNoShow,
              _pct(noShow['rate']),
              note: l10n.hostReportKpiNoShowNote(
                _n(noShow['count']),
                _n(requests['total']),
              ),
            ),
            WebKpi(l10n.resultServiceFee, '—', note: '${fee['note'] ?? ''}'),
          ],
        ),
        const Gap(12),
        if (cost['method'] != null) MutedText('${cost['method']}', size: 12),
        if (withoutReference is num && withoutReference > 0)
          MutedText(
            l10n.hostReportWithoutRefNote(_n(withoutReference)),
            size: 12,
          ),
      ],
    );
  }
}
