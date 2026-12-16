import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/labels.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/source_badge.dart';
import '../../widgets/web_shell.dart';

/// A2 – Kiểm duyệt trạm: duyệt, gỡ duyệt, từ chối (PENDING), khóa / mở khóa.
class AdminReviewScreen extends StatefulWidget {
  const AdminReviewScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminReviewScreen> createState() => _AdminReviewScreenState();
}

class _AdminReviewScreenState extends PortalRowsState<AdminReviewScreen> {
  ApiClient get _api => widget.client ?? apiClient;

  /// null = every status, including REJECTED and LOCKED.
  String? _status = 'PENDING';

  @override
  Future<List<PortalRow>> loadRows() => _api.getAdminStations(_status);

  static int _id(PortalRow station) => (station['station_id'] as num).toInt();

  static String _describe(PortalRow result) {
    final l10n = currentL10n;
    final affected = result['affected_request_ids'];
    final count = affected is List ? affected.length : 0;
    final parts = [
      l10n.hostStationCreatedMsg(
        '${result['station_id'] ?? ''}',
        stationStatusLabel('${result['status']}'),
      ),
      if (count > 0) l10n.hostStationAffectedCancelled('$count'),
      if (result.containsKey('job_id') || result.containsKey('reoptimize'))
        optimizationLabel(result),
    ];
    return parts.join(' · ');
  }

  Future<void> _verify(PortalRow station, bool value) =>
      perform(() => _api.verifyStation(_id(station), value), _describe);

  static List<PortalRow> _warnings(PortalRow station) =>
      portalRows(station['review_warnings']);

  static bool _blocked(PortalRow station) =>
      _warnings(station).any((warning) => warning['blocking'] == true);

  Future<void> _approve(PortalRow station) async {
    final l10n = context.l10n;
    final warnings = _warnings(station);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('approve-station-dialog'),
        title: Text(l10n.adminReviewApproveTitle('${_id(station)}')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BoldText('${station['name']}'),
            MutedText('${station['address']} · ${station['province'] ?? ''}'),
            MutedText(
              l10n.adminReviewApproveMeta(
                '${station['cluster_id'] ?? ''}',
                station['cluster_name'] == null
                    ? ''
                    : ' ${station['cluster_name']}',
                '${station['station_power_kw'] ?? ''}',
                '${station['active_port_count'] ?? 0}',
              ),
            ),
            const Gap(8),
            Text(l10n.adminReviewApproveBody),
            for (final warning in warnings) ...[
              const Gap(6),
              Text(
                '${warning['message']}',
                style: const TextStyle(color: AppColors.warning),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.adminReviewLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.adminReviewApproveAction),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _verify(station, true);
  }

  Future<String?> _askReason(String title) async {
    final form = await askPortalFields(context, title, {
      'reason': PortalField(context.l10n.adminReviewFieldReason, minLength: 3),
    });
    return form?['reason'];
  }

  Future<void> _reject(PortalRow station) async {
    final reason = await _askReason(
      context.l10n.adminReviewRejectTitle('${_id(station)}'),
    );
    if (!mounted || reason == null) return;
    await perform(() => _api.rejectStation(_id(station), reason), _describe);
  }

  Future<void> _lock(PortalRow station) async {
    final reason = await _askReason(
      context.l10n.adminReviewLockTitle('${_id(station)}'),
    );
    if (!mounted || reason == null) return;
    await perform(() => _api.lockStation(_id(station), reason), _describe);
  }

  List<Widget> _actions(AppLocalizations l10n, PortalRow station) {
    final status = station['status'];
    final located = station['lat'] != null && station['lng'] != null;
    Widget action(String label, VoidCallback onTap, {bool primary = false}) =>
        primary
        ? FilledButton(onPressed: working ? null : onTap, child: Text(label))
        : TextButton(onPressed: working ? null : onTap, child: Text(label));
    return [
      if (status == 'PENDING' && located && !_blocked(station))
        action(
          l10n.adminReviewApproveAction,
          () => _approve(station),
          primary: true,
        ),
      if (status == 'PENDING')
        action(l10n.adminReviewActionReject, () => _reject(station)),
      if (status == 'ACTIVE' && station['verified'] == true)
        action(l10n.adminReviewActionUnverify, () => _verify(station, false)),
      if (status == 'LOCKED')
        action(l10n.adminReviewActionUnlock, () => _verify(station, true))
      else
        action(l10n.adminReviewActionLock, () => _lock(station)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/review',
      title: l10n.adminNavReview,
      eyebrow: l10n.portalAdminTitle,
      simulationLabel: null,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final (status, label) in [
              ('PENDING', l10n.statusStationPending),
              ('ACTIVE', l10n.statusStationActive),
              (null, l10n.commonAll),
            ])
              FilterChip(
                label: Text(label),
                selected: _status == status,
                onSelected: working
                    ? null
                    : (_) {
                        if (_status == status) return;
                        _status = status;
                        refresh();
                      },
              ),
          ],
        ),
        ...operationFeedback,
        dataPane(
          (rows) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rows.isEmpty)
                AppCard(child: MutedText(l10n.adminReviewEmpty)),
              for (final station in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BoldText(
                          '#${station['station_id']} · ${station['name']}',
                        ),
                        MutedText(
                          l10n.adminReviewStationMeta(
                            '${station['address'] ?? ''}',
                            '${station['cluster_id'] ?? ''}',
                            stationStatusLabel('${station['status']}'),
                          ),
                        ),
                        if (station['lat'] != null && station['lng'] != null)
                          MutedText(
                            l10n.adminReviewRefCoords(
                              '${station['lat']}',
                              '${station['lng']}',
                            ),
                          ),
                        for (final warning in _warnings(station))
                          Text(
                            '${warning['message']}',
                            style: TextStyle(
                              fontSize: 13,
                              color: warning['blocking'] == true
                                  ? AppColors.red
                                  : AppColors.warning,
                            ),
                          ),
                        if (station['review_warnings'] == null &&
                            (station['lat'] == null || station['lng'] == null))
                          MutedText(l10n.adminReviewNeedCoords),
                        StationSources(station),
                        Wrap(spacing: 8, children: _actions(l10n, station)),
                      ],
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
