import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../data/labels.dart';
import '../../data/notification_feed.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.client});

  final ApiClient? client;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  ApiClient get _api => widget.client ?? apiClient;
  late final _feed = NotificationFeed(_api)..start();
  late final _lifecycle = AppLifecycleListener(
    onHide: _feed.stop,
    onShow: _feed.start,
  );
  final _marking = <int>{};
  Object? _actionError;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _feed.dispose();
    super.dispose();
  }

  Future<void> _markRead(int id) async {
    setState(() {
      _marking.add(id);
      _actionError = null;
    });
    try {
      await _feed.markRead(id);
    } catch (error) {
      if (mounted) setState(() => _actionError = error);
    } finally {
      if (mounted) setState(() => _marking.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: _feed,
      builder: (context, _) => UserScaffold(
        showSimulationTag: false,
        children: [
          MobileHeader(
            title: l10n.notificationsTitle,
            onBack: () => context.go('/home'),
          ),
          if (_api.accessToken == null)
            SignInCard(l10n.notificationsSignInPrompt)
          else ...[
            _status(l10n),
            if (_feed.error != null)
              ApiErrorCard(error: _feed.error!, onRetry: _feed.refresh)
            else if (!_feed.loaded)
              const LinearProgressIndicator()
            else if (_feed.items.isEmpty)
              AppCard(child: MutedText(l10n.notificationsEmpty)),
            for (final item in _feed.items) _notification(item, l10n),
          ],
          if (_actionError != null) ApiErrorCard(error: _actionError!),
        ],
      ),
    );
  }

  Widget _status(AppLocalizations l10n) {
    final unread = _feed.unreadCount;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (unread > 0) Pill(l10n.notificationsUnreadCount(unread)),
        switch (_feed.mode) {
          NotificationFeedMode.live => Pill.success(l10n.notificationsLive),
          NotificationFeedMode.polling => Pill.warning(
            l10n.notificationsPolling,
          ),
          NotificationFeedMode.idle => const SizedBox.shrink(),
        },
      ],
    );
  }

  Widget _notification(Map<String, dynamic> item, AppLocalizations l10n) {
    final id = (item['notif_id'] as num?)?.toInt();
    final requestId = (item['request_id'] as num?)?.toInt();
    final timestamp = DateTime.tryParse(item['created_at']?.toString() ?? '');
    final payload = item['payload'];
    final unread = item['read_at'] == null;
    final title = item['title']?.toString() ?? l10n.notificationsTitle;
    final kind = payload is Map ? payload['kind']?.toString() : null;
    final isUrgentOptions = kind == 'PORT_OCCUPIED_OPTIONS';
    final isIdleFee = kind == 'IDLE_FEE' || item['type'] == 'IDLE_FEE';
    final cardColor = isUrgentOptions || isIdleFee
        ? AppColors.redBg
        : unread
        ? AppColors.sky100
        : Colors.white;
    final borderColor = isUrgentOptions || isIdleFee
        ? AppColors.red.withValues(alpha: 0.45)
        : unread
        ? AppColors.sky200
        : AppColors.border;
    return AppCard(
      key: ValueKey('notification-${id ?? title}'),
      color: cardColor,
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isUrgentOptions) ...[
            Pill.danger(
              l10n.notificationsUrgentBadge,
              icon: Icons.warning_amber_rounded,
            ),
            const Gap(6),
          ] else if (isIdleFee) ...[
            Pill.danger(
              l10n.notificationsIdleFeeBadge,
              icon: Icons.timer_outlined,
            ),
            const Gap(6),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (unread) ...[
                Semantics(
                  label: l10n.notificationsUnreadDot,
                  child: Container(
                    key: const ValueKey('unread-dot'),
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 6, right: 8),
                    decoration: BoxDecoration(
                      color: isUrgentOptions || isIdleFee
                          ? AppColors.red
                          : AppColors.blue,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppFonts.body(
                    size: 15,
                    weight: unread ? FontWeight.w800 : FontWeight.w500,
                    color: unread ? AppColors.ink : AppColors.body,
                  ),
                ),
              ),
            ],
          ),
          if (timestamp != null)
            MutedText(
              '${formatChargingDate(vietnamWallTime(timestamp))} · ${formatVietnamTime(timestamp)}',
              size: 12,
            ),
          const Gap(6),
          Text(item['body']?.toString() ?? '', style: AppFonts.body(size: 14)),
          if (payload is Map && kind == 'SCHEDULE_DIFF')
            _ScheduleDiff(Map<String, dynamic>.from(payload), timestamp),
          if (payload is Map && isUrgentOptions && requestId != null)
            _UrgentOptionsBox(
              requestId: requestId,
              payload: Map<String, dynamic>.from(payload),
            ),
          Wrap(
            children: [
              if (requestId != null && _api.role == 'USER' && !isUrgentOptions)
                TextButton(
                  onPressed: () => context.go('/schedule?requestId=$requestId'),
                  child: Text(l10n.notificationsViewSchedule),
                ),
              if (id != null && item['read_at'] == null)
                TextButton(
                  onPressed: _marking.contains(id) ? null : () => _markRead(id),
                  child: Text(l10n.notificationsMarkRead),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleDiff extends StatelessWidget {
  const _ScheduleDiff(this.diff, this.sentAt);

  final Map<String, dynamic> diff;
  final DateTime? sentAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reason = diff['reason'];
    final reasonText = reason is Map ? reason['message']?.toString() : null;
    final shortfall = diff['shortfall_kwh'];
    final oldShortfall = shortfall is Map ? shortfall['old'] as num? : null;
    final newShortfall = shortfall is Map ? shortfall['new'] as num? : null;
    final previous = diff['previous_version'];
    final version = diff['version'];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.sky100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (diff['port_only_change'] == true) ...[
            Pill.success(l10n.notificationsPortOnlyChange),
            const Gap(6),
          ],
          if (version != null)
            BoldText(
              previous == null
                  ? l10n.notificationsVersionSingle(version)
                  : l10n.notificationsVersionTransition(previous, version),
              size: 13,
              color: AppColors.skyInk,
            ),
          _line(l10n.notificationsDiffBefore(_side(diff['old'], l10n))),
          _line(l10n.notificationsDiffAfter(_side(diff['new'], l10n))),
          if (reasonText != null && reasonText.isNotEmpty)
            _line(l10n.notificationsDiffReason(reasonText)),
          if (oldShortfall != null &&
              newShortfall != null &&
              oldShortfall != newShortfall)
            _line(
              l10n.notificationsDiffShortfall(
                _kwh(oldShortfall),
                _kwh(newShortfall),
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      style: AppFonts.body(size: 13).copyWith(color: AppColors.skyInk),
    ),
  );

  String _side(Object? side, AppLocalizations l10n) {
    final segments = side is Map ? side['segments'] : null;
    if (segments is! List || segments.isEmpty) return l10n.notificationsNoSlots;
    return segments.whereType<Map>().map((s) => _segment(s, l10n)).join(', ');
  }

  String _segment(Map segment, AppLocalizations l10n) {
    final start = DateTime.tryParse(segment['start']?.toString() ?? '');
    final end = DateTime.tryParse(segment['end']?.toString() ?? '');
    final port = l10n.notificationsPortLower(segment['port_code'] ?? '—');
    if (start == null || end == null) return port;
    final day = vietnamWallTime(start);
    final sentDay = sentAt == null ? null : vietnamWallTime(sentAt!);
    final otherDay =
        sentDay != null &&
        (day.day != sentDay.day ||
            day.month != sentDay.month ||
            day.year != sentDay.year);
    final date = otherDay ? ' (${formatVietnamShortDate(start)})' : '';
    return '$port · ${formatVietnamTime(start)}–${formatVietnamTime(end)}$date';
  }

  static String _kwh(num value) => vnDec(
    value,
    value % 1 == 0
        ? 0
        : (value * 10) % 1 == 0
        ? 1
        : 2,
  );
}

class _UrgentOptionsBox extends StatelessWidget {
  const _UrgentOptionsBox({required this.requestId, required this.payload});

  final int requestId;
  final Map<String, dynamic> payload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rawOptions = payload['options'];
    final options = rawOptions is List
        ? rawOptions.whereType<Map>().map(Map<String, dynamic>.from).toList()
        : const <Map<String, dynamic>>[];
    final stationId = (payload['station_id'] as num?)?.toInt();

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (options.isNotEmpty) ...[
            BoldText(l10n.notificationsUrgentOptionsTitle, size: 13),
            const Gap(6),
            for (final opt in options.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Builder(
                  builder: (_) {
                    final s = DateTime.tryParse(
                      opt['charge_window_start']?.toString() ?? '',
                    );
                    final e = DateTime.tryParse(
                      opt['charge_window_end']?.toString() ?? '',
                    );
                    final cost = asNum(
                      opt['total_vnd'] ?? opt['energy_cost_vnd'],
                    );
                    final label = optionKindLabel(opt['option_kind'], l10n);
                    final timeStr = s != null && e != null
                        ? '${formatVietnamTime(s)}–${formatVietnamTime(e)}'
                        : '—';
                    return Text(
                      '• $label: $timeStr'
                      '${opt['port_code'] != null ? ' · ${l10n.homePortLabel(opt['port_code'])}' : ''}'
                      '${cost != null ? ' · ${formatVnd(cost)}' : ''}',
                      style: AppFonts.body(size: 12.5, color: AppColors.ink),
                    );
                  },
                ),
              ),
            const Gap(8),
          ],
          AppButton(
            key: ValueKey('choose-new-option-$requestId'),
            label: l10n.notificationsChooseNewOption,
            icon: AppIcons.ai,
            radius: 999,
            height: 44,
            fontSize: 13,
            onPressed: () => context.go(
              Uri(
                path: '/booking',
                queryParameters: {
                  if (stationId != null) 'stationId': '$stationId',
                  'rescheduleId': '$requestId',
                },
              ).toString(),
              extra: {
                'reschedule_request_id': requestId,
                'station_id': ?stationId,
                'arrival_time': ?payload['arrival_time'],
                'departure_time': ?payload['departure_time'],
                if (payload['quote_id'] != null && options.isNotEmpty)
                  'quote': {
                    'quote_id': payload['quote_id'],
                    'expires_at': payload['expires_at'],
                    'same_price_note': payload['same_price_note'],
                    'options': options,
                  },
              },
            ),
          ),
        ],
      ),
    );
  }
}
