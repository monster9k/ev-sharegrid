import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../data/api.dart';
import '../../widgets/api_content.dart';
import '../../widgets/common.dart';
import '../../widgets/portal_data.dart';
import '../../widgets/web_shell.dart';
import '../admin/admin_common.dart';

class HostStationsScreen extends StatefulWidget {
  const HostStationsScreen({super.key, this.client});
  final ApiClient? client;

  @override
  State<HostStationsScreen> createState() => _HostStationsScreenState();
}

class _HostStationsScreenState extends PortalRowsState<HostStationsScreen> {
  ApiClient get _api => widget.client ?? apiClient;

  @override
  Future<List<PortalRow>> loadRows() => _api.getHostStations();

  Future<void> _create() async {
    final clusters = _api.getClusters();
    final form = await showDialog<PortalRow>(
      context: context,
      builder: (context) => _StationFormDialog(clusters: clusters),
    );
    if (!mounted || form == null) return;
    await perform(
      () => _api.createHostStation(form),
      (result) =>
          'Trạm #${result['station_id']} · '
          '${stationStatusLabel('${result['status']}')}',
    );
  }

  @override
  Widget build(BuildContext context) => WebShell(
    portal: Portal.host,
    route: '/host/stations',
    eyebrow: 'Cổng chủ trạm',
    title: 'Trạm của tôi',
    simulationLabel: null,
    actions: [
      WebBtn(
        'Đăng ký trạm mới',
        primary: true,
        onTap: working ? null : _create,
      ),
    ],
    children: [
      ...operationFeedback,
      dataPane(
        (stations) => Column(
          children: [
            if (stations.isEmpty)
              const AppCard(child: MutedText('Chưa có trạm đăng ký.')),
            for (final station in stations)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: BoldText(
                      '#${station['station_id']} · ${station['name']}',
                    ),
                    subtitle: MutedText(
                      '${station['address']} · '
                      '${stationStatusLabel('${station['status']}')} · '
                      'trần ${station['station_power_kw']} kW',
                    ),
                    trailing: TextButton(
                      onPressed: () => context.go(
                        '/host/ports?stationId=${station['station_id']}',
                      ),
                      child: const Text('Xem cổng'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

/// Vietnamese label for a `charging_station.status`.
String stationStatusLabel(String status) => switch (status) {
  'PENDING' => 'Chờ duyệt',
  'ACTIVE' => 'Đang hoạt động',
  'MAINTENANCE' => 'Bảo trì',
  'OFFLINE' => 'Ngừng hoạt động',
  'REJECTED' => 'Bị từ chối',
  'LOCKED' => 'Bị khóa',
  final other => other,
};

/// Station registration form. Fields mirror `POST /host/stations`; the
/// station starts PENDING until an ADMIN approves it.
class _StationFormDialog extends StatefulWidget {
  const _StationFormDialog({required this.clusters});

  final Future<List<PortalRow>> clusters;

  @override
  State<_StationFormDialog> createState() => _StationFormDialogState();
}

class _StationFormDialogState extends State<_StationFormDialog> {
  static const _vehicleTypes = {
    'ALL': 'Mọi loại xe',
    'CAR': 'Ô tô',
    'MOTORBIKE': 'Xe máy',
  };
  static final _hhmm = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

  final _form = GlobalKey<FormState>();
  final _text = {
    for (final key in [
      'name',
      'address',
      'province',
      'open_time',
      'close_time',
      'station_power_kw',
      'service_fee_vnd',
      'lat',
      'lng',
    ])
      key: TextEditingController(),
  };
  int? _clusterId;
  String _vehicleType = 'ALL';
  bool _is24h = true;

  @override
  void initState() {
    super.initState();
    _text['province']!.text = 'Đà Nẵng';
    _text['service_fee_vnd']!.text = '0';
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _value(String key) => _text[key]!.text.trim();

  Widget _field(
    String key,
    String label, {
    bool number = false,
    bool optional = false,
    String? Function(String value)? check,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: _text[key],
      decoration: InputDecoration(labelText: label),
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (value.isEmpty) return optional ? null : 'Vui lòng nhập giá trị.';
        if (number && num.tryParse(value)?.isFinite != true) {
          return 'Vui lòng nhập số hợp lệ.';
        }
        return check?.call(value);
      },
    ),
  );

  void _submit() {
    if (!_form.currentState!.validate()) return;
    num? number(String key) => num.tryParse(_value(key));
    Navigator.pop<PortalRow>(context, {
      'cluster_id': _clusterId,
      'name': _value('name'),
      'address': _value('address'),
      'province': _value('province'),
      'supported_vehicle_type': _vehicleType,
      'is_24h': _is24h,
      if (!_is24h) ...{
        'open_time': _value('open_time'),
        'close_time': _value('close_time'),
      },
      'station_power_kw': number('station_power_kw'),
      'service_fee_vnd': number('service_fee_vnd'),
      'lat': ?number('lat'),
      'lng': ?number('lng'),
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Đăng ký trạm mới'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: FutureBuilder<List<PortalRow>>(
        future: widget.clusters,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ApiErrorCard(error: snapshot.error!);
          final clusters = snapshot.data;
          if (clusters == null) return const LinearProgressIndicator();
          if (clusters.isEmpty) {
            return const MutedText(
              'Chưa có cụm điều phối nào đang hoạt động. Liên hệ ADMIN.',
            );
          }
          _clusterId ??= (clusters.first['cluster_id'] as num).toInt();
          return Form(key: _form, child: _fields(clusters));
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FutureBuilder<List<PortalRow>>(
        future: widget.clusters,
        builder: (context, snapshot) => FilledButton(
          onPressed: snapshot.data?.isNotEmpty == true ? _submit : null,
          child: const Text('Gửi'),
        ),
      ),
    ],
  );

  Widget _fields(List<PortalRow> clusters) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<int>(
          initialValue: _clusterId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Cụm điều phối'),
          items: [
            for (final cluster in clusters)
              DropdownMenuItem(
                value: (cluster['cluster_id'] as num).toInt(),
                child: Text('${cluster['name']}'),
              ),
          ],
          onChanged: (id) => setState(() => _clusterId = id),
        ),
      ),
      _field('name', 'Tên trạm'),
      _field('address', 'Địa chỉ'),
      _field('province', 'Tỉnh/thành'),
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<String>(
          initialValue: _vehicleType,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Loại xe phục vụ'),
          items: [
            for (final entry in _vehicleTypes.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (value) => setState(() => _vehicleType = value!),
        ),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Mở cửa 24 giờ'),
        value: _is24h,
        onChanged: (value) => setState(() => _is24h = value),
      ),
      if (!_is24h) ...[
        _field(
          'open_time',
          'Giờ mở cửa (HH:MM)',
          check: (value) => _hhmm.hasMatch(value)
              ? null
              : 'Nhập giờ dạng HH:MM, ví dụ 06:00.',
        ),
        _field(
          'close_time',
          'Giờ đóng cửa (HH:MM)',
          check: (value) {
            if (!_hhmm.hasMatch(value)) {
              return 'Nhập giờ dạng HH:MM, ví dụ 22:00.';
            }
            return value == _value('open_time')
                ? 'Giờ đóng phải khác giờ mở (hoặc bật Mở cửa 24 giờ).'
                : null;
          },
        ),
      ],
      _field(
        'station_power_kw',
        'Trần công suất trạm (kW)',
        number: true,
        check: (value) => num.parse(value) > 0
            ? null
            : 'Trần công suất phải lớn hơn 0 (không phải tổng công suất cổng).',
      ),
      _field(
        'service_fee_vnd',
        'Phí dịch vụ (đ/phiên)',
        number: true,
        check: (value) =>
            num.parse(value) >= 0 ? null : 'Phí dịch vụ không được âm.',
      ),
      _field(
        'lat',
        'Vĩ độ · cần khi duyệt trạm',
        number: true,
        optional: true,
        check: (value) => num.parse(value).abs() <= 90
            ? (_value('lng').isEmpty ? 'Nhập cả kinh độ.' : null)
            : 'Vĩ độ trong khoảng -90…90.',
      ),
      _field(
        'lng',
        'Kinh độ · cần khi duyệt trạm',
        number: true,
        optional: true,
        check: (value) => num.parse(value).abs() <= 180
            ? (_value('lat').isEmpty ? 'Nhập cả vĩ độ.' : null)
            : 'Kinh độ trong khoảng -180…180.',
      ),
    ],
  );
}
