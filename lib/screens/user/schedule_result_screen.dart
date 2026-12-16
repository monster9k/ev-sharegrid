import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/labels.dart';
import '../../data/models.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class ScheduleResultScreen extends StatefulWidget {
  const ScheduleResultScreen({
    super.key,
    this.bookingResult,
    this.requestId,
    this.client,
  });

  final Map<String, dynamic>? bookingResult;
  final int? requestId;
  final ApiClient? client;

  @override
  State<ScheduleResultScreen> createState() => _ScheduleResultScreenState();
}

class _ScheduleResultScreenState extends State<ScheduleResultScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  Map<String, dynamic>? _schedule;
  bool _loading = false;
  bool _working = false;
  String? _error;
  String? _actionError;
  String? _confirmedStatus;
  Map<String, dynamic> _commitment = const {};
  int? _latestRequestId;

  int? get _requestId {
    final value = widget.bookingResult?['request_id'];
    return widget.requestId ??
        (value is num
            ? value.toInt()
            : int.tryParse(value?.toString() ?? '')) ??
        _api.lastRequestId ??
        _latestRequestId;
  }

  @override
  void initState() {
    super.initState();
    if (_requestId case final id?) {
      _loadSchedule(id);
    } else if (_api.role == 'USER') {
      _loadLatest();
    }
  }

  Future<void> _loadLatest() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final latest = (await _api.getMyRequests(limit: 1)).firstOrNull;
      if (!mounted) return;
      final id = (latest?['request_id'] as num?)?.toInt();
      setState(() => _latestRequestId = id);
      if (id != null) await _loadSchedule(id);
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadSchedule(int requestId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final schedule = await _api.getRequestSchedule(requestId);
      if (mounted) {
        setState(() {
          _schedule = schedule;
          _confirmedStatus = null;
          _commitment = const {};
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _errorMessage(Object error) =>
      describeError(error, fallback: currentL10n.resultLoadErrorFallback);

  Map<String, dynamic> get _data {
    final root = _schedule ?? const <String, dynamic>{};
    final nested = root['data'];
    return nested is Map ? Map<String, dynamic>.from(nested) : root;
  }

  Map<String, dynamic> get _summary {
    final root = _data;
    final summary = root['summary'] ?? root['request_result'];
    final result =
        widget.bookingResult ??
        (_requestId == _api.lastRequestId ? _api.lastBooking : null) ??
        const <String, dynamic>{};
    return {
      ...result,
      if (summary is Map) ...Map<String, dynamic>.from(summary),
      ...root,
      ..._commitment,
    };
  }

  List<Map<String, dynamic>> get _slotRows {
    final root = _data;
    final raw = root['slots'] ?? root['schedules'] ?? root['schedule'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(Map<String, dynamic>.from).toList()
      ..sort((a, b) => _slotTime(a).compareTo(_slotTime(b)));
  }

  DateTime _slotTime(Map<String, dynamic> slot) =>
      DateTime.tryParse(
        (slot['slot_start'] ?? slot['start_time'] ?? slot['start'])
                ?.toString() ??
            '',
      ) ??
      DateTime.fromMillisecondsSinceEpoch(0);

  double _power(Map<String, dynamic> slot) =>
      ((slot['power_kw'] ?? slot['allocated_kw'] ?? slot['kw']) as num?)
          ?.toDouble() ??
      0;

  static double _vietnamHour(DateTime instant) {
    final wall = vietnamWallTime(instant);
    return wall.hour + wall.minute / 60.0;
  }

  DateTime? get _arrivalTime =>
      DateTime.tryParse(_summary['arrival_time']?.toString() ?? '');

  DateTime? get _departureTime =>
      DateTime.tryParse(_summary['departure_time']?.toString() ?? '');

  DateTime? get _chargeStart {
    final explicit = DateTime.tryParse(
      (_summary['charge_start'] ?? _summary['charge_window_start'])
              ?.toString() ??
          '',
    );
    if (explicit != null) return explicit;
    if (_slotRows.isEmpty) return null;
    return _slotTime(_slotRows.first);
  }

  DateTime? get _chargeEnd {
    final explicit = DateTime.tryParse(
      (_summary['charge_end'] ?? _summary['charge_window_end'])?.toString() ??
          '',
    );
    if (explicit != null) return explicit;
    if (_slotRows.isEmpty) return null;
    return _slotTime(_slotRows.last).add(const Duration(minutes: 15));
  }

  DateTime? get _axisOrigin {
    final arrival = _arrivalTime;
    final firstSlot = _slotRows.isEmpty ? null : _slotTime(_slotRows.first);
    if (arrival != null && firstSlot != null) {
      return arrival.isBefore(firstSlot) ? arrival : firstSlot;
    }
    return arrival ?? firstSlot;
  }

  double _hourRelative(DateTime instant) {
    final origin = _axisOrigin;
    if (origin == null) return _vietnamHour(instant);
    return _vietnamHour(origin) + instant.difference(origin).inMinutes / 60.0;
  }

  List<ScheduleSlot> get _chartSlots {
    final rows = _slotRows;
    if (rows.isEmpty) return const [];
    return [
      for (final row in rows)
        ScheduleSlot(_hourRelative(_slotTime(row)), _power(row)),
    ];
  }

  List<TariffWindow> get _tariffBands {
    final rows = _slotRows;
    final chart = _chartSlots;
    final bands = <TariffWindow>[];
    for (var i = 0; i < rows.length; i++) {
      final band = _band(rows[i]['tariff_tier']?.toString());
      if (band == null) continue;
      final start = chart[i].start;
      final price = (rows[i]['unit_price_vnd'] as num?)?.round() ?? 0;
      final last = bands.lastOrNull;
      if (last != null &&
          last.band == band &&
          (last.end - start).abs() < 0.01) {
        bands[bands.length - 1] = TariffWindow(
          last.start,
          start + 0.25,
          band,
          last.price,
        );
      } else {
        bands.add(TariffWindow(start, start + 0.25, band, price));
      }
    }
    return bands;
  }

  static TariffBand? _band(String? tier) => switch (tier?.toUpperCase()) {
    'OFF_PEAK' => TariffBand.offPeak,
    'NORMAL' => TariffBand.normal,
    'PEAK' => TariffBand.peak,
    _ => null,
  };

  double get _chartStart {
    final origin = _axisOrigin;
    return origin == null ? 0 : _vietnamHour(origin);
  }

  double get _chartEnd {
    final origin = _axisOrigin;
    if (origin == null) return 24;
    final dep = _departureTime;
    final endSlot = _chargeEnd;
    DateTime maxDt = origin.add(const Duration(minutes: 60));
    if (dep != null && dep.isAfter(maxDt)) maxDt = dep;
    if (endSlot != null && endSlot.isAfter(maxDt)) maxDt = endSlot;
    return _hourRelative(maxDt);
  }

  int? get _version {
    int? best = (_data['version'] as num?)?.toInt();
    for (final slot in _slotRows) {
      final value = (slot['version'] as num?)?.toInt();
      if (value != null && (best == null || value > best)) best = value;
    }
    return best;
  }

  double get _maxPower => _slotRows.fold<double>(
    1,
    (maxPower, slot) => _power(slot) > maxPower ? _power(slot) : maxPower,
  );

  List<Map<String, dynamic>> get _priceBreakdown {
    final raw = _summary['price_breakdown'];
    if (raw is List && raw.isNotEmpty) {
      return raw.whereType<Map>().map((entry) {
        final item = Map<String, dynamic>.from(entry);
        return {
          ...item,
          'from': _formatBreakdownTime(item['from']),
          'to': _formatBreakdownTime(item['to']),
        };
      }).toList();
    }
    final rows = _slotRows;
    if (rows.isEmpty) return const [];
    final grouped = <Map<String, dynamic>>[];
    for (final slot in rows) {
      final start = _slotTime(slot);
      final end = start.add(const Duration(minutes: 15));
      final tier = slot['tariff_tier']?.toString() ?? '';
      final unitPrice = asNum(slot['unit_price_vnd']);
      final energy = (asNum(slot['energy_kwh']) ?? (_power(slot) * 0.25))
          .toDouble();
      final cost = (asNum(slot['slot_cost_vnd']) ?? 0).toDouble();
      final last = grouped.lastOrNull;
      final lastEnd = last == null
          ? null
          : DateTime.tryParse(last['_end_iso']?.toString() ?? '');
      if (last != null &&
          last['tariff_tier'] == tier &&
          last['unit_price_vnd'] == unitPrice &&
          lastEnd != null &&
          lastEnd.isAtSameMomentAs(start)) {
        last['to'] = formatVietnamTime(end);
        last['_end_iso'] = end.toIso8601String();
        last['energy_kwh'] = (last['energy_kwh'] as double) + energy;
        last['cost_vnd'] = (last['cost_vnd'] as double) + cost;
      } else {
        grouped.add({
          'from': formatVietnamTime(start),
          'to': formatVietnamTime(end),
          '_end_iso': end.toIso8601String(),
          'tariff_tier': tier.isEmpty ? null : tier,
          'unit_price_vnd': unitPrice,
          'energy_kwh': energy,
          'cost_vnd': cost,
        });
      }
    }
    return grouped;
  }

  double get _allocatedKwh {
    final explicit = asNum(_summary['allocated_kwh']);
    if (explicit != null) return explicit.toDouble();
    final needed = asNum(_summary['energy_needed_kwh']);
    final shortfall = asNum(_summary['shortfall_kwh']);
    if (needed != null && shortfall != null) {
      return math.max(0, (needed - shortfall).toDouble());
    }
    return _slotRows.fold<double>(
      0,
      (sum, slot) =>
          sum +
          ((asNum(slot['energy_kwh']) ?? (_power(slot) * 0.25)).toDouble()),
    );
  }

  Map<String, dynamic> get _reschedulePrefill => {
    for (final key in const [
      'station_id',
      'vehicle_id',
      'arrival_time',
      'departure_time',
      'soc_now',
      'soc_target',
    ])
      if (_summary[key] != null) key: _summary[key],
    if (_requestId != null) 'reschedule_request_id': _requestId,
  };

  void _openReschedule() {
    final id = _requestId;
    if (id == null) return;
    final stationId = (_summary['station_id'] as num?)?.toInt();
    context.go(
      Uri(
        path: '/booking',
        queryParameters: {
          if (stationId != null) 'stationId': '$stationId',
          'rescheduleId': '$id',
        },
      ).toString(),
      extra: _reschedulePrefill,
    );
  }

  Future<void> _confirmSchedule() async {
    final id = _requestId;
    if (id == null) return;
    setState(() {
      _working = true;
      _actionError = null;
    });
    try {
      final result = await _api.confirmRequest(id);
      if (!mounted) return;
      setState(() {
        _confirmedStatus = result['status'] as String? ?? 'CONFIRMED';
        _commitment = {
          for (final key in [
            'committed_kwh',
            'commit_until',
            'window_locked',
            'charge_window_start',
            'charge_window_end',
            'commitment_text',
          ])
            if (result[key] != null) key: result[key],
          'window_locked': true,
        };
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(currentL10n.resultConfirmedSnack)));
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _cancelSchedule() async {
    final id = _requestId;
    if (id == null) return;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resultCancelDialogTitle),
        content: Text(
          l10n.resultCancelDialogBody(requestRef(id).toLowerCase()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.resultKeepSchedule),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.resultCancelAction),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _working = true;
      _actionError = null;
    });
    try {
      await _api.cancelRequest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(currentL10n.resultCancelledSnack)));
      context.go('/sessions');
    } catch (error) {
      if (mounted) {
        setState(() => _actionError = _errorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final requestId = _requestId;
    final summary = _summary;
    final slots = _slotRows;
    final status =
        (_confirmedStatus ?? summary['status']?.toString() ?? 'PENDING')
            .toUpperCase();
    final isDone = status == 'DONE';
    final isReleased =
        status == 'CANCELLED' || status == 'NO_SHOW' || status == 'FAILED';
    final isConfirmed =
        status == 'CONFIRMED' || summary['window_locked'] == true;
    final canReschedule = status == 'SCHEDULED' || status == 'CONFIRMED';

    final solverStatus = (_data['solver_status'] ?? summary['solver_status'])
        ?.toString()
        .toUpperCase();
    final algorithm = (_data['algorithm'] ?? summary['algorithm'])?.toString();
    final solveMs = asNum(_data['solve_ms'] ?? summary['solve_ms']);
    final version = _version;
    final optionKind = summary['option_kind']?.toString() ?? 'AI_RECOMMENDED';
    final stationName =
        summary['station_name']?.toString() ??
        (summary['station_id'] != null
            ? l10n.bookingStationNumber('${summary['station_id']}')
            : l10n.homeStationFallback);
    final portCode =
        summary['port_code']?.toString() ??
        slots.firstOrNull?['port_code']?.toString() ??
        (slots.firstOrNull?['port_id'] != null
            ? 'P${slots.first['port_id']}'
            : null);

    final shortfall = asNum(summary['shortfall_kwh']);
    final expectedSoc = asNum(
      isDone ? summary['soc_end'] : summary['expected_soc'],
    );
    final breakdown = _priceBreakdown;
    final hasBreakdownCost = breakdown.any((r) => asNum(r['cost_vnd']) != null);
    final breakdownSum = breakdown.fold<double>(
      0,
      (sum, row) => sum + ((asNum(row['cost_vnd']) ?? 0).toDouble()),
    );
    final serviceFee = (asNum(summary['service_fee_vnd']) ?? 0).toDouble();
    final idleFee = (asNum(summary['idle_fee_vnd']) ?? 0).toDouble();
    final energyCost = isDone
        ? (asNum(summary['actual_cost_vnd']) ?? breakdownSum).toDouble()
        : (asNum(summary['estimated_cost_vnd']) ?? breakdownSum).toDouble();
    final comparisonEnergyCost =
        asNum(summary['energy_cost_vnd'])?.toDouble() ??
        (hasBreakdownCost ? breakdownSum : energyCost);
    final totalVnd =
        asNum(summary['total_vnd'])?.toDouble() ??
        ((breakdownSum > 0 ? breakdownSum : energyCost) + serviceFee + idleFee);
    final referenceCost = asNum(summary['reference_cost_vnd']);
    final savingsVnd = asNum(summary['savings_vnd']);
    final aiRecommendedCost = asNum(summary['ai_recommended_cost_vnd']);
    final idlePolicyMap = summary['idle_policy'] is Map
        ? Map<String, dynamic>.from(summary['idle_policy'] as Map)
        : const <String, dynamic>{};
    final graceMinutes = (asNum(idlePolicyMap['grace_minutes']) ?? 15).round();
    final idleRatePct = ((asNum(idlePolicyMap['rate']) ?? 0.30) * 100).round();
    final feePerBlock =
        asNum(idlePolicyMap['fee_per_block_vnd']) ??
        ((energyCost + serviceFee) * 0.30).round();

    final chargeStart = _chargeStart;
    final chargeEnd = _chargeEnd;
    final commitmentText =
        summary['commitment_text']?.toString() ??
        (chargeStart != null && chargeEnd != null
            ? l10n.resultCommitmentExact(
                formatVietnamTime(chargeStart),
                formatVietnamTime(chargeEnd),
                formatVietnamShortDate(chargeStart),
                stationName,
              )
            : l10n.resultCommitmentGeneric);
    final explanation = (summary['explanation'] ?? _data['explanation'])
        ?.toString();

    final graceStartHour = chargeEnd == null ? null : _hourRelative(chargeEnd);
    final graceEndHour = graceStartHour == null ? null : graceStartHour + 0.25;
    final durationMin = chargeStart != null && chargeEnd != null
        ? chargeEnd.difference(chargeStart).inMinutes
        : slots.length * 15;

    final actionBar = requestId == null || !canReschedule
        ? null
        : GlassActionBar(
            children: [
              Expanded(
                child: AppButton(
                  key: const ValueKey('reschedule-action-btn'),
                  label: l10n.resultRescheduleAction,
                  kind: AppButtonKind.outline,
                  radius: 999,
                  height: 48,
                  fontSize: 14,
                  onPressed: _working ? null : _openReschedule,
                ),
              ),
              Expanded(
                child: status == 'CONFIRMED'
                    ? AppButton(
                        key: const ValueKey('cancel-action-btn'),
                        label: _working
                            ? l10n.resultCancelling
                            : l10n.resultCancelAction,
                        kind: AppButtonKind.danger,
                        radius: 999,
                        height: 48,
                        fontSize: 14,
                        onPressed: _working ? null : _cancelSchedule,
                      )
                    : AppButton(
                        key: const ValueKey('confirm-action-btn'),
                        label: _working
                            ? l10n.resultConfirming
                            : l10n.resultConfirmAction,
                        radius: 999,
                        height: 48,
                        fontSize: 14,
                        onPressed: _working ? null : _confirmSchedule,
                      ),
              ),
            ],
          );

    return UserScaffold(
      tab: UserTab.smart,
      navWithActions: true,
      showSimulationTag: false,
      actionBar: actionBar,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(l10n.resultTitle, style: AppFonts.display(size: 24)),
            ),
            if (requestId != null) Pill.neutral(requestRef(requestId)),
          ],
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 3),
        if (_error != null) ErrorBanner(_error!),
        if (_actionError != null) ErrorBanner(_actionError!),
        if (requestId == null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BoldText(l10n.resultEmptyPrompt),
                const Gap(12),
                AppButton(
                  label: l10n.bookingTitle,
                  radius: 999,
                  height: 46,
                  onPressed: () => context.go('/booking'),
                ),
              ],
            ),
          )
        else if (isReleased)
          _ReleasedNoticeCard(status: status)
        else if (status == 'PENDING' && slots.isEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill.warning(l10n.statusRequestPending),
                const Gap(10),
                BoldText(l10n.resultPendingTitle, size: 15),
                const Gap(4),
                MutedText(l10n.resultPendingSub, size: 13),
              ],
            ),
          )
        else ...[
          if (isDone)
            AppCard(
              key: const ValueKey('schedule-status-notice'),
              color: AppColors.successBg,
              borderColor: AppColors.success.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 20,
                  ),
                  const Gap(10),
                  Expanded(
                    child: Text(
                      l10n.resultDoneBanner,
                      style: AppFonts.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ScheduleHeroCard(
            status: status,
            windowLocked: isConfirmed,
            optionKind: optionKind,
            chargeStart: chargeStart,
            chargeEnd: chargeEnd,
            arrivalTime: _arrivalTime,
            departureTime: _departureTime,
            stationName: stationName,
            portCode: portCode,
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: isConfirmed && !isDone
                ? _ConfirmedTicketCard(
                    key: const ValueKey('confirmed-ticket'),
                    requestId: requestId,
                    chargeStart: chargeStart,
                    chargeEnd: chargeEnd,
                    stationName: stationName,
                    portCode: portCode,
                    totalVnd: totalVnd,
                    commitmentText: commitmentText,
                    graceMinutes: graceMinutes,
                    idleRatePct: idleRatePct,
                    feePerBlock: feePerBlock,
                  )
                : const SizedBox.shrink(),
          ),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: isDone
                      ? l10n.resultMetricSocUnplug
                      : l10n.resultMetricSocLeave,
                  value: expectedSoc == null
                      ? '—'
                      : '${vnNum(expectedSoc, maxDigits: 1)}%',
                ),
              ),
              const Gap(8),
              Expanded(
                child: _MetricTile(
                  label: l10n.resultMetricEnergy,
                  value: '${vnNum(_allocatedKwh, maxDigits: 2)} kWh',
                ),
              ),
              const Gap(8),
              Expanded(
                child: _MetricTile(
                  label: l10n.resultMetricTotal,
                  value: formatVnd(totalVnd),
                ),
              ),
            ],
          ),
          if (shortfall != null && shortfall > 0.001)
            Container(
              key: const ValueKey('shortfall-alert'),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.redBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.red.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.red,
                    size: 20,
                  ),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      l10n.resultShortfallAlert(vnNum(shortfall, maxDigits: 2)),
                      style: AppFonts.body(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.red,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (slots.isNotEmpty)
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: BoldText(
                          isDone
                              ? l10n.resultChartDoneTitle
                              : l10n.resultChartTitle,
                          size: 15,
                        ),
                      ),
                      MutedText(
                        l10n.resultChartSlotsSummary(
                          slots.length,
                          formatDurationVi(durationMin),
                        ),
                        size: 12,
                      ),
                    ],
                  ),
                  const Gap(12),
                  SlotScheduleChart(
                    slots: _chartSlots,
                    from: _chartStart,
                    to: _chartEnd,
                    maxKw: _maxPower,
                    tariffBands: _tariffBands,
                    graceStartHour: isDone ? null : graceStartHour,
                    graceEndHour: isDone ? null : graceEndHour,
                  ),
                ],
              ),
            ),
          ScheduleCostCard(
            priceBreakdown: breakdown,
            slots: slots,
            serviceFeeVnd: serviceFee,
            idleFeeVnd: idleFee,
            totalVnd: totalVnd,
            energyCostVnd: comparisonEnergyCost,
            optionKind: optionKind,
            referenceCostVnd: referenceCost,
            savingsVnd: savingsVnd,
            aiRecommendedCostVnd: aiRecommendedCost,
          ),
          Container(
            key: const ValueKey('schedule-commitment-card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.sky100,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: AppColors.skyInk,
                    ),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        l10n.resultCommitmentTitle,
                        style: AppFonts.body(
                          size: 14,
                          weight: FontWeight.w800,
                          color: AppColors.skyInk,
                        ),
                      ),
                    ),
                    if (summary['hourly_rounding'] == true)
                      Pill(
                        l10n.bookingHourlyRoundingTitle,
                        bg: Colors.white,
                        fg: AppColors.skyInk,
                        size: 11,
                      ),
                  ],
                ),
                const Gap(8),
                Text(
                  commitmentText,
                  style: AppFonts.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.skyInk,
                    height: 1.45,
                  ),
                ),
                const Gap(6),
                Text(
                  l10n.resultIdleRuleBody(
                    '$graceMinutes',
                    '$idleRatePct',
                    formatVnd(feePerBlock),
                  ),
                  style: AppFonts.body(
                    size: 12.5,
                    color: AppColors.skyInk,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          AppCard(
            key: const ValueKey('schedule-explanation-card'),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: BoldText(l10n.resultWhyTitle, size: 14)),
                    if (solverStatus == 'FALLBACK')
                      Pill.warning(
                        'FALLBACK',
                        icon: Icons.warning_amber_rounded,
                      ),
                  ],
                ),
                const Gap(8),
                Text(
                  (explanation != null && explanation.isNotEmpty)
                      ? explanation
                      : l10n.resultWhyFallback,
                  style: AppFonts.body(
                    size: 13.5,
                    color: AppColors.body,
                    height: 1.5,
                  ),
                ),
                if (solverStatus == 'FALLBACK') ...[
                  const Gap(6),
                  MutedText(
                    l10n.resultFallbackNotice,
                    size: 12,
                    color: AppColors.warning,
                  ),
                ],
                const Gap(10),
                const Divider(height: 1, color: AppColors.divider),
                const Gap(8),
                MutedText(
                  [
                    if (solverStatus != null && solverStatus.isNotEmpty)
                      solverStatus,
                    if (algorithm != null && algorithm.isNotEmpty) algorithm,
                    if (version != null) 'v$version',
                    if (solveMs != null)
                      l10n.resultSolveSeconds(vnDec(solveMs / 1000, 1)),
                  ].join(' · '),
                  size: 11,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class ScheduleHeroCard extends StatelessWidget {
  const ScheduleHeroCard({
    super.key,
    required this.status,
    required this.windowLocked,
    required this.optionKind,
    required this.chargeStart,
    required this.chargeEnd,
    required this.arrivalTime,
    required this.departureTime,
    required this.stationName,
    required this.portCode,
  });

  final String status;
  final bool windowLocked;
  final String optionKind;
  final DateTime? chargeStart;
  final DateTime? chargeEnd;
  final DateTime? arrivalTime;
  final DateTime? departureTime;
  final String stationName;
  final String? portCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAi = optionKind.toUpperCase() == 'AI_RECOMMENDED';
    final statusBadge = switch (status) {
      'CONFIRMED' => Pill.success(
        l10n.resultConfirmedLockedBadge,
        icon: Icons.lock_rounded,
      ),
      'CHARGING' => Pill(
        l10n.statusRequestCharging,
        bg: Colors.white,
        fg: AppColors.skyInk,
        icon: Icons.bolt_rounded,
      ),
      'DONE' => Pill.success(
        l10n.statusRequestDone,
        icon: Icons.check_circle_outline_rounded,
      ),
      _ =>
        windowLocked
            ? Pill.success(
                l10n.resultConfirmedLockedBadge,
                icon: Icons.lock_rounded,
              )
            : Pill(
                l10n.resultAwaitingConfirmBadge,
                bg: Colors.white,
                fg: AppColors.skyInk,
                icon: Icons.schedule_rounded,
              ),
    };

    final timeWindowText = chargeStart != null && chargeEnd != null
        ? '${formatVietnamTime(chargeStart!)} → ${formatVietnamTime(chargeEnd!)}'
        : l10n.resultNoWindow;
    final dateText = chargeStart != null
        ? formatVietnamWeekdayDate(chargeStart!)
        : arrivalTime != null
        ? formatVietnamWeekdayDate(arrivalTime!)
        : null;

    return AnimatedContainer(
      key: const ValueKey('schedule-hero-card'),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.sky200,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.resultYourSchedule,
            style: AppFonts.body(
              size: 12,
              weight: FontWeight.w700,
              color: AppColors.skyInk,
            ),
          ),
          const Gap(8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              statusBadge,
              Pill(
                optionSourceBadge(optionKind),
                bg: Colors.white.withValues(alpha: 0.78),
                fg: AppColors.skyInk,
                icon: isAi ? AppIcons.ai : null,
              ),
            ],
          ),
          const Gap(12),
          Text(
            timeWindowText,
            style: AppFonts.display(
              size: 30,
              weight: FontWeight.w700,
              color: AppColors.skyInk,
              height: 1.1,
            ),
          ),
          const Gap(6),
          Text(
            [
              ?dateText,
              stationName,
              if (portCode != null && portCode!.isNotEmpty)
                l10n.homePortLabel(portCode!),
            ].join(' · '),
            style: AppFonts.body(
              size: 13.5,
              weight: FontWeight.w600,
              color: AppColors.skyInk,
            ),
          ),
          const Gap(12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _StampChip(
                  icon: Icons.power_rounded,
                  text: l10n.resultPlugInMilestone(
                    arrivalTime != null ? formatVietnamTime(arrivalTime!) : '—',
                  ),
                ),
                _StampChip(
                  icon: Icons.battery_charging_full_rounded,
                  text: l10n.resultFinishMilestone(
                    chargeEnd != null ? formatVietnamTime(chargeEnd!) : '—',
                  ),
                ),
                _StampChip(
                  icon: Icons.directions_car_outlined,
                  text: l10n.resultLeaveMilestone(
                    departureTime != null
                        ? formatVietnamTime(departureTime!)
                        : '—',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StampChip extends StatelessWidget {
  const _StampChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: AppColors.skyInk),
      const Gap(4),
      Text(
        text,
        style: AppFonts.body(
          size: 12,
          weight: FontWeight.w700,
          color: AppColors.skyInk,
        ),
      ),
    ],
  );
}

class _ConfirmedTicketCard extends StatelessWidget {
  const _ConfirmedTicketCard({
    super.key,
    required this.requestId,
    required this.chargeStart,
    required this.chargeEnd,
    required this.stationName,
    required this.portCode,
    required this.totalVnd,
    required this.commitmentText,
    required this.graceMinutes,
    required this.idleRatePct,
    required this.feePerBlock,
  });

  final int requestId;
  final DateTime? chargeStart;
  final DateTime? chargeEnd;
  final String stationName;
  final String? portCode;
  final num totalVnd;
  final String commitmentText;
  final int graceMinutes;
  final int idleRatePct;
  final num feePerBlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final windowLabel = chargeStart != null && chargeEnd != null
        ? '${formatVietnamTime(chargeStart!)}–${formatVietnamTime(chargeEnd!)} · ${formatVietnamWeekdayDate(chargeStart!)}'
        : '—';
    return AppCard(
      padding: const EdgeInsets.all(14),
      borderColor: AppColors.success.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.confirmation_number_outlined,
                color: AppColors.success,
                size: 18,
              ),
              const Gap(8),
              Expanded(
                child: BoldText(l10n.resultConfirmedTicketTitle, size: 14),
              ),
              Pill.success('#$requestId'),
            ],
          ),
          const Gap(10),
          _TicketRow(label: l10n.resultTicketWindow, value: windowLabel),
          _TicketRow(
            label: l10n.resultTicketStationPort,
            value:
                '$stationName${portCode != null ? ' · ${l10n.homePortLabel(portCode!)}' : ''}',
          ),
          _TicketRow(
            label: l10n.resultTotalPayment,
            value: formatVnd(totalVnd),
          ),
          const Gap(8),
          const Divider(height: 1, color: AppColors.divider),
          const Gap(8),
          Text(
            commitmentText,
            style: AppFonts.body(
              size: 12.5,
              weight: FontWeight.w600,
              color: AppColors.ink,
              height: 1.4,
            ),
          ),
          const Gap(4),
          MutedText(
            l10n.resultTicketIdleFooter(
              '$graceMinutes',
              '$idleRatePct',
              formatVnd(feePerBlock),
            ),
            size: 12,
          ),
        ],
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 112, child: MutedText(label, size: 12)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppFonts.body(
              size: 13,
              weight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    radius: 16,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MutedText(label, size: 11, maxLines: 1),
        const Gap(4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppFonts.numbers(size: 20)),
        ),
      ],
    ),
  );
}

