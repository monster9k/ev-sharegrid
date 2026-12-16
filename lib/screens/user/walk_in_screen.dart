import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/idempotency.dart';
import '../../data/job_poller.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class WalkInScreen extends StatefulWidget {
  const WalkInScreen({super.key, this.stationId, this.client});

  final int? stationId;
  final ApiClient? client;

  @override
  State<WalkInScreen> createState() => _WalkInScreenState();
}

class _WalkInScreenState extends State<WalkInScreen> {
  static const _queuePoll = Duration(seconds: 15);

  ApiClient get _api => widget.client ?? apiClient;
  late final _stationCode = TextEditingController(
    text: widget.stationId?.toString() ?? '',
  );
  List<Map<String, dynamic>> _vehicles = const [];
  Map<String, dynamic>? _vehicle;
  int _hours = 2;
  late DateTime _departure = _departureIn(_hours);
  double _socNow = 30;
  double _socTarget = 80;
  bool _submitting = false;
  String? _error;

  String? _idempotencyKey;
  String? _keyedPayload;

  int? _requestId;
  int? _jobId;
  Map<String, dynamic>? _walkIn;
  bool _scheduleReady = false;
  String? _notice;
  JobPoller? _poller;
  Timer? _queueTimer;

  @override
  void initState() {
    super.initState();
    final raw = _api.currentUser?['vehicles'];
    _vehicles = raw is List
        ? raw.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const [];
    _vehicle =
        _vehicles.where((v) => v['is_default'] == true).firstOrNull ??
        _vehicles.firstOrNull;
    _socTarget =
        (_vehicle?['default_soc_target'] as num?)?.toDouble() ?? _socTarget;
  }

  @override
  void dispose() {
    _poller?.cancel();
    _queueTimer?.cancel();
    _stationCode.dispose();
    super.dispose();
  }

  static DateTime _departureIn(int hours) =>
      DateTime.now().add(Duration(hours: hours));

  String _keyFor(String payload) {
    if (_idempotencyKey == null || _keyedPayload != payload) {
      _idempotencyKey = newIdempotencyKey('walkin');
      _keyedPayload = payload;
    }
    return _idempotencyKey!;
  }

  static String _message(Object error) => describeError(error);

