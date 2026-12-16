import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

/// A4 – Giám sát vận hành & hàng đợi: `GET /admin/jobs` (optimization_job,
/// outbox theo cụm) và `GET /admin/runs` (optimization_run vận hành).
class AdminSolverScreen extends StatefulWidget {
  const AdminSolverScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminSolverScreen> createState() => _AdminSolverScreenState();
}

typedef _Monitoring = ({PortalRow jobs, PortalRow runs});

class _AdminSolverScreenState extends State<AdminSolverScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late Future<_Monitoring> _data = _load();

  Future<_Monitoring> _load() async {
    // Future.wait rethrows the first ApiException so its message is shown.
    final [jobs, runs] = await Future.wait([
      _api.getAdminJobs(),
      _api.getAdminRuns(),
    ]);
    return (jobs: jobs, runs: runs);
  }

  void _reload() => setState(() {
    _data = _load();
  });

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  static String _count(Object? value) => switch (_int(value)) {
    null => '—',
    final n => vnInt(n),
  };

  /// solve_ms do AI báo: mili giây dưới 1 giây, giây từ 1 giây trở lên.
  static String _duration(Object? ms) => switch (ms) {
    num v when v >= 1000 => '${vnDec(v / 1000, 2)} s',
    num v => '${vnInt(v)} ms',
    _ => '—',
  };

  static String _time(Object? value) {
    final time = DateTime.tryParse(value?.toString() ?? '');
    if (time == null) return '—';
    final wall = vietnamWallTime(time);
    final today = vietnamWallTime(DateTime.now());
    if (wall.year == today.year &&
        wall.month == today.month &&
        wall.day == today.day) {
      return formatVietnamTime(time);
    }
    final day =
        '${wall.day.toString().padLeft(2, '0')}/'
        '${wall.month.toString().padLeft(2, '0')}'
        '${wall.year == today.year ? '' : '/${wall.year}'}';
    return '$day ${formatVietnamTime(time)}';
  }

  static Widget? _staleWarning(AppLocalizations l10n, List<PortalRow> queue) {
    final now = DateTime.now();
    final stale = [
      for (final row in queue)
        if (DateTime.tryParse('${row['oldest_pending_at']}') case final oldest?
            when now.difference(oldest) > const Duration(hours: 1))
          l10n.adminSolverStaleItem(
            '${row['cluster_name'] ?? l10n.adminSolverClusterFallback('${row['cluster_id']}')}',
            _time(row['oldest_pending_at']),
          ),
    ];
    if (stale.isEmpty) return null;
    return Container(
      key: const ValueKey('stale-events-warning'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        border: Border.all(color: AppColors.warning.withValues(alpha: .4)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        l10n.adminSolverStaleBanner(stale.join(' · ')),
        style: AppFonts.body(
          size: 13,
          weight: FontWeight.w600,
          color: AppColors.warning,
        ),
      ),
    );
  }

  static String _version(Object? value) =>
      _int(value) == null ? '—' : 'v${_int(value)}';

  static String _fallbackReason(AppLocalizations l10n, String reason) =>
      switch (reason) {
        'THRESHOLD_EXCEEDED' => l10n.adminSolverFallbackThreshold,
        'TIME_BUDGET_EXHAUSTED' => l10n.adminSolverFallbackTime,
        'SEED_NOT_IMPROVED' => l10n.adminSolverFallbackSeed,
        'SOLVER_ERROR' => l10n.adminSolverFallbackError,
        _ => reason,
      };

  bool _acknowledging = false;

  Future<void> _acknowledge() async {
    setState(() => _acknowledging = true);
    try {
      await _api.acknowledgeDeadEvents();
      if (!mounted) return;
      _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(currentL10n.adminSolverAckFailed(error.message)),
        ),
      );
    } finally {
      if (mounted) setState(() => _acknowledging = false);
    }
  }

  Widget? _deadWarning(
    AppLocalizations l10n,
    PortalRow totals,
    List<PortalRow> queue,
  ) {
    final dead = _int(totals['dead_events']) ?? 0;
    if (dead <= 0) return null;
    final unscheduled = _int(totals['dead_unscheduled']) ?? dead;
    final covered = dead - unscheduled;
    final urgent = unscheduled > 0;
    final clusters = [
      for (final row in queue)
        if ((_int(row['dead_unscheduled'] ?? row['dead_events']) ?? 0) > 0)
          '${row['cluster_name'] ?? l10n.adminSolverClusterFallback('${row['cluster_id']}')}: '
              '${_count(row['dead_unscheduled'] ?? row['dead_events'])}',
    ].join(' · ');
    final message = urgent
        ? l10n.adminSolverDeadUrgent(
            _count(unscheduled),
            clusters.isEmpty ? '' : ' – $clusters',
            covered > 0
                ? l10n.adminSolverDeadCoveredExtra(_count(covered))
                : '',
          )
        : l10n.adminSolverDeadCoveredOnly(_count(dead));
    final color = urgent ? AppColors.red : AppColors.navy;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: urgent ? AppColors.redBg : AppColors.sky100,
        border: Border.all(color: color.withValues(alpha: .4)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            urgent ? Icons.error_outline : Icons.info_outline,
            color: color,
            size: 20,
          ),
          const Gap(10),
          Expanded(
            child: Text(
              message,
              style: AppFonts.body(
                size: 13,
                weight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          const Gap(10),
          WebBtn(
            _acknowledging ? l10n.commonSaving : l10n.adminSolverAckButton,
            icon: Icons.done_all,
            onTap: _acknowledging ? null : _acknowledge,
          ),
        ],
      ),
    );
  }

  PortalRow _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/solver',
      eyebrow: l10n.adminSolverEyebrow,
      title: l10n.adminSolverTitle,
      simulationLabel: null,
      actions: [
        WebBtn(l10n.adminSolverReload, icon: Icons.refresh, onTap: _reload),
      ],
      children: [
        FutureBuilder<_Monitoring>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ApiErrorCard(error: snapshot.error!, onRetry: _reload);
            }
            final data = snapshot.data;
            if (data == null) return const LinearProgressIndicator();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _content(l10n, data),
            );
          },
        ),
      ],
    );
  }

  List<Widget> _content(AppLocalizations l10n, _Monitoring data) {
    final totals = _map(data.jobs['totals']);
    final summary = _map(data.runs['summary']);
    final queue = portalRows(data.jobs['queue']);
    final jobs = portalRows(data.jobs['jobs']);
    final runs = portalRows(data.runs['runs']);
    final clusterNames = {
      for (final row in queue)
        _int(row['cluster_id']): row['cluster_name']?.toString(),
    };
    final byStatus = _map(
      summary['by_status'],
    ).entries.map((e) => '${e.key} ${e.value}').join(' · ');
    final deadWarning = _deadWarning(l10n, totals, queue);
    final staleWarning = _staleWarning(l10n, queue);
    return [
      if (deadWarning != null) ...[deadWarning, const Gap(16)],
      if (staleWarning != null) ...[staleWarning, const Gap(16)],
      AutoGrid(
        minWidth: 200,
        children: [
          WebKpi(
            l10n.adminSolverKpiQueueDepth,
            _count(totals['queue_depth']),
            note: l10n.adminSolverKpiQueueNote(
              _count(totals['pending_events']),
              _count(totals['retrying_events']),
              _count(totals['dead_events']),
            ),
          ),
          WebKpi(
            l10n.adminSolverKpiJobs,
            '${_count(totals['queued_jobs'])} / ${_count(totals['running_jobs'])}',
            note: l10n.adminSolverKpiJobsNote(_count(totals['failed_jobs'])),
            noteColor: (_int(totals['failed_jobs']) ?? 0) > 0
                ? AppColors.red
                : null,
          ),
          WebKpi(
            l10n.adminSolverKpiFallback,
            '${_count(summary['fallback_count'])} / ${_count(summary['total_runs'])}',
            note: byStatus.isEmpty ? l10n.adminSolverNoRunsYet : byStatus,
          ),
          WebKpi(
            l10n.adminSolverKpiSolveMs,
            _duration(summary['avg_solve_ms']),
            note: l10n.adminSolverKpiSolveMsNote(
              _duration(summary['max_solve_ms']),
            ),
          ),
        ],
      ),
      const Gap(20),
      WebCard(
        title: l10n.adminSolverQueueCardTitle,
        trailing: MutedText(
          l10n.adminSolverUpdatedAt(_time(data.jobs['as_of'])),
          size: 12,
        ),
        children: [
          if (queue.isEmpty)
            MutedText(l10n.adminClustersEmpty)
          else
            _table(
              width: 900,
              columns: [
                l10n.adminForecastClusterLabel,
                l10n.adminSolverColDepth,
                l10n.adminSolverColQueued,
                l10n.adminSolverColRunning,
                l10n.adminSolverColFailed,
                l10n.adminSolverColPendingEvents,
                l10n.adminSolverColRetrying,
                l10n.adminSolverColDead,
                l10n.adminSolverColOldest,
              ],
              flex: const [14, 5, 5, 5, 5, 5, 5, 5, 7],
              rows: [
                for (final row in queue)
                  [
                    cellText('${row['cluster_name'] ?? '—'}', bold: true),
                    cellText(_count(row['queue_depth']), bold: true),
                    cellText(_count(row['queued_jobs'])),
                    cellText(_count(row['running_jobs'])),
                    cellText(_count(row['failed_jobs'])),
                    cellText(_count(row['pending_events'])),
                    cellText(_count(row['retrying_events'])),
                    cellText(_count(row['dead_events'])),
                    cellText(_time(row['oldest_pending_at'])),
                  ],
              ],
            ),
          MutedText(l10n.adminSolverQueueFootnote, size: 12),
        ],
      ),
      const Gap(20),
      WebCard(
        title: l10n.adminSolverJobsCardTitle,
        children: [
          if (jobs.isEmpty)
            MutedText(l10n.adminSolverJobsEmpty)
          else
            _table(
              width: 1000,
              columns: [
                'Job',
                l10n.adminForecastClusterLabel,
                l10n.adminSolverColTrigger,
                'Version',
                'Event',
                'Request',
                l10n.adminSolverColAttempts,
                'Worker',
                l10n.adminSolverColQueuedAt,
                l10n.adminSolverColStatus,
              ],
              flex: const [4, 10, 8, 4, 4, 4, 3, 6, 5, 14],
              rows: [for (final job in jobs) _jobRow(l10n, job, clusterNames)],
            ),
        ],
      ),
      const Gap(20),
      WebCard(
        title: l10n.adminSolverRunsCardTitle,
        trailing: MutedText(l10n.adminSolverRunsSubtitle, size: 12),
        children: [
          if (runs.isEmpty)
            MutedText(l10n.adminSolverRunsEmpty)
          else
            _table(
              width: 1000,
              columns: [
                'Run',
                l10n.adminForecastClusterLabel,
                l10n.adminSolverColTrigger,
                l10n.adminSolverColAlgorithm,
                l10n.adminSolverColStatus,
                'Version',
                'n_req',
                'solve_ms',
                l10n.adminSolverColShortfall,
                l10n.adminSolverColStartedAt,
              ],
              flex: const [4, 10, 8, 7, 7, 4, 4, 5, 5, 4],
              rows: [for (final run in runs) _runRow(l10n, run)],
            ),
          MutedText(l10n.adminSolverRunsFootnote, size: 12),
        ],
      ),
    ];
  }

  List<Widget> _jobRow(
    AppLocalizations l10n,
    PortalRow job,
    Map<int?, String?> clusterNames,
  ) {
    final error = _map(job['error']);
    final cluster = _int(job['cluster_id']);
    return [
      cellText('#${job['job_id']}', bold: true),
      cellText(
        clusterNames[cluster] ??
            l10n.adminSolverClusterFallback('${cluster ?? '—'}'),
      ),
      cellText('${job['trigger_type'] ?? '—'}', size: 12),
      cellText(_version(job['version'])),
      cellText(_count(job['events_count'])),
      cellText(_count(job['request_count'])),
      cellText(_count(job['attempt_count'])),
      cellText('${job['worker_id'] ?? '—'}', size: 12),
      cellText(_time(job['queued_at'])),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          solverStatusPill('${job['status'] ?? '—'}'),
          if (job['lease_expired'] == true)
            cellText(
              l10n.adminSolverLeaseExpired,
              size: 11,
              color: AppColors.red,
            ),
          if (error.isNotEmpty)
            cellText(
              '${error['code'] ?? l10n.adminSolverErrorFallbackCode}: ${error['message'] ?? ''}',
              size: 11,
              color: AppColors.red,
            ),
          if (job['retry_at'] != null)
            cellText(l10n.adminSolverRetryAt(_time(job['retry_at'])), size: 11),
        ],
      ),
    ];
  }

  List<Widget> _runRow(AppLocalizations l10n, PortalRow run) {
    final shortfall = _map(run['kpi'])['total_shortfall_kwh'];
    final reason = run['fallback_reason']?.toString();
    return [
      cellText('#${run['run_id']}', bold: true),
      cellText(
        '${run['cluster_name'] ?? l10n.adminSolverClusterFallback('${run['cluster_id']}')}',
      ),
      cellText('${run['trigger_type'] ?? '—'}', size: 12),
      cellText('${run['algorithm'] ?? '—'}', size: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          solverStatusPill('${run['status'] ?? '—'}'),
          if (reason != null) cellText(_fallbackReason(l10n, reason), size: 11),
        ],
      ),
      cellText(_version(run['version'])),
      cellText(_count(run['n_requests'])),
      cellText(_duration(run['solve_ms'])),
      cellText(shortfall is num ? vnDec(shortfall, 1) : '—'),
      cellText(_time(run['started_at'])),
    ];
  }

  Widget _table({
    required double width,
    required List<String> columns,
    required List<int> flex,
    required List<List<Widget>> rows,
  }) => WideTable(
    width: width,
    child: SimpleTable(columns: columns, flex: flex, rows: rows),
  );
}
