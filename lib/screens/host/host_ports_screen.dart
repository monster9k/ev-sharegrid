import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../data/charging_time.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import '../admin/admin_common.dart';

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
    final form = await askPortalFields(context, 'Thêm cổng sạc', const {
      'port_code': PortalField('Mã cổng'),
      'connector_type': PortalField(
        'Đầu nối',
        choices: ['CCS2', 'Type2', 'CHAdeMO', 'AC_HOME'],
      ),
      'control_type': PortalField(
        'Kiểu điều khiển',
        choices: ['CONTINUOUS', 'ON_OFF_SWITCH'],
      ),
      'min_power_kw': PortalField(
        'Công suất nhỏ nhất (kW)',
        initial: '0',
        isNumber: true,
      ),
      'max_power_kw': PortalField('Công suất lớn nhất (kW)', isNumber: true),
    });
    if (!mounted || form == null) return;
    await perform(
      () => _api.addHostPort(stationId, form),
      (result) => 'Cổng #${result['port_id']} · ${result['status']}',
    );
  }

  Future<void> _change(PortalRow port, String status) async {
    final confirmed = await showDialog<_PortChange>(
      context: context,
      builder: (context) =>
          _PortChangeDialog(portCode: '${port['port_code']}', status: status),
    );
    if (!mounted || confirmed == null) return;
    final backIn = confirmed.backIn;
    await perform(
      () => _api.changeHostPortStatus(
        (port['port_id'] as num).toInt(),
        status,
        expectedBackAt: backIn == null ? null : DateTime.now().add(backIn),
      ),
      (result) =>
          'Cổng ${port['port_code']} · ${result['status']} · ${optimizationLabel(result)}',
    );
  }

  static String? _expectedBack(PortalRow port) {
    final raw = port['expected_back_at'];
    final instant = raw is String ? DateTime.tryParse(raw) : null;
    if (instant == null) return null;
    final local = vietnamWallTime(instant);
    return 'Dự kiến hoạt động lại ${formatVietnamTime(instant)} '
        '${formatChargingDate(local)}';
  }

  @override
  Widget build(BuildContext context) => WebShell(
    portal: Portal.host,
    route: '/host/ports',
    eyebrow: 'Cổng chủ trạm',
    title: 'Cổng sạc và bảo trì',
    simulationLabel: null,
    children: [
      ...operationFeedback,
      dataPane((stations) {
        if (stations.isEmpty) {
          return const AppCard(
            child: MutedText('Chưa có trạm của tài khoản này.'),
          );
        }
        final station = widget.stationId == null
            ? stations.first
            : stations
                  .where((row) => row['station_id'] == widget.stationId)
                  .firstOrNull;
        if (station == null) {
          return AppCard(
            child: TextButton(
              onPressed: () => context.go('/host/stations'),
              child: const Text(
                'Trạm không thuộc tài khoản này · Quay về danh sách',
              ),
            ),
          );
        }
        final stationId = (station['station_id'] as num).toInt();
        final ports = portalRows(station['ports']);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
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
                  'Thêm cổng',
                  primary: true,
                  onTap: working ? null : () => _addPort(stationId),
                ),
                WebBtn(
                  'Xem lịch trạm',
                  onTap: () =>
                      context.go('/host/schedule?stationId=$stationId'),
                ),
              ],
            ),
            const Gap(12),
            const MutedText(
              'Đổi trạng thái cổng sẽ tối ưu lại lịch của cả cụm.',
            ),
            if (ports.isEmpty) const MutedText('Trạm chưa có cổng.'),
            for (final port in ports)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BoldText(
                        '${port['port_code']} · ${port['connector_type']} · ${port['status']}',
                      ),
                      MutedText(
                        '${port['min_power_kw']}–${port['max_power_kw']} kW',
                      ),
                      if (_expectedBack(port) case final eta?) MutedText(eta),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (port['status'] != 'ACTIVE')
                            TextButton(
                              onPressed: working
                                  ? null
                                  : () => _change(port, 'ACTIVE'),
                              child: const Text('Bật lại cổng'),
                            ),
                          if (port['status'] != 'MAINTENANCE')
                            TextButton(
                              onPressed: working
                                  ? null
                                  : () => _change(port, 'MAINTENANCE'),
                              child: const Text('Đưa vào bảo trì'),
                            ),
                          if (port['status'] != 'OFFLINE')
                            TextButton(
                              onPressed: working
                                  ? null
                                  : () => _change(port, 'OFFLINE'),
                              child: const Text('Ngừng cổng'),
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

class _PortChange {
  const _PortChange(this.backIn);

  /// Time until the port is expected back; null when unknown or ACTIVE.
  final Duration? backIn;
}

/// Asks before a port change, because it re-optimizes the whole cluster.
/// Taking a port down may also give the expected time it comes back.
class _PortChangeDialog extends StatefulWidget {
  const _PortChangeDialog({required this.portCode, required this.status});

  final String portCode;
  final String status;

  @override
  State<_PortChangeDialog> createState() => _PortChangeDialogState();
}

class _PortChangeDialogState extends State<_PortChangeDialog> {
  static const _backIn = <String, Duration?>{
    'Chưa rõ': null,
    'Sau 1 giờ': Duration(hours: 1),
    'Sau 2 giờ': Duration(hours: 2),
    'Sau 4 giờ': Duration(hours: 4),
    'Sau 1 ngày': Duration(days: 1),
  };
  String _choice = _backIn.keys.first;

  String get _action => switch (widget.status) {
    'ACTIVE' => 'Bật lại cổng ${widget.portCode}',
    'MAINTENANCE' => 'Đưa cổng ${widget.portCode} vào bảo trì',
    _ => 'Ngừng cổng ${widget.portCode}',
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('$_action?'),
    content: SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.status == 'ACTIVE'
                ? 'Cổng sẽ nhận xe trở lại. Thao tác này tối ưu lại lịch của '
                      'cả cụm và có thể đổi lịch của người dùng khác.'
                : 'Lịch tương lai trên cổng này được chuyển sang cổng khác nếu '
                      'còn; nếu không, người dùng bị thiếu điện sẽ được báo. '
                      'Thao tác này tối ưu lại lịch của cả cụm.',
          ),
          if (widget.status != 'ACTIVE') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _choice,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Dự kiến hoạt động lại',
              ),
              items: [
                for (final label in _backIn.keys)
                  DropdownMenuItem(value: label, child: Text(label)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _choice = value);
              },
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Quay lại'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          _PortChange(widget.status == 'ACTIVE' ? null : _backIn[_choice]),
        ),
        child: const Text('Xác nhận'),
      ),
    ],
  );
}
