import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/labels.dart';
import '../../l10n/l10n.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/source_badge.dart';
import '../../widgets/web_shell.dart';
import 'admin_common.dart';

class AdminClustersScreen extends StatefulWidget {
  const AdminClustersScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<AdminClustersScreen> createState() => _AdminClustersScreenState();
}

class _AdminClustersScreenState extends PortalRowsState<AdminClustersScreen> {
  ApiClient get _api => widget.client ?? apiClient;

  @override
  Future<List<PortalRow>> loadRows() => _api.getAdminClusters();

  Future<void> _edit(PortalRow cluster) async {
    final l10n = context.l10n;
    final id = (cluster['cluster_id'] as num).toInt();
    final form =
        await askPortalFields(context, l10n.adminClustersEditTitle('$id'), {
          'grid_limit_kw': PortalField(
            l10n.adminClustersFieldGridLimit,
            initial: vnNum(cluster['grid_limit_kw']),
            isNumber: true,
            min: 0,
            minInclusive: false,
            max: 1000000,
          ),
        });
    if (!mounted || form == null) return;
    await perform(
      () => _api.updateClusterLimit(id, double.parse(form['grid_limit_kw']!)),
      (result) => currentL10n.adminClustersUpdatedMsg(
        '$id',
        vnNum(result['grid_limit_kw']),
        optimizationLabel(result),
      ),
    );
  }

  bool _needsTariff = false;

  Future<void> _create() async {
    final l10n = context.l10n;
    final form = await askPortalFields(context, l10n.adminClustersCreateTitle, {
      'name': PortalField(l10n.adminClustersFieldName),
      'province': PortalField(
        l10n.hostStationFormFieldProvince,
        initial: 'Đà Nẵng',
      ),
      'grid_limit_kw': PortalField(
        l10n.adminClustersFieldGridLimit,
        isNumber: true,
        min: 0,
        minInclusive: false,
        max: 1000000,
      ),
      'centroid_lat': PortalField(
        l10n.adminClustersFieldLat,
        isNumber: true,
        optional: true,
        min: -90,
        max: 90,
      ),
      'centroid_lng': PortalField(
        l10n.adminClustersFieldLng,
        isNumber: true,
        optional: true,
        min: -180,
        max: 180,
      ),
    });
    if (!mounted || form == null) return;
    setState(() => _needsTariff = false);
    await perform(
      () async {
        final result = await _api.createCluster({
          'name': form['name'],
          'province': form['province'],
          'grid_limit_kw': num.parse(form['grid_limit_kw']!),
          for (final key in ['centroid_lat', 'centroid_lng'])
            if (form[key]!.isNotEmpty) key: num.parse(form[key]!),
        });
        if (mounted) {
          setState(() => _needsTariff = result['tariff_configured'] != true);
        }
        return result;
      },
      (result) => result['tariff_configured'] == true
          ? currentL10n.adminClustersCreatedMsg(
              '${result['cluster_id'] ?? ''}',
              '${result['name'] ?? ''}',
              vnNum(result['grid_limit_kw']),
            )
          : currentL10n.adminClustersCreatedNoTariff(
              '${result['cluster_id'] ?? ''}',
              '${result['name'] ?? ''}',
              vnNum(result['grid_limit_kw']),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.admin,
      route: '/admin/clusters',
      title: l10n.adminNavClusters,
      eyebrow: l10n.portalAdminTitle,
      simulationLabel: null,
      actions: [
        WebBtn(
          l10n.adminClustersCreateButton,
          primary: true,
          onTap: working ? null : _create,
        ),
      ],
      children: [
        ...operationFeedback,
        if (_needsTariff)
          AppCard(
            child: Row(
              children: [
                Expanded(child: MutedText(l10n.adminClustersNeedsTariffNote)),
                TextButton(
                  onPressed: () => context.go('/admin/tariff'),
                  child: Text(l10n.adminClustersConfigureTariff),
                ),
              ],
            ),
          ),
        dataPane(
          (rows) => Column(
            children: [
              if (rows.isEmpty)
                AppCard(child: MutedText(l10n.adminClustersEmpty)),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: BoldText('#${row['cluster_id']} · ${row['name']}'),
                      subtitle: SourcedValue(
                        l10n.adminClustersRowSubtitle(
                          clusterStatusLabel(row['status']),
                          vnNum(row['grid_limit_kw']),
                        ),
                        row['grid_limit_source'] ?? 'CONFIG',
                      ),
                      trailing: row['status'] == 'ACTIVE'
                          ? TextButton(
                              onPressed: working ? null : () => _edit(row),
                              child: Text(l10n.adminClustersEditPower),
                            )
                          : null,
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
