import 'dart:convert';

import 'package:flutter/material.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../l10n/l10n.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

/// A6 – Audit log: who changed which cluster/station/port, when, old → new
/// (`GET /admin/audit-logs`), with filters and paging.
class AdminAuditScreen extends StatefulWidget {
  const AdminAuditScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminAuditScreen> createState() => _AdminAuditScreenState();
}

Map<String, String> _auditActions(AppLocalizations l10n) => {
  'CLUSTER_CREATED': l10n.adminAuditActClusterCreated,
  'CLUSTER_UPDATED': l10n.adminAuditActClusterUpdated,
  'TARIFFS_REPLACED': l10n.adminAuditActTariffsReplaced,
  'STATION_CREATED': l10n.adminAuditActStationCreated,
  'STATION_UPDATED': l10n.adminAuditActStationUpdated,
  'STATION_STATUS_CHANGED': l10n.adminAuditActStationStatus,
  'STATION_VERIFIED': l10n.adminAuditActStationVerified,
  'STATION_UNVERIFIED': l10n.adminAuditActStationUnverified,
  'STATION_REJECTED': l10n.adminAuditActStationRejected,
  'STATION_LOCKED': l10n.adminAuditActStationLocked,
  'PORT_CREATED': l10n.adminAuditActPortCreated,
  'PORT_STATUS_CHANGED': l10n.adminAuditActPortStatus,
};

Map<String, String> _auditEntities(AppLocalizations l10n) => {
  'grid_cluster': l10n.adminAuditEntityCluster,
  'charging_station': l10n.adminAuditEntityStation,
  'port': l10n.adminAuditEntityPort,
};

class _AdminAuditScreenState extends State<AdminAuditScreen> {
  static const _pageSize = 50;

  ApiClient get _api => widget.client ?? apiClient;
  final _entityId = TextEditingController();
  String? _role;
  String? _entityType;
  String? _action;
  int _offset = 0;
  late Future<Map<String, dynamic>> _page = _load();

  @override
  void dispose() {
    _entityId.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() => _api.getAuditLogs(
    limit: _pageSize,
    offset: _offset,
    filters: {
      'actor_role': ?_role,
      'entity_type': ?_entityType,
      'action': ?_action,
      if (_entityId.text.trim().isNotEmpty) 'entity_id': _entityId.text.trim(),
    },
  );

  void _reload({int offset = 0}) => setState(() {
    _offset = offset;
    _page = _load();
  });

  Widget _filter(
    String label,
    String? value,
    String allLabel,
    Map<String, String> options,
    ValueChanged<String?> onChanged,
  ) => SizedBox(
    width: 220,
    child: DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: null, child: Text(allLabel)),
        for (final entry in options.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (selected) {
        onChanged(selected);
        _reload();
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/audit',
      title: l10n.adminNavAudit,
      eyebrow: l10n.portalAdminTitle,
      simulationLabel: null,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _filter(
              l10n.adminAuditFilterEntity,
              _entityType,
              l10n.adminAuditFilterAllEntities,
              _auditEntities(l10n),
              (value) => _entityType = value,
            ),
            _filter(
              l10n.adminAuditFilterAction,
              _action,
              l10n.adminAuditFilterAllActions,
              _auditActions(l10n),
              (value) => _action = value,
            ),
            _filter(
              l10n.adminAuditFilterRole,
              _role,
              l10n.adminAuditFilterAllRoles,
              const {'ADMIN': 'ADMIN', 'HOST': 'HOST'},
              (value) => _role = value,
            ),
            SizedBox(
              width: 160,
              child: TextField(
                controller: _entityId,
                decoration: InputDecoration(
                  labelText: l10n.adminAuditFilterEntityId,
                ),
                onSubmitted: (_) => _reload(),
              ),
            ),
            WebBtn(l10n.adminAuditFilterButton, onTap: _reload),
          ],
        ),
        const Gap(16),
        FutureBuilder<Map<String, dynamic>>(
          future: _page,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ApiErrorCard(
                error: snapshot.error!,
                onRetry: () => _reload(offset: _offset),
              );
            }
            final page = snapshot.data;
            if (page == null) return const LinearProgressIndicator();
            final rows = page['data'] is List
                ? (page['data'] as List).whereType<Map>().toList()
                : const <Map>[];
            final total = (page['total'] as num?)?.toInt() ?? rows.length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (rows.isEmpty)
                  AppCard(child: MutedText(l10n.adminAuditEmpty)),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AuditRow(row: Map<String, dynamic>.from(row)),
                  ),
                if (total > 0)
                  Row(
                    children: [
                      MutedText(
                        '${_offset + 1}–'
                        '${(_offset + _pageSize).clamp(0, total)} / $total',
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _offset == 0
                            ? null
                            : () => _reload(offset: _offset - _pageSize),
                        child: Text(l10n.adminAuditPrevPage),
                      ),
                      TextButton(
                        onPressed: _offset + _pageSize >= total
                            ? null
                            : () => _reload(offset: _offset + _pageSize),
                        child: Text(l10n.adminAuditNextPage),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.row});

  final Map<String, dynamic> row;

  static String _value(Object? value) => switch (value) {
    null => '—',
    String() || num() || bool() => '$value',
    _ => jsonEncode(value),
  };

  /// `key: old → new` for every key that differs.
  List<String> get _changes {
    final old = row['old_value'] is Map ? row['old_value'] as Map : const {};
    final now = row['new_value'] is Map ? row['new_value'] as Map : const {};
    return [
      for (final key in {...old.keys, ...now.keys})
        if (jsonEncode(old[key]) != jsonEncode(now[key]))
          '$key: ${_value(old[key])} → ${_value(now[key])}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = _auditActions(l10n);
    final entities = _auditEntities(l10n);
    final action = '${row['action']}';
    final entity = '${row['entity_type']}';
    final at = DateTime.tryParse('${row['created_at']}');
    final actor =
        row['actor_name'] ?? row['actor_email'] ?? '#${row['actor_user_id']}';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BoldText(
            '${actions[action] ?? action} · '
            '${entities[entity] ?? entity} #${row['entity_id']}',
          ),
          MutedText(
            '${at == null ? '' : '${formatVietnamTime(at)} ${formatChargingDate(vietnamWallTime(at))} · '}'
            '$actor · ${row['actor_role']}',
            size: 12,
          ),
          for (final change in _changes) MutedText(change, size: 12),
        ],
      ),
    );
  }
}
