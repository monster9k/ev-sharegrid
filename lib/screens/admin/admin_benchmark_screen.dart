import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/api.dart';
import '../../data/benchmark.dart';
import '../../data/charging_time.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

/// Algorithms accepted by `POST /admin/benchmark/run` (`ai_engine.schemas`).
const benchmarkAlgorithms = [
  'MILP_MPC',
  'LP_MPC',
  'MASTER_LP',
  'LLF',
  'FCFS',
  'EDF',
  'EQUAL_SHARE',
  'ASAP',
];

const _page20Key = 'page20';

String get milpMpcLimitNote => currentL10n.adminBenchMilpLimitNote;
const _page20Asset = 'ai_engine/samples/page20_input.json';

/// A5 – Benchmark Lab: chọn kịch bản + thuật toán, chạy, xem lịch sử đo.
class AdminBenchmarkScreen extends StatefulWidget {
  const AdminBenchmarkScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<AdminBenchmarkScreen> createState() => _AdminBenchmarkScreenState();
}

class _AdminBenchmarkScreenState extends State<AdminBenchmarkScreen> {
  ApiClient get _api => widget.client ?? apiClient;

  // History table.
  bool _loading = false;
  String? _error;
  String? _source;
  List<BenchmarkPoint> _points = const [];
  int? _historyScenarioId;
  int _historyToken = 0;

  // Scenario and algorithm picker.
  List<BenchmarkScenario> _scenarios = const [];
  List<String> _available = benchmarkAlgorithms;
  bool _algorithmsFromAi = false;
  String? _scenarioError;
  String? _selectedKey;
  final Set<String> _algorithms = {'MASTER_LP', 'LLF'};
  int _repeats = 1;

  // Latest run.
  bool _running = false;
  String? _progress;
  Map<String, dynamic>? _latestRun;
  String? _runError;
  int? _runMs;

  @override
  void initState() {
    super.initState();
    _loadScenarios();
    _load();
  }

  static String _key(BenchmarkScenario scenario) => scenario.id != null
      ? 'id:${scenario.id}'
      : 'ai:${scenario.aiScenarioId ?? scenario.name}';

  /// The page 20 snapshot is offered until a run has registered it.
  bool get _offerPage20 =>
      !_scenarios.any((s) => s.name.startsWith("Snapshot '$_page20Key'"));

  BenchmarkScenario? get _selected {
    for (final scenario in _scenarios) {
      if (_key(scenario) == _selectedKey) return scenario;
    }
    return null;
  }

  bool get _page20Selected => _selectedKey == _page20Key && _offerPage20;

  bool get _canRun =>
      !_running &&
      _algorithms.isNotEmpty &&
      (_page20Selected || (_selected?.runnable ?? false));