  Future<void> _submit() async {
    final l10n = context.l10n;
    final stationId = int.tryParse(_stationCode.text.trim());
    final userId = (_api.currentUser?['user_id'] as num?)?.toInt();
    final vehicleId = (_vehicle?['vehicle_id'] as num?)?.toInt();
    if (stationId == null) {
      setState(() => _error = l10n.walkInErrStationCode);
      return;
    }
    if (userId == null || vehicleId == null) {
      setState(() => _error = l10n.walkInErrSignInVehicle);
      return;
    }
    if (_departure.isBefore(DateTime.now().add(const Duration(minutes: 15)))) {
      _departure = _departureIn(_hours);
    }
    final departure = formatVietnamIso(_departure);
    final key = _keyFor(
      jsonEncode([
        userId,
        vehicleId,
        stationId,
        departure,
        _socNow,
        _socTarget,
      ]),
    );
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await _api.submitWalkIn(
        userId: userId,
        vehicleId: vehicleId,
        stationId: stationId,
        departureTime: departure,
        socNow: _socNow,
        socTarget: _socTarget,
        idempotencyKey: key,
      );
      final requestId = (result['request_id'] as num?)?.toInt();
      final jobId = (result['job_id'] as num?)?.toInt();
      if (requestId == null || jobId == null) {
        throw FormatException(currentL10n.walkInErrMissingIds);
      }
      if (!mounted) return;
      setState(() {
        _requestId = requestId;
        _jobId = jobId;
        _walkIn = _asMap(result['walk_in']);
        _scheduleReady = false;
        _notice = null;
      });
      _follow(requestId, jobId);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  static Map<String, dynamic>? _asMap(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : null;

  void _follow(int requestId, int jobId) {
    _poller?.cancel();
    _poller = JobPoller(
      api: _api,
      jobId: jobId,
      onCompleted: (_) {
        if (mounted) setState(() => _scheduleReady = true);
      },
      onStopped: (reason, message) {
        if (!mounted || reason == JobStop.timedOut) return;
        setState(() => _notice = message ?? context.l10n.walkInSchedulerFailed);
      },
      onProgress: (_, notice) {
        if (mounted) setState(() => _notice = notice);
      },
    )..start();
    _queueTimer?.cancel();
    _queueTimer = Timer.periodic(_queuePoll, (_) => _refreshQueue(requestId));
  }

  Future<void> _refreshQueue(int requestId) async {
    try {
      final result = await _api.getWalkIn(requestId);
      if (!mounted || _requestId != requestId) return;
      final walkIn = _asMap(result['walk_in']);
      setState(() => _walkIn = walkIn);
      if (walkIn?['state'] == 'EXPIRED') _queueTimer?.cancel();
    } catch (error) {
      if (mounted) setState(() => _notice = _message(error));
    }
  }

  Future<void> _act(Future<Map<String, dynamic>> Function(int) action) async {
    final requestId = _requestId;
    if (requestId == null) return;
    setState(() => _error = null);
    try {
      await action(requestId);
      await _refreshQueue(requestId);
    } catch (error) {
      if (mounted) setState(() => _error = _message(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return UserScaffold(
      tab: UserTab.map,
      showSimulationTag: false,
      actionBar: _requestId == null
          ? GlassActionBar(
              children: [
                Expanded(
                  child: AppButton(
                    label: _submitting
                        ? l10n.loginSubmitting
                        : l10n.walkInJoinQueue,
                    radius: 999,
                    onPressed: _submitting || _vehicles.isEmpty
                        ? null
                        : _submit,
                  ),
                ),
              ],
            )
          : null,
      children: [
        MobileHeader(
          title: l10n.walkInTitle,
          onBack: () => context.go(
            widget.stationId == null ? '/map' : '/station/${widget.stationId}',
          ),
        ),
        if (_error != null) ErrorBanner(_error!),
        if (_requestId == null) ..._form(l10n) else ..._queue(l10n),
      ],
    );
  }

  List<Widget> _form(AppLocalizations l10n) => [
    MutedText(l10n.walkInIntro),
    TextFormField(
      controller: _stationCode,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: l10n.walkInStationCodeLabel),
    ),
    if (_vehicles.isEmpty)
      MutedText(l10n.walkInNoVehicles)
    else
      DropdownButtonFormField<int>(
        initialValue: (_vehicle?['vehicle_id'] as num?)?.toInt(),
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.walkInVehicleLabel),
        items: [
          for (final vehicle in _vehicles)
            DropdownMenuItem(
              value: (vehicle['vehicle_id'] as num).toInt(),
              child: Text(
                '${vehicle['nickname'] ?? vehicle['model_name']} · '
                '${vehicle['plate_number'] ?? ''}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (id) => setState(
          () => _vehicle = _vehicles.firstWhere((v) => v['vehicle_id'] == id),
        ),
      ),
    BoldText(l10n.walkInLeaveAfter),
    Wrap(
      spacing: 8,
      children: [
        for (final hours in const [1, 2, 3, 4])
          ChoiceChip(
            label: Text(l10n.walkInHoursChip(hours)),
            selected: _hours == hours,
            onSelected: (_) => setState(() {
              _hours = hours;
              _departure = _departureIn(hours);
            }),
          ),
      ],
    ),
    MutedText(l10n.walkInLeaveApprox(formatVietnamTime(_departure))),
    BoldText(l10n.walkInCurrentSoc(_socNow.round())),
    Slider(
      value: _socNow,
      max: 95,
      divisions: 19,
      onChanged: (value) => setState(() {
        _socNow = value;
        if (_socTarget <= value) _socTarget = min(100, value + 5);
      }),
    ),
    BoldText(l10n.walkInTargetSoc(_socTarget.round())),
    Slider(
      value: _socTarget,
      min: 5,
      max: 100,
      divisions: 19,
      onChanged: (value) => setState(() {
        _socTarget = value;
        if (_socNow >= value) _socNow = max(0, value - 5);
      }),
    ),
  ];

  List<Widget> _queue(AppLocalizations l10n) {
    final walkIn = _walkIn ?? const <String, dynamic>{};
    final state = walkIn['state'];
    final eta = DateTime.tryParse('${walkIn['eta']}');
    final holdUntil = DateTime.tryParse('${walkIn['hold_expires_at']}');
    final port = walkIn['port_code'] ?? '#${walkIn['held_port_id']}';
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MutedText(
              l10n.walkInRequestHeader(
                _requestId ?? '—',
                walkIn['station_id'] ?? '—',
              ),
            ),
            const Gap(8),
            ...switch (state) {
              'WAITING' => [
                BoldText(
                  l10n.walkInQueuePosition(
                    walkIn['position'] ?? '?',
                    walkIn['queue_length'] ?? '?',
                  ),
                ),
                MutedText(
                  eta == null
                      ? l10n.walkInEtaUnavailable
                      : l10n.walkInEtaApprox(formatVietnamTime(eta)),
                ),
                MutedText(l10n.walkInEtaDisclaimer, size: 12),
              ],
              'HELD' => [
                BoldText(
                  l10n.walkInPortHeld(
                    port,
                    holdUntil == null ? '?' : formatVietnamTime(holdUntil),
                  ),
                ),
                MutedText(l10n.walkInHoldWarning(walkIn['hold_minutes'] ?? 15)),
              ],
              'SEATED' => [BoldText(l10n.walkInPortSeated(port))],
              'EXPIRED' => [
                BoldText(l10n.walkInHoldExpiredTitle),
                MutedText(l10n.walkInHoldExpiredBody),
              ],
              _ => [
                MutedText(
                  l10n.walkInQueueState(state ?? l10n.walkInStateUnknown),
                ),
              ],
            },
          ],
        ),
      ),
      if (_notice != null) MutedText(_notice!, size: 12, color: AppColors.red),
      if (_scheduleReady)
        AppButton(
          label: l10n.notificationsViewSchedule,
          onPressed: () => context.go(
            '/schedule',
            extra: {'request_id': _requestId, 'job_id': _jobId},
          ),
        )
      else
        MutedText(l10n.walkInSchedulingCluster, size: 12),
      if (state == 'HELD')
        AppButton(
          label: l10n.walkInCheckIn,
          kind: AppButtonKind.outline,
          onPressed: () => _act(_api.checkinRequest),
        ),
      if (state == 'WAITING' || state == 'HELD')
        TextButton(
          onPressed: () => _act(_api.cancelRequest),
          child: Text(l10n.walkInLeaveQueue),
        ),
      if (state == 'EXPIRED')
        TextButton(
          onPressed: () => setState(() {
            _queueTimer?.cancel();
            _poller?.cancel();
            _requestId = null;
            _jobId = null;
            _walkIn = null;
            _idempotencyKey = null;
          }),
          child: Text(l10n.walkInRejoinQueue),
        ),
    ];
  }
}
