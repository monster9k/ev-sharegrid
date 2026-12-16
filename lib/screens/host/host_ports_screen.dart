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
import '../admin/admin_common.dart';
import 'service_status_dialog.dart';

class HostPortsScreen extends StatefulWidget {
  const HostPortsScreen({super.key, this.stationId, this.client});
  final int? stationId;
  final ApiClient? client;

  @override
  State<HostPortsScreen> createState() => _HostPortsScreenState();
}

class _HostPortsScreenState extends PortalRowsState<HostPortsScreen> {
  ApiClient get _api => widget.client ?? apiClient;

  @override
  Future<List<PortalRow>> loadRows() => _api.getHostStations();

  Future<void> _addPort(int stationId) async {
    final l10n = context.l10n;
    final form = await askPortalFields(context, l10n.hostPortsAddDialogTitle, {
      'port_code': PortalField(l10n.hostPortsFieldCode),
      'connector_type': PortalField(
        l10n.hostPortsFieldConnector,
        choices: const ['CCS2', 'Type2', 'CHAdeMO', 'AC_HOME'],
      ),
      'control_type': PortalField(
        l10n.hostPortsFieldControl,
        choices: const ['CONTINUOUS', 'ON_OFF_SWITCH'],
        choiceLabel: controlTypeLabel,
      ),
      'min_power_kw': PortalField(
        l10n.hostPortsFieldMinPower,
        initial: '0',
        isNumber: true,
        min: 0,
        max: 100000,
      ),
      'max_power_kw': PortalField(
        l10n.hostPortsFieldMaxPower,
        isNumber: true,
        min: 0,
        minInclusive: false,
        max: 100000,
      ),
    });
    if (!mounted || form == null) return;
    await perform(
      () => _api.addHostPort(stationId, form),
      (result) => currentL10n.hostPortsAddedMessage(
        '${result['port_code'] ?? form['port_code']}',
        portStatusLabel(result['status']),
      ),
    );
  }

  Future<void> _change(PortalRow port, String status) async {
    final l10n = context.l10n;
    final code = '${port['port_code']}';
    final confirmed = await showDialog<ServiceChange>(
      context: context,
      builder: (context) => ServiceStatusDialog(
        title: switch (status) {
          'ACTIVE' => l10n.hostPortsEnableTitle(code),
          'MAINTENANCE' => l10n.hostPortsMaintTitle(code),
          _ => l10n.hostPortsOfflineTitle(code),
        },
        message: status == 'ACTIVE'
            ? l10n.hostPortsEnableBody
            : l10n.hostPortsDisableBody,
        askBackIn: status != 'ACTIVE',
      ),
    );
    if (!mounted || confirmed == null) return;
    final backIn = confirmed.backIn;
    await perform(
      () => _api.changeHostPortStatus(
        (port['port_id'] as num).toInt(),
        status,
        expectedBackAt: backIn == null ? null : DateTime.now().add(backIn),
      ),
      (result) => currentL10n.hostPortsChangedMessage(
        code,
        portStatusLabel('${result['status']}'),
        optimizationLabel(result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WebShell(
      portal: Portal.host,
      route: '/host/ports',
      eyebrow: l10n.portalHostTitle,
      title: l10n.hostPortsTitle,
      simulationLabel: null,
      children: [
        ...operationFeedback,
        dataPane((stations) {
          if (stations.isEmpty) {
            return AppCard(child: MutedText(l10n.hostNoStationsAccount));
          }
          final station = HostStationMemory.pick(stations, widget.stationId);
          if (station == null) {
            return AppCard(
              child: TextButton(
                onPressed: () => context.go('/host/stations'),
                child: Text(l10n.hostStationNotOwnedBack),
              ),
            );
          }
          final stationId = (station['station_id'] as num).toInt();
          final ports = portalRows(station['ports']);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PortalStationPicker(
                stations: stations,
                stationId: stationId,
                onChanged: (id) => context.go('/host/ports?stationId=$id'),
              ),
              const Gap(12),
              Wrap(
                spacing: 12,
                children: [
                  WebBtn(
                    l10n.hostPortsAddButton,
                    primary: true,
                    onTap: working ? null : () => _addPort(stationId),
                  ),
                  WebBtn(
                    l10n.hostPortsViewScheduleButton,
                    onTap: () =>
                        context.go('/host/schedule?stationId=$stationId'),
                  ),
                ],
              ),
              const Gap(12),
              MutedText(l10n.hostPortsReoptNote),
              if (ports.isEmpty) MutedText(l10n.hostPortsEmpty),
              for (final port in ports)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BoldText(
                          '${port['port_code']} · ${port['connector_type']} · '
                          '${portStatusLabel(port['status'])}',
                        ),
                        SourcedValue(
                          '${vnNum(port['min_power_kw'])}–${vnNum(port['max_power_kw'])} kW'
                          ' · ${controlTypeLabel(port['control_type'])}',
                          port['source_type'],
                        ),
                        if (expectedBackLabel(port['expected_back_at'])
                            case final eta?)
                          MutedText(eta),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (port['status'] != 'ACTIVE')
                              TextButton(
                                onPressed: working
                                    ? null
                                    : () => _change(port, 'ACTIVE'),
                                child: Text(l10n.hostPortsActionEnable),
                              ),
                            if (port['status'] != 'MAINTENANCE')
                              TextButton(
                                onPressed: working
                                    ? null
                                    : () => _change(port, 'MAINTENANCE'),
                                child: Text(l10n.hostPortsActionMaint),
                              ),
                            if (port['status'] != 'OFFLINE')
                              TextButton(
                                onPressed: working
                                    ? null
                                    : () => _change(port, 'OFFLINE'),
                                child: Text(l10n.hostPortsActionOffline),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}
