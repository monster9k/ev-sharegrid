import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/labels.dart';
import '../../data/charging_time.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

enum SessionFilter {
  all('Tất cả'),
  charging('Đang sạc'),
  upcoming('Sắp tới'),
  completed('Hoàn tất');

  const SessionFilter(this.label);
  final String label;
}

class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late var _requests = _api.role == 'USER' ? _api.getMyRequests() : null;
  final _busy = <int>{};
  final _responses = <int, Map<String, dynamic>>{};
  final _progress = <int, Future<Map<String, dynamic>>>{};
  SessionFilter _filter = SessionFilter.all;
  Object? _error;
  String? _notice;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Progress is a schedule-based estimate; refresh it while charging.
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(_progress.clear);
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// The reloaded list is the source of truth; an action response only
  /// bridges the moment before the list comes back.
  String _status(Map<String, dynamic> row) {
    final id = (row['request_id'] as num?)?.toInt();
    return (row['status'] ?? _responses[id]?['status'] ?? '')
        .toString()
        .toUpperCase();
  }

  Future<void> _act(
    int id,
    Future<Map<String, dynamic>> Function() action, {
    String Function(Map<String, dynamic>)? notice,
  }) async {
    setState(() {
      _busy.add(id);
      _error = null;
      _notice = null;
    });
    try {
      final result = await action();
      if (mounted) {
        setState(() {
          _responses[id] = {...?_responses[id], ...result};
          _notice = notice?.call(result);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) {
        setState(() {
          _busy.remove(id);
          _progress.remove(id);
          _requests = _api.role == 'USER' ? _api.getMyRequests() : null;
        });
      }
    }
  }

  Future<void> _checkIn(int id) => _act(id, () => _api.checkinRequest(id));

  Future<void> _end(int id, {required bool stop}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(stop ? 'Dừng sạc?' : 'Hoàn tất sạc?'),
        content: Text(
          stop
              ? 'Phiên sạc của ${requestRef(id).toLowerCase()} kết thúc ngay; '
                    'các slot còn lại được nhả cho xe khác và cụm được tối '
                    'ưu lại. Không thể hoàn tác.'
              : 'Phiên sạc của ${requestRef(id).toLowerCase()} được đóng với '
                    'lượng điện đã nạp tới lúc này. Không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(stop ? 'Dừng sạc' : 'Hoàn tất sạc'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _act(
      id,
      () => stop ? _api.stopRequest(id) : _api.completeRequest(id),
      notice: (result) => [
        'Đã kết thúc phiên sạc của ${requestRef(id).toLowerCase()}',
        if (result['energy_kwh'] case final num kwh)
          'đã nạp ${vnDec(kwh)} kWh (Mô phỏng)',
        if (result['job_id'] != null) 'cụm đang được tối ưu lại',
      ].join(' · '),
    );
  }

  Future<void> _reportLate(int id, {num? committedKwh}) async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Báo đến trễ'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Giờ đến mới = giờ đã đặt + số phút trễ. Lịch của cụm sẽ được '
              'tối ưu lại.',
            ),
          ),
          if (committedKwh != null)
            Padding(
              key: const ValueKey('late-commitment-warning'),
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                'Lịch này đang được cam kết cấp ${vnDec(committedKwh, (committedKwh * 10) % 1 == 0 ? 1 : 2)} kWh. '
                'Báo đến trễ sẽ bỏ cam kết đó; lịch mới có thể cấp ít điện hơn.',
                style: const TextStyle(color: AppColors.red),
              ),
            ),
          for (final value in const [15, 30, 45, 60])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, value),
              child: Text('Trễ $value phút'),
            ),
        ],
      ),
    );
    if (minutes == null || !mounted) return;
    await _act(
      id,
      () => _api.reportLate(id, delayMinutes: minutes),
      notice: (result) => [
        'Đã báo đến trễ #$id',
        if (DateTime.tryParse(result['arrival_time']?.toString() ?? '')
            case final arrival?)
          'giờ đến mới ${formatVietnamTime(arrival)}',
        if (result['job_id'] != null) 'cụm đang được tối ưu lại',
      ].join(' · '),
    );
  }

  Future<void> _simulateOverstay(int id, int minutes) => _act(
    id,
    () => _api.simulateOverstay(id, overstayMinutes: minutes),
    notice: (result) {
      final fee = asNum(result['idle_fee_vnd']) ?? 0;
      return [
        'Mô phỏng rời trễ $minutes phút (#$id)',
        fee > 0
            ? 'phí chiếm cổng ${formatVnd(fee)}'
            : 'trong thời gian ân hạn miễn phí',
        if (result['port_occupied_triggered'] == true)
          'đã điều phối lại xe kế tiếp',
      ].join(' · ');
    },
  );

  String _time(Object? value) {
    final time = DateTime.tryParse(value?.toString() ?? '');
    return time == null
        ? '—'
        : '${formatChargingDate(vietnamWallTime(time))} · ${formatVietnamTime(time)}';
  }

  bool _filterMatches(Map<String, dynamic> row) {
    final status = _status(row);
    return switch (_filter) {
      SessionFilter.all => true,
      SessionFilter.charging => status == 'CHARGING' || status == 'IN_PROGRESS',
      SessionFilter.upcoming =>
        status == 'SCHEDULED' || status == 'CONFIRMED' || status == 'PENDING',
      SessionFilter.completed =>
        status == 'DONE' ||
            status == 'COMPLETED' ||
            status == 'CANCELLED' ||
            status == 'FAILED' ||
            status == 'NO_SHOW',
    };
  }

  Color _statusBg(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
      case 'DONE':
      case 'COMPLETED':
        return AppColors.successBg;
      case 'CHARGING':
      case 'IN_PROGRESS':
        return AppColors.sky100;
      case 'SCHEDULED':
      case 'PENDING':
        return AppColors.warningBg;
      case 'CANCELLED':
      case 'FAILED':
      case 'NO_SHOW':
        return AppColors.redBg;
      default:
        return AppColors.neutralBg;
    }
  }

  Color _statusFg(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
      case 'DONE':
      case 'COMPLETED':
        return AppColors.success;
      case 'CHARGING':
      case 'IN_PROGRESS':
        return AppColors.blue;
      case 'SCHEDULED':
      case 'PENDING':
        return AppColors.warning;
      case 'CANCELLED':
      case 'FAILED':
      case 'NO_SHOW':
        return AppColors.red;
      default:
        return AppColors.navy;
    }
  }

  @override
  Widget build(BuildContext context) => UserScaffold(
    tab: UserTab.bookings,
    showSimulationTag: false,
    children: [
      Text('Lịch đặt của tôi', style: AppFonts.display(size: 26)),
      if (_error != null) ApiErrorCard(error: _error!),
      if (_notice != null)
        AppCard(
          child: Semantics(
            liveRegion: true,
            child: BoldText(_notice!, size: 13),
          ),
        ),
      if (_requests == null)
        const SignInCard('Đăng nhập để xem lịch sạc.')
      else
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _requests,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ApiErrorCard(
                error: snapshot.error!,
                onRetry: () {
                  final requests = _api.getMyRequests();
                  setState(() {
                    _requests = requests;
                  });
                },
              );
            }
            final list = snapshot.data;
            if (list == null) return const LinearProgressIndicator();

            final filtered = list.where(_filterMatches).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in SessionFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(filter.label),
                            selected: _filter == filter,
                            selectedColor: AppColors.sky200,
                            checkmarkColor: AppColors.skyInk,
                            labelStyle: AppFonts.body(
                              size: 13,
                              weight: _filter == filter
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: _filter == filter
                                  ? AppColors.skyInk
                                  : AppColors.body,
                            ),
                            onSelected: (_) => setState(() => _filter = filter),
                          ),
                        ),
                    ],
                  ),
                ),
                const Gap(12),
                if (filtered.isEmpty)
                  SizedBox(
                    width: double.infinity,
                    child: AppCard(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 40,
                                color: AppColors.muted,
                              ),
                              const Gap(12),
                              const BoldText('Chưa có lịch sạc.', size: 15),
                              const Gap(4),
                              MutedText(
                                _filter == SessionFilter.all
                                    ? 'Bạn chưa có yêu cầu sạc nào được tạo.'
                                    : 'Không có yêu cầu nào ở trạng thái "${_filter.label}".',
                                size: 13,
                              ),
                              const Gap(16),
                              AppButton(
                                label: 'Đặt lịch sạc mới',
                                radius: 999,
                                fontSize: 13,
                                onPressed: () => context.go('/booking'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  for (final row in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _booking(row),
                    ),
              ],
            );
          },
        ),
    ],
  );

  Widget _booking(Map<String, dynamic> row) {
    final id = (row['request_id'] as num).toInt();
    final response = _responses[id];
    final status = _status(row);
    final busy = _busy.contains(id);
    final canCheckIn = status == 'SCHEDULED' || status == 'CONFIRMED';
    final arrival = DateTime.tryParse(row['arrival_time']?.toString() ?? '');
    final tooEarly = arrival != null && DateTime.now().isBefore(arrival);
    final canReportLate = canCheckIn || status == 'PENDING';
    final charging = status == 'CHARGING';
    final hasPortOrSession =
        row['port_code'] != null ||
        row['port_id'] != null ||
        response?['session_id'] != null;
    final hasEnergyOrCost =
        row['energy_needed_kwh'] != null ||
        row['estimated_cost_vnd'] != null ||
        row['total_vnd'] != null;
    final chargeStart = DateTime.tryParse(
      (row['charge_start'] ?? row['charge_window_start'])?.toString() ?? '',
    );
    final chargeEnd = DateTime.tryParse(
      (row['charge_end'] ?? row['charge_window_end'])?.toString() ?? '',
    );
    final displayCost = asNum(row['total_vnd'] ?? row['estimated_cost_vnd']);
    final chargeSummary = chargeStart != null && chargeEnd != null
        ? [
            'Sạc ${formatVietnamTime(chargeStart)}–${formatVietnamTime(chargeEnd)}',
            formatVietnamShortDate(chargeStart),
            if (row['port_code'] != null) 'Cổng ${row['port_code']}',
            if (displayCost != null) formatVnd(displayCost),
          ].join(' · ')
        : null;

    return SizedBox(
      width: double.infinity,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: BoldText(
                    '${requestRef(id)} · ${row['station_name'] ?? 'Trạm sạc'}',
                    size: 15,
                    maxLines: 1,
                  ),
                ),
                const Gap(8),
                Pill(
                  requestStatusLabel(status),
                  bg: _statusBg(status),
                  fg: _statusFg(status),
                ),
              ],
            ),
            if (chargeSummary != null) ...[
              const Gap(8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.sky100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: AppColors.skyInk,
                    ),
                    const Gap(6),
                    Expanded(
                      child: Text(
                        chargeSummary,
                        style: AppFonts.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.skyInk,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Gap(10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 15,
                        color: AppColors.blue,
                      ),
                      const Gap(6),
                      Expanded(
                        child: Text(
                          'Đến ${_time(row['arrival_time'])}  —  Rời ${_time(row['departure_time'])}',
                          style: AppFonts.body(size: 12, color: AppColors.navy),
                        ),
                      ),
                    ],
                  ),
                  if (hasPortOrSession && chargeSummary == null) ...[
                    const Gap(6),
                    Row(
                      children: [
                        const Icon(
                          Icons.ev_station_outlined,
                          size: 15,
                          color: AppColors.muted,
                        ),
                        const Gap(6),
                        Expanded(
                          child: Text(
                            [
                              if (row['port_code'] != null ||
                                  row['port_id'] != null)
                                'Cổng ${row['port_code'] ?? row['port_id']}',
                              if (response?['session_id']
                                  case final num session)
                                'Phiên sạc #$session',
                            ].join(' · '),
                            style: AppFonts.body(
                              size: 12,
                              color: AppColors.body,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (hasEnergyOrCost) ...[
                    const Gap(6),
                    Row(
                      children: [
                        const Icon(
                          Icons.bolt_outlined,
                          size: 15,
                          color: AppColors.muted,
                        ),
                        const Gap(6),
                        Expanded(
                          child: Text(
                            [
                              if (row['energy_needed_kwh'] != null)
                                'Nhu cầu: ${vnNum(row['energy_needed_kwh'])} kWh',
                              if (displayCost != null && chargeSummary == null)
                                'Chi phí: ${formatVnd(displayCost)}',
                              if ((asNum(row['idle_fee_vnd']) ?? 0) > 0)
                                'Phí chiếm cổng: ${formatVnd(row['idle_fee_vnd'] as num)}',
                            ].join(' · '),
                            style: AppFonts.body(
                              size: 12,
                              color: AppColors.body,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (charging) ...[const Gap(10), _progressPanel(id)],
            const Gap(12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Xem lịch sạc',
                    kind: canCheckIn || charging
                        ? AppButtonKind.outline
                        : AppButtonKind.primary,
                    radius: 999,
                    fontSize: 13,
                    onPressed: () => context.go('/schedule?requestId=$id'),
                  ),
                ),
                if (canCheckIn) ...[
                  const Gap(10),
                  Expanded(
                    child: AppButton(
                      label: busy
                          ? 'Đang check-in…'
                          : tooEarly
                          ? 'Check-in từ ${formatVietnamTime(arrival)}'
                          : 'Check-in tại trạm',
                      radius: 999,
                      fontSize: 13,
                      onPressed: busy || tooEarly ? null : () => _checkIn(id),
                    ),
                  ),
                ],
              ],
            ),
            if (charging) ...[
              const Gap(10),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Dừng sạc',
                      kind: AppButtonKind.outline,
                      radius: 999,
                      fontSize: 13,
                      onPressed: busy ? null : () => _end(id, stop: true),
                    ),
                  ),
                  const Gap(10),
                  Expanded(
                    child: AppButton(
                      label: 'Hoàn tất sạc',
                      radius: 999,
                      fontSize: 13,
                      onPressed: busy ? null : () => _end(id, stop: false),
                    ),
                  ),
                ],
              ),
              const Gap(10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Expanded(
                          child: MutedText(
                            'Trình diễn rời trễ & phí chiếm cổng',
                            size: 11.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                        SimTag(text: 'Mô phỏng rời trễ'),
                      ],
                    ),
                    const Gap(8),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            key: ValueKey('demo-overstay-20-$id'),
                            label: 'Rời trễ 20 phút',
                            kind: AppButtonKind.outline,
                            height: 40,
                            radius: 999,
                            fontSize: 12,
                            onPressed: busy
                                ? null
                                : () => _simulateOverstay(id, 20),
                          ),
                        ),
                        const Gap(8),
                        Expanded(
                          child: AppButton(
                            key: ValueKey('demo-overstay-40-$id'),
                            label: 'Rời trễ 40 phút',
                            kind: AppButtonKind.danger,
                            height: 40,
                            radius: 999,
                            fontSize: 12,
                            onPressed: busy
                                ? null
                                : () => _simulateOverstay(id, 40),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (canReportLate)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => _reportLate(
                          id,
                          committedKwh: row['committed_kwh'] as num?,
                        ),
                  icon: const Icon(Icons.schedule_outlined, size: 16),
                  label: const Text('Báo đến trễ'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _progressPanel(int id) => FutureBuilder<Map<String, dynamic>>(
    future: _progress.putIfAbsent(id, () => _api.getRequestProgress(id)),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return ApiErrorCard(
          error: snapshot.error!,
          onRetry: () => setState(() => _progress.remove(id)),
        );
      }
      final progress = snapshot.data;
      if (progress == null) return const LinearProgressIndicator();
      final soc = progress['soc_estimated'];
      final target = progress['soc_target'];
      final delivered = progress['energy_delivered_kwh'];
      final minutes = progress['time_remaining_minutes'];
      final isOverstaying = progress['is_overstaying'] == true;
      final isChargingIdle = progress['is_charging_idle_fee'] == true;
      final graceRemaining = (asNum(progress['grace_remaining_seconds']) ?? 0)
          .round();
      final feePerBlock = asNum(progress['fee_per_block_vnd']) ?? 0;
      final idleFee = asNum(progress['idle_fee_vnd']) ?? 0;
      final showIdleBanner =
          isOverstaying || isChargingIdle || idleFee > 0 || graceRemaining > 0;

      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.sky100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: BoldText(
                    'Tiến độ phiên sạc',
                    size: 13,
                    color: AppColors.skyInk,
                  ),
                ),
                if (progress['is_simulated'] != false) Pill.warning('Mô phỏng'),
              ],
            ),
            const Gap(6),
            if (soc is num)
              Text(
                target is num
                    ? 'Pin ~${soc.round()}% / ${target.round()}%'
                    : 'Pin ~${soc.round()}%',
                style: AppFonts.body(size: 13, color: AppColors.skyInk),
              ),
            if (soc is num && target is num && target > 0) ...[
              const Gap(4),
              LinearProgressIndicator(
                value: (soc / target).clamp(0, 1).toDouble(),
              ),
            ],
            const Gap(6),
            Wrap(
              spacing: 12,
              children: [
                if (delivered is num)
                  MutedText('Đã nạp ${vnDec(delivered)} kWh', size: 12),
                if (minutes is num && !isOverstaying)
                  MutedText('Còn ${minutes.round()} phút', size: 12),
                if (progress['port_code'] case final Object port)
                  MutedText('Cổng $port', size: 12),
              ],
            ),
            if (showIdleBanner) ...[
              const Gap(8),
              IdleExitBanner(
                graceRemainingSeconds: graceRemaining,
                isChargingIdleFee: isChargingIdle || idleFee > 0,
                feePerBlockVnd: feePerBlock,
                idleFeeVnd: idleFee,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class IdleExitBanner extends StatefulWidget {
  const IdleExitBanner({
    super.key,
    required this.graceRemainingSeconds,
    required this.isChargingIdleFee,
    required this.feePerBlockVnd,
    required this.idleFeeVnd,
  });

  final int graceRemainingSeconds;
  final bool isChargingIdleFee;
  final num feePerBlockVnd;
  final num idleFeeVnd;

  @override
  State<IdleExitBanner> createState() => _IdleExitBannerState();
}

class _IdleExitBannerState extends State<IdleExitBanner> {
  late int _remaining = widget.graceRemainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _armTimer();
  }

  @override
  void didUpdateWidget(IdleExitBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.graceRemainingSeconds != widget.graceRemainingSeconds ||
        oldWidget.isChargingIdleFee != widget.isChargingIdleFee) {
      _remaining = widget.graceRemainingSeconds;
      _armTimer();
    }
  }

  void _armTimer() {
    _timer?.cancel();
    if (!widget.isChargingIdleFee && _remaining > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) {
          _timer?.cancel();
          return;
        }
        setState(() {
          if (_remaining > 0) _remaining--;
          if (_remaining <= 0) _timer?.cancel();
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overLimit = widget.isChargingIdleFee || _remaining <= 0;
    return AnimatedContainer(
      key: const ValueKey('idle-exit-banner'),
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: overLimit ? AppColors.redBg : AppColors.successBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: overLimit
              ? AppColors.red.withValues(alpha: 0.5)
              : AppColors.success.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            overLimit ? Icons.warning_amber_rounded : Icons.timer_outlined,
            size: 17,
            color: overLimit ? AppColors.red : AppColors.success,
          ),
          const Gap(8),
          Expanded(
            child: Text(
              overLimit
                  ? 'Đang tính phí chiếm cổng: ${formatVnd(widget.feePerBlockVnd)} / 15 phút · đã tính ${formatVnd(widget.idleFeeVnd)}'
                  : 'Còn ${formatCountdownMmSs(_remaining)} để rời cổng miễn phí',
              style: AppFonts.body(
                size: 12.5,
                weight: FontWeight.w700,
                color: overLimit ? AppColors.red : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