String _formatBreakdownTime(dynamic raw) {
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) return '—';
  if (RegExp(r'^\d{2}:\d{2}$').hasMatch(text)) return text;
  final parsed = DateTime.tryParse(text);
  if (parsed != null) return formatVietnamTime(parsed);
  return text;
}

class ScheduleCostCard extends StatelessWidget {
  const ScheduleCostCard({
    super.key,
    required this.priceBreakdown,
    required this.slots,
    required this.serviceFeeVnd,
    required this.idleFeeVnd,
    required this.totalVnd,
    this.energyCostVnd,
    this.optionKind,
    this.referenceCostVnd,
    this.savingsVnd,
    this.aiRecommendedCostVnd,
  });

  final List<Map<String, dynamic>> priceBreakdown;
  final List<Map<String, dynamic>> slots;
  final num serviceFeeVnd;
  final num idleFeeVnd;
  final num totalVnd;
  final num? energyCostVnd;
  final String? optionKind;
  final num? referenceCostVnd;
  final num? savingsVnd;
  final num? aiRecommendedCostVnd;

  Color _tierColor(String? tier) => switch (tier?.toUpperCase()) {
    'OFF_PEAK' => AppColors.success,
    'NORMAL' => AppColors.blue,
    'PEAK' => AppColors.warning,
    _ => AppColors.muted,
  };

