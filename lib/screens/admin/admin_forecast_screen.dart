import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/labels.dart';
import '../../data/charging_time.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

class AdminForecastScreen extends StatefulWidget {
  const AdminForecastScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminForecastScreen> createState() => _AdminForecastScreenState();
}

class _AdminForecastScreenState extends PortalRowsState<AdminForecastScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  int? _cluster;
  String _model = 'BEST';
  bool _includeSimulated = false;
  bool _running = false;
  PortalRow? _forecast;
  PortalRow? _training;
  Object? _error;
  int? _ms;

  @override
  Future<List<PortalRow>> loadRows() => _api.getAdminClusters();

  Future<void> _run(int id) async {
    if (_running) return;
    final timer = Stopwatch()..start();
    setState(() {
      _running = true;
      _forecast = null;
      _error = null;
    });
    try {
      final result = await _api.runForecast(
        id,
        _model,
        includeSimulated: _includeSimulated,
      );
      if (!mounted) return;
      setState(() {
        _forecast = result;
        _ms = timer.elapsedMilliseconds;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _train(int id) async {
    if (_running) return;
    setState(() {
      _running = true;
      _training = null;
      _error = null;
    });
    try {
      final result = await _api.trainForecast(
        id,
        includeSimulated: _includeSimulated,
      );
      if (mounted) setState(() => _training = result);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  static String _num(Object? value) => value is num ? vnDec(value, 2) : '—';

  static String _metrics(AppLocalizations l10n, Object? metrics) {
    if (metrics is! Map) return l10n.adminForecastNoHoldout;
    return l10n.adminForecastMetrics(
      _num(metrics['mae']),
      _num(metrics['rmse']),
    );
  }

  static String _label(AppLocalizations l10n, Object? label) =>
      label == 'SIMULATED'
      ? l10n.adminForecastLabelSim
      : l10n.adminForecastLabelReal;

  String _time(Object? value) {
    final time = DateTime.tryParse(value?.toString() ?? '');
    return time == null
        ? '—'
        : '${formatChargingDate(vietnamWallTime(time))} · ${formatVietnamTime(time)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final forecast = _forecast;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/forecast',
      title: l10n.adminForecastTitle,
      eyebrow: l10n.portalAdminTitle,
      simulationLabel: l10n.commonSimTag,
      children: [
        MutedText(l10n.adminForecastDisclaimer),
        dataPane((rows) {
          if (rows.isEmpty) {
            return AppCard(child: MutedText(l10n.adminClustersEmpty));
          }
          final id = _cluster ?? (rows.first['cluster_id'] as num).toInt();
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: id,
                  decoration: InputDecoration(
                    labelText: l10n.adminForecastClusterLabel,
                  ),
                  isExpanded: true,
                  items: [
                    for (final row in rows)
                      DropdownMenuItem(
                        value: (row['cluster_id'] as num).toInt(),
                        child: Text('${row['name']}'),
                      ),
                  ],
                  onChanged: _running
                      ? null
                      : (value) => setState(() => _cluster = value),
                ),
                const Gap(10),
                DropdownButtonFormField<String>(
                  initialValue: _model,
                  decoration: InputDecoration(
                    labelText: l10n.adminForecastModelLabel,
                  ),
                  items: [
                    for (final model in const [
                      'BEST',
                      'HOURLY_MEAN',
                      'RANDOM_FOREST',
                      'XGBOOST',
                    ])
                      DropdownMenuItem(
                        value: model,
                        child: Text(forecastModelLabel(model)),
                      ),
                  ],
                  onChanged: _running
                      ? null
                      : (value) => setState(() => _model = value!),
                ),
                const Gap(4),
                SwitchListTile(
                  key: const ValueKey('include-simulated'),
                  contentPadding: EdgeInsets.zero,
                  value: _includeSimulated,
                  title: Text(l10n.adminForecastUseSimTitle),
                  subtitle: Text(l10n.adminForecastUseSimSub),
                  onChanged: _running
                      ? null
                      : (value) => setState(() => _includeSimulated = value),
                ),
                const Gap(8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    WebBtn(
                      _running
                          ? l10n.adminForecastRunning
                          : l10n.adminForecastRunBtn,
                      primary: true,
                      onTap: _running ? null : () => _run(id),
                    ),
                    WebBtn(
                      l10n.adminForecastRetrainBtn,
                      onTap: _running ? null : () => _train(id),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        if (_running) const LinearProgressIndicator(),
        if (_error case ApiException(code: 'FORECAST_NO_HISTORY'))
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BoldText(l10n.adminForecastNoHistoryTitle),
                const Gap(4),
                MutedText(
                  _includeSimulated
                      ? l10n.adminForecastNoHistoryWithSim
                      : l10n.adminForecastNoHistoryRealOnly,
                ),
                if (!_includeSimulated)
                  TextButton(
                    onPressed: _running
                        ? null
                        : () => setState(() {
                            _includeSimulated = true;
                            _error = null;
                          }),
                    child: Text(l10n.adminForecastEnableSimBtn),
                  ),
              ],
            ),
          )
        else if (_error != null)
          ApiErrorCard(error: _error!),
        if (_training != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BoldText(
                  l10n.adminForecastTrainedHeader(
                    '${_training!['trained_hours'] ?? ''}',
                    forecastModelLabel(_training!['best_model']),
                  ),
                ),
                MutedText(_label(l10n, _training!['data_label'])),
                for (final row in portalRows(_training!['results']))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: BoldText(
                      '${forecastModelLabel(row['requested_model'])} → ${forecastModelLabel(row['model'])}',
                    ),
                    trailing: MutedText(_metrics(l10n, row['metrics'])),
                  ),
              ],
            ),
          ),
        if (forecast != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BoldText(
                  l10n.adminForecastResultHeader(
                    '${forecast['cluster_id'] ?? ''}',
                    forecastModelLabel(forecast['model']),
                    vnDec((_ms ?? 0) / 1000, 1),
                  ),
                ),
                MutedText(_label(l10n, forecast['data_label'])),
                MutedText(_metrics(l10n, forecast['metrics'])),
                for (final warning
                    in (forecast['warnings'] as List? ?? const []))
                  InfoNote(warning.toString(), warn: true),
                for (final row in portalRows(forecast['predictions']))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: BoldText(_time(row['hour_start'])),
                    trailing: MutedText(
                      l10n.adminForecastArrivalsUnit(
                        vnNum(row['pred_arrivals']),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