  Future<void> _loadScenarios() async {
    setState(() => _scenarioError = null);
    try {
      final body = await _api.getBenchmarkScenarios();
      final scenarios = [
        for (final row in portalRows(body['data'])) BenchmarkScenario(row),
      ];
      final reported = [
        for (final name in (body['algorithms'] as List?) ?? const [])
          if (benchmarkAlgorithms.contains(name)) name as String,
      ];
      if (!mounted) return;
      setState(() {
        _scenarios = scenarios;
        if (reported.isNotEmpty) {
          _available = [
            for (final name in benchmarkAlgorithms)
              if (reported.contains(name)) name,
          ];
          _algorithms.retainWhere(_available.contains);
        }
        _algorithmsFromAi = body['algorithms_source'] == 'AI_ENGINE';
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _scenarioError = switch (error) {
          ApiException() => error.userMessage,
          TimeoutException() => currentL10n.adminBenchErrScenariosTimeout,
          _ => currentL10n.adminBenchErrScenariosLoad,
        },
      );
    }
  }

  Future<void> _load() async {
    final token = ++_historyToken;
    final scenarioId = _historyScenarioId;
    setState(() {
      _loading = true;
      _error = null;
      _source = null;
      _points = const [];
    });
    try {
      final response = await _api.getBenchmark(scenarioId: scenarioId);
      final points = BenchmarkPoint.parse(response);
      if (!mounted || token != _historyToken) return;
      setState(() {
        _source = response['source']?.toString();
        _points = points;
      });
    } catch (error) {
      if (!mounted || token != _historyToken) return;
      setState(() => _error = _describeError(error));
    } finally {
      if (mounted && token == _historyToken) setState(() => _loading = false);
    }
  }

  void _select(String key, {int? historyScenarioId}) {
    setState(() {
      _selectedKey = key;
      _historyScenarioId = historyScenarioId;
    });
    _load();
  }

  void _showAllHistory() {
    setState(() => _historyScenarioId = null);
    _load();
  }

  Future<void> _run() async {
    if (!_canRun) return;
    final selected = _selected;
    final algorithms = [
      for (final name in _available)
        if (_algorithms.contains(name)) name,
    ];
    final watch = Stopwatch()..start();
    setState(() {
      _running = true;
      _latestRun = null;
      _runError = null;
    });
    try {
      final Map<String, dynamic> result;
      if (_page20Selected) {
        final json = await rootBundle.loadString(_page20Asset);
        result = await _api.runBenchmark(
          scenarioId: _page20Key,
          algorithms: algorithms,
          repeats: _repeats,
          snapshot: jsonDecode(json) as Map<String, dynamic>,
        );
      } else if (selected!.runsPerAlgorithm) {
        final summary = <Object?>[];
        final saved = <Object?>[];
        Map<String, dynamic> last = const {};
        for (var i = 0; i < algorithms.length; i++) {
          if (mounted) {
            setState(
              () => _progress = currentL10n.adminBenchRunningProgress(
                algorithms[i],
                '${i + 1}',
                '${algorithms.length}',
                vnInt(selected.activeRequests ?? 0),
              ),
            );
          }
          last = await _api.runBenchmark(
            scenarioId: selected.runKey!,
            algorithms: [algorithms[i]],
            repeats: _repeats,
          );
          summary.addAll((last['summary'] as List?) ?? const []);
          saved.addAll((last['results'] as List?) ?? const []);
        }
        result = {...last, 'summary': summary, 'results': saved};
      } else {
        result = await _api.runBenchmark(
          scenarioId: selected.runKey!,
          algorithms: algorithms,
          repeats: _repeats,
        );
      }
      if (!mounted) return;
      final scenarioId = result['scenario_id'];
      setState(() {
        _latestRun = result;
        _runMs = watch.elapsedMilliseconds;
        if (scenarioId is int) {
          _historyScenarioId = scenarioId;
          _selectedKey = 'id:$scenarioId';
        }
      });
      await Future.wait([_loadScenarios(), _load()]);
      // An unregistered scenario keeps its key until the list shows its id.
      if (mounted && _selected == null && selected != null) {
        setState(() => _selectedKey = _key(selected));
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _runError = switch (error) {
            TimeoutException() => currentL10n.adminBenchErrRunTimeout,
            ApiException() => error.userMessage,
            _ => currentL10n.adminBenchErrRunFailed,
          },
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _progress = null;
        });
      }
    }
  }

  String _describeError(Object error) {
    final l10n = currentL10n;
    return switch (error) {
      FormatException(:final message) => l10n.adminBenchErrReportFormat(
        message,
      ),
      TimeoutException() => l10n.adminBenchErrReportTimeout,
      ApiException(statusCode: 401) => l10n.adminBenchErrUnauthorized,
      ApiException(statusCode: 403) => l10n.adminBenchErrForbidden,
      ApiException(statusCode: 404) => l10n.adminBenchErrNotFound,
      ApiException() => l10n.adminBenchErrServer(error.userMessage),
      _ => l10n.adminBenchErrConnect,
    };
  }

  String _number(double? value) => vnNum(value);
  String _integer(int? value) => value == null ? '—' : vnInt(value);

  static String _duration(num? ms) => switch (ms) {
    null => '—',
    >= 1000 => '${vnDec(ms / 1000, 2)} s',
    _ => '${vnDec(ms, 1)} ms',
  };

  static String _measuredAt(DateTime instant) =>
      '${formatChargingDate(vietnamWallTime(instant))} '
      '${formatVietnamTime(instant)}';

  String _tariff(AppLocalizations l10n, String? value) {
    if (value == null) return '—';
    if (value == 'TOU') return l10n.adminBenchTariffTouEvnExact;
    if (value == 'FLAT') return l10n.adminBenchTariffFlatExact;
    final prices = RegExp(
      r'\d+',
    ).allMatches(value).map((match) => vnInt(int.parse(match[0]!))).join(' / ');
    if (prices.isEmpty) return value;
    if (value.startsWith('fixed_')) {
      return l10n.adminBenchTariffFixed(prices);
    }
    if (value == 'evn_tou_1620_2700_4212_vnd_kwh') {
      return l10n.adminBenchTariffTouEvn(prices);
    }
    return l10n.adminBenchTariffTouAssumed(prices);
  }

  String _status(BenchmarkMetrics metrics) =>
      [metrics.status ?? '—', ?metrics.fallbackReason].join('\n');

  String _sourceLabel(AppLocalizations l10n) => switch (_source) {
    'benchmark_result' => l10n.adminBenchSourceDb,
    'benchmark_real.json' => l10n.adminBenchSourceFile,
    final other => l10n.adminBenchSourceOther('$other'),
  };

  String _provenance(AppLocalizations l10n, BenchmarkPoint point) => [
    '${point.isSimulated ? l10n.commonSimTag : l10n.adminBenchMeasuredReal} · '
        '${point.codeVersion ?? l10n.adminBenchCodeVersionMissing}',
    if (point.measuredAt case final at?) _measuredAt(at),
  ].join('\n');

  Widget _actual(AppLocalizations l10n, BenchmarkPoint point) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      cellText(
        point.actualAlgorithms.isEmpty
            ? '—'
            : point.actualAlgorithms.join(' + '),
      ),
      for (final cluster in point.clusters)
        cellText(
          l10n.adminBenchClusterItem(
            cluster.id,
            cluster.actualAlgorithm ?? '—',
            _status(cluster.metrics).replaceAll('\n', ' · '),
          ),
          size: 11,
        ),
    ],
  );

  Widget _scenarioTile({
    required AppLocalizations l10n,
    required String key,
    required String title,
    required String details,
    required bool runnable,
    int? historyScenarioId,
  }) {
    final selected = key == _selectedKey;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _running
          ? null
          : () => _select(key, historyScenarioId: historyScenarioId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: runnable ? AppColors.blue : AppColors.muted,
            ),
            const Gap(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BoldText(
                    title,
                    size: 14,
                    color: runnable ? AppColors.ink : AppColors.muted,
                  ),
                  MutedText(details, size: 12),
                ],
              ),
            ),
            const Gap(8),
            runnable
                ? Pill.sky(l10n.adminBenchRunnableBadge)
                : Pill.neutral(l10n.adminBenchNotRunnableBadge),
          ],
        ),
      ),
    );
  }

  String _scenarioDetails(AppLocalizations l10n, BenchmarkScenario scenario) =>
      [
        scenario.isSimulated ? l10n.commonSimTag : l10n.adminBenchRealDataTag,
        if (scenario.id != null)
          l10n.adminBenchScenarioId('${scenario.id}')
        else
          l10n.adminBenchNotInDb,
        if (scenario.activeRequests case final n?) '${vnInt(n)} request',
        if (scenario.seed case final seed?) 'seed $seed',
        l10n.adminBenchSavedRuns('${scenario.resultCount}'),
      ].join(' · ');

  Widget _scenarioCard(AppLocalizations l10n) => WebCard(
    title: l10n.adminBenchScenarioCardTitle,
    children: [
      if (_scenarioError != null) InfoNote(_scenarioError!, warn: true),
      for (final scenario in _scenarios)
        _scenarioTile(
          l10n: l10n,
          key: _key(scenario),
          title: scenario.name,
          details: _scenarioDetails(l10n, scenario),
          runnable: scenario.runnable,
          historyScenarioId: scenario.id,
        ),
      if (_offerPage20)
        _scenarioTile(
          l10n: l10n,
          key: _page20Key,
          title: l10n.adminBenchPage20Title,
          details: l10n.adminBenchPage20Details,
          runnable: true,
        ),
      if (_selected case final scenario? when !scenario.runnable)
        InfoNote(l10n.adminBenchNotRunnableNote, warn: true),
    ],
  );

  Widget _algorithmCard(AppLocalizations l10n) => WebCard(
    title: l10n.adminSolverColAlgorithm,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final name in _available)
            FilterChipX(
              name,
              selected: _algorithms.contains(name),
              onTap: _running
                  ? null
                  : () => setState(
                      () => _algorithms.contains(name)
                          ? _algorithms.remove(name)
                          : _algorithms.add(name),
                    ),
            ),
        ],
      ),
      Row(
        children: [
          MutedText(l10n.adminBenchRepeatsLabel, size: 13),
          const Gap(10),
          DropdownButton<int>(
            value: _repeats,
            items: [
              for (var n = 1; n <= 5; n++)
                DropdownMenuItem(value: n, child: Text('$n')),
            ],
            onChanged: _running
                ? null
                : (value) => setState(() => _repeats = value ?? 1),
          ),
        ],
      ),
      if (_algorithms.contains('MILP_MPC'))
        InfoNote(l10n.adminBenchMilpLimitNote),
      if (!_algorithmsFromAi && _scenarios.isNotEmpty)
        InfoNote(l10n.adminBenchAlgosFallbackNote, warn: true),
      if (_selected case final scenario? when scenario.runsPerAlgorithm)
        InfoNote(l10n.adminBenchLargeScenarioNote),
      if (_algorithms.isEmpty)
        InfoNote(l10n.adminBenchPickAtLeastOne, warn: true),
      Align(
        alignment: Alignment.centerLeft,
        child: WebBtn(
          _running ? l10n.adminBenchRunningBtn : l10n.adminBenchRunBtn,
          primary: true,
          icon: Icons.play_arrow_rounded,
          onTap: _canRun ? _run : null,
        ),
      ),
    ],
  );

  Widget _latestRunCard(AppLocalizations l10n, Map<String, dynamic> run) {
    final notImplemented = (run['not_implemented'] as List?) ?? const [];
    return WebCard(
      title: l10n.adminBenchLatestRunTitle('${run['scenario_name'] ?? '—'}'),
      trailing: Pill.warning(
        run['is_simulated'] == false
            ? l10n.adminBenchMeasuredReal
            : l10n.commonSimTag,
      ),
      children: [
        MutedText(
          l10n.adminBenchLatestRunMeta(
            '${run['code_version'] ?? '—'}',
            '${run['seed'] ?? '—'}',
            '${run['repeats'] ?? '—'}',
            _duration(_runMs),
          ),
          size: 12,
        ),
        if (notImplemented.isNotEmpty)
          InfoNote(
            l10n.adminBenchNotImplemented(notImplemented.join(', ')),
            warn: true,
          ),
        for (final item in portalRows(run['summary']))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: BoldText('${item['algorithm']} · ${item['status']}'),
            subtitle: MutedText(
              l10n.adminBenchLatestItemSub(
                (item['actual_algorithms'] as List?)?.join(', ') ?? '—',
                _duration(item['solve_ms_mean'] as num?),
              ),
            ),
            trailing: MutedText(switch ((item['kpi']
                as Map?)?['total_cost_vnd']) {
              final num cost => formatVnd(cost.round()),
              _ => '—',
            }),
          ),
      ],
    );
  }

  String _historyTitle(AppLocalizations l10n) {
    final id = _historyScenarioId;
    if (id == null) return l10n.adminBenchHistoryTitleAll('${_points.length}');
    return l10n.adminBenchHistoryTitleScenario('${_points.length}', '$id');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/benchmark',
      eyebrow: l10n.adminBenchEyebrow,
      title: l10n.adminBenchTitle,
      simulationLabel: l10n.adminBenchSimLabel,
      actions: [
        if (_source != null) Pill.neutral(_sourceLabel(l10n)),
        WebBtn(
          _loading ? l10n.adminBenchLoadingBtn : l10n.adminSolverReload,
          primary: true,
          icon: Icons.refresh_rounded,
          onTap: _loading ? null : _load,
        ),
      ],
      children: [
        _scenarioCard(l10n),
        _algorithmCard(l10n),
        if (_running) const LinearProgressIndicator(),
        if (_progress case final progress?) MutedText(progress, size: 13),
        if (_runError != null) InfoNote(_runError!, warn: true),
        if (_latestRun case final run?) _latestRunCard(l10n, run),
        if (_loading) const LinearProgressIndicator(minHeight: 3),
        if (_error != null)
          WebCard(
            children: [
              InfoNote(_error!, warn: true),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.adminBenchRetryLoad),
                ),
              ),
            ],
          ),
        if (!_loading && _error == null && _points.isEmpty)
          WebCard(children: [InfoNote(l10n.adminBenchEmptyData, warn: true)]),
        if (_source == 'benchmark_real.json' && _points.isNotEmpty)
          InfoNote(l10n.adminBenchFileSourceNote, warn: true),
        if (_points.isNotEmpty)
          WebCard(
            title: _historyTitle(l10n),
            trailing: _historyScenarioId == null
                ? null
                : TextButton(
                    onPressed: _loading ? null : _showAllHistory,
                    child: Text(l10n.adminBenchShowAllScenarios),
                  ),
            children: [
              WideTable(
                width: 1710,
                child: SizedBox(
                  width: 1710,
                  child: SimpleTable(
                    columns: [
                      l10n.adminBenchColScenario,
                      l10n.adminBenchColTariff,
                      l10n.adminBenchColReqAlgo,
                      l10n.adminBenchColActualAlgo,
                      l10n.adminBenchColOnTime,
                      l10n.adminSolverColShortfall,
                      l10n.adminBenchColCost,
                      l10n.adminBenchColPeak,
                      l10n.adminBenchColCapViol,
                      'solve_ms',
                      l10n.adminBenchColStatusReason,
                      l10n.adminBenchColProvenance,
                    ],
                    flex: const [10, 13, 10, 18, 7, 8, 10, 6, 5, 9, 10, 12],
                    rows: [
                      for (final point in _points)
                        [
                          cellText(
                            [
                              ?point.scenarioName,
                              point.llfThroughput
                                  ? l10n.adminBenchLlfThroughput(
                                      point.milestone,
                                    )
                                  : point.milestone,
                            ].join('\n'),
                          ),
                          cellText(_tariff(l10n, point.tariff)),
                          cellText(
                            point.variant == null || point.variant == 'DEFAULT'
                                ? point.requestedAlgorithm
                                : '${point.requestedAlgorithm}\n${point.variant}',
                            bold: true,
                          ),
                          _actual(l10n, point),
                          cellText(
                            point.metrics.onTimeRate == null
                                ? '—'
                                : '${vnNum(point.metrics.onTimeRate! * 100, maxDigits: 1)}%',
                          ),
                          cellText(_number(point.metrics.shortfallKwh)),
                          cellText(
                            point.metrics.costVnd == null
                                ? '—'
                                : vnInt(point.metrics.costVnd!),
                          ),
                          cellText(_number(point.metrics.peakKw)),
                          cellText(_integer(point.metrics.capViolations)),
                          cellText(_duration(point.metrics.solveMs)),
                          cellText(_status(point.metrics)),
                          cellText(_provenance(l10n, point), size: 12),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