  double get _effectiveEnergyCostVnd {
    var sum = 0.0;
    var hasBreakdownCost = false;
    for (final item in priceBreakdown) {
      final cost = asNum(item['cost_vnd']);
      if (cost != null) {
        sum += cost.toDouble();
        hasBreakdownCost = true;
      }
    }
    if (hasBreakdownCost) return sum;
    if (energyCostVnd != null) return energyCostVnd!.toDouble();
    return math.max(
      0.0,
      totalVnd.toDouble() - serviceFeeVnd.toDouble() - idleFeeVnd.toDouble(),
    );
  }

  (String, bool)? _comparisonNote(BuildContext context) {
    final l10n = context.l10n;
    final isAiRecommended = optionKind?.toUpperCase() == 'AI_RECOMMENDED';
    if (!isAiRecommended && aiRecommendedCostVnd != null) {
      final diff = _effectiveEnergyCostVnd - aiRecommendedCostVnd!.toDouble();
      if (diff >= 1) {
        return (l10n.resultMoreExpensiveThanAi(formatVnd(diff.round())), true);
      }
    }
    if (savingsVnd != null && savingsVnd!.toDouble() >= 1) {
      return (l10n.resultSavedVsChargeNow(formatVnd(savingsVnd!)), false);
    }
    if (savingsVnd == null && referenceCostVnd != null) {
      final saved = referenceCostVnd!.toDouble() - _effectiveEnergyCostVnd;
      if (saved >= 1) {
        return (l10n.resultSavedVsChargeNow(formatVnd(saved.round())), false);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final comparison = _comparisonNote(context);
    final note = comparison?.$1;
    final isMoreExpensive = comparison?.$2 ?? false;

    return AppCard(
      key: const ValueKey('schedule-cost-card'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BoldText(l10n.resultCostCardTitle, size: 15),
          const Gap(10),
          for (final item in priceBreakdown)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 5, right: 8),
                    decoration: BoxDecoration(
                      color: _tierColor(item['tariff_tier']?.toString()),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_formatBreakdownTime(item['from'])}–${_formatBreakdownTime(item['to'])} · ${tariffBandLabel(item['tariff_tier'])}',
                          style: AppFonts.body(
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                        MutedText(
                          [
                            if (asNum(item['unit_price_vnd']) case final p?)
                              formatVndPerKwh(p)
                            else
                              l10n.resultUnitPriceMissing,
                            if (asNum(item['energy_kwh']) case final e?)
                              '${vnNum(e, maxDigits: 2)} kWh',
                          ].join(' · '),
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                  const Gap(8),
                  Text(
                    asNum(item['cost_vnd']) != null
                        ? formatVnd(item['cost_vnd'] as num)
                        : '—',
                    style: AppFonts.body(size: 13, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          _FeeRow(
            label: l10n.resultServiceFee,
            value: formatVnd(serviceFeeVnd),
          ),
          if (idleFeeVnd > 0)
            _FeeRow(
              label: l10n.resultIdleFee,
              value: formatVnd(idleFeeVnd),
              color: AppColors.red,
            ),
          const Gap(6),
          const Divider(height: 1, color: AppColors.divider),
          const Gap(10),
          Row(
            children: [
              Expanded(child: BoldText(l10n.resultTotalPayment, size: 15)),
              Text(
                formatVnd(totalVnd),
                key: const ValueKey('schedule-total-vnd'),
                style: AppFonts.numbers(size: 20, color: AppColors.ink),
              ),
            ],
          ),
          if (note != null) ...[
            const Gap(6),
            Text(
              note,
              style: AppFonts.body(
                size: 12.5,
                weight: FontWeight.w600,
                color: isMoreExpensive ? AppColors.warning : AppColors.success,
              ),
            ),
          ],
          if (slots.isNotEmpty) ...[
            const Gap(6),
            Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 4),
                title: Text(
                  l10n.resultViewEachSlot(slots.length),
                  style: AppFonts.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.blue,
                  ),
                ),
                children: [
                  for (final slot in slots) _SlotDetailRow(slot: slot),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: AppFonts.body(
              size: 13,
              color: color ?? AppColors.body,
              weight: color != null ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: AppFonts.body(
            size: 13,
            weight: FontWeight.w700,
            color: color ?? AppColors.ink,
          ),
        ),
      ],
    ),
  );
}

class _SlotDetailRow extends StatelessWidget {
  const _SlotDetailRow({required this.slot});
  final Map<String, dynamic> slot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final start = DateTime.tryParse(slot['slot_start']?.toString() ?? '');
    final timeStr = start == null ? '—' : formatVietnamTime(start);
    final port = slot['port_code']?.toString() ?? slot['port_id']?.toString();
    final kw = asNum(slot['power_kw']);
    final kwh = asNum(slot['energy_kwh']) ?? (kw != null ? kw * 0.25 : null);
    final unit = asNum(slot['unit_price_vnd']);
    final cost = asNum(slot['slot_cost_vnd']);
    final tier = slot['tariff_tier']?.toString();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    if (tier != null && tier.isNotEmpty) tariffBandLabel(tier),
                    timeStr,
                    if (port != null) l10n.homePortLabel(port),
                    if (kw != null) '${vnNum(kw, maxDigits: 1)} kW',
                  ].join(' · '),
                  style: AppFonts.body(size: 12.5, weight: FontWeight.w600),
                ),
                MutedText(
                  unit != null
                      ? l10n.resultUnitPriceValue(formatVndPerKwh(unit))
                      : l10n.resultUnitPriceMissing,
                  size: 11.5,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                cost != null ? formatVnd(cost) : '—',
                style: AppFonts.body(size: 12.5, weight: FontWeight.w700),
              ),
              if (kwh != null)
                MutedText('${vnNum(kwh, maxDigits: 2)} kWh', size: 11.5),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReleasedNoticeCard extends StatelessWidget {
  const _ReleasedNoticeCard({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (status) {
      'CANCELLED' => l10n.resultCancelledNotice,
      'NO_SHOW' => l10n.resultNoShowNotice,
      _ => l10n.resultFailedNotice,
    };
    return AppCard(
      key: const ValueKey('schedule-status-notice'),
      color: AppColors.redBg,
      borderColor: AppColors.red.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pill.danger(requestStatusLabel(status)),
          const Gap(8),
          Text(
            message,
            style: AppFonts.body(
              size: 14,
              weight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const Gap(6),
          MutedText(l10n.resultNoActiveSchedule, size: 13),
        ],
      ),
    );
  }
}

class FeasibilityCard extends StatelessWidget {
  const FeasibilityCard({super.key, required this.feasibility});
  final Map<String, dynamic> feasibility;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = (feasibility['status'] ?? '').toString().toUpperCase();
    final needed = asNum(feasibility['energy_needed_kwh']);
    final requested = feasibility['requested'] is Map
        ? Map<String, dynamic>.from(feasibility['requested'] as Map)
        : const <String, dynamic>{};
    final expected = asNum(requested['expected_kwh']);
    final alternatives = feasibility['alternatives'] is List
        ? (feasibility['alternatives'] as List)
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList()
        : const <Map<String, dynamic>>[];

    final label = switch (status) {
      'FEASIBLE' => l10n.resultFeasibilityFull,
      'PARTIAL' => l10n.resultFeasibilityPartial,
      'INFEASIBLE' => l10n.resultFeasibilityInfeasible,
      _ => status,
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: BoldText(l10n.resultFeasibilityTitle, size: 14)),
              status == 'FEASIBLE' ? Pill.success(label) : Pill.warning(label),
            ],
          ),
          if (expected != null && needed != null) ...[
            const Gap(6),
            MutedText(
              l10n.resultFeasibilityExpected(vnNum(expected), vnNum(needed)),
              size: 13,
            ),
          ],
          if (alternatives.isNotEmpty) ...[
            const Gap(10),
            BoldText(l10n.resultFeasibilityAlternatives, size: 13),
            for (final alt in alternatives) ...[
              const Gap(6),
              Row(
                children: [
                  Expanded(
                    child: BoldText(switch (alt['kind']?.toString()) {
                      'OTHER_STATION' => l10n.resultAltOtherStation,
                      'SHIFT_TIME' => l10n.resultAltShiftTime,
                      final other => other ?? l10n.resultAltGeneric,
                    }, size: 13),
                  ),
                  if (asNum(alt['expected_kwh']) case final kwh?)
                    MutedText(l10n.resultAltExpectedKwh(vnNum(kwh)), size: 12),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
