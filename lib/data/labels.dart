String _code(Object? value) => (value ?? '').toString().trim().toUpperCase();

String requestStatusLabel(Object? status) => switch (_code(status)) {
  'PENDING' => 'Chờ xếp lịch',
  'SCHEDULED' => 'Đã xếp lịch',
  'CONFIRMED' => 'Đã xác nhận',
  'CHARGING' => 'Đang sạc',
  'DONE' || 'COMPLETED' => 'Hoàn tất',
  'CANCELLED' => 'Đã hủy',
  'FAILED' => 'Thất bại',
  'NO_SHOW' => 'Không đến',
  '' => '—',
  final other => other,
};

String stationStatusLabel(Object? status) => switch (_code(status)) {
  'PENDING' => 'Chờ duyệt',
  'ACTIVE' => 'Đang hoạt động',
  'MAINTENANCE' => 'Bảo trì',
  'OFFLINE' => 'Ngừng hoạt động',
  'REJECTED' => 'Bị từ chối',
  'LOCKED' => 'Bị khóa',
  '' => '—',
  final other => other,
};

String portStatusLabel(Object? status) => switch (_code(status)) {
  'ACTIVE' => 'Hoạt động',
  'MAINTENANCE' => 'Bảo trì',
  'OFFLINE' => 'Ngừng hoạt động',
  '' => '—',
  final other => other,
};

String clusterStatusLabel(Object? status) => switch (_code(status)) {
  'ACTIVE' => 'Đang hoạt động',
  'INACTIVE' => 'Ngừng hoạt động',
  'PLANNED' => 'Đang lên kế hoạch',
  '' => '—',
  final other => other,
};

String sessionStatusLabel(Object? status) => switch (_code(status)) {
  'IN_PROGRESS' || 'CHARGING' => 'Đang sạc',
  'COMPLETED' || 'DONE' => 'Hoàn tất',
  'STOPPED' => 'Đã dừng',
  'FAILED' => 'Thất bại',
  '' => '—',
  final other => other,
};

String jobStatusLabel(Object? status) => switch (_code(status)) {
  'QUEUED' => 'Đang chờ',
  'RUNNING' => 'Đang giải',
  'COMPLETED' => 'Hoàn tất',
  'FAILED' => 'Lỗi',
  'SUPERSEDED' => 'Bị lượt mới thay',
  'DEAD' => 'Bỏ qua sau nhiều lần lỗi',
  'PENDING' => 'Chờ xử lý',
  'PROCESSED' => 'Đã xử lý',
  '' => '—',
  final other => other,
};

String solverStatusHint(Object? status) => switch (_code(status)) {
  'OPTIMAL' => 'Tối ưu trong mô hình',
  'FEASIBLE' => 'Hợp lệ, chưa chứng minh tối ưu',
  'FALLBACK' => 'Dùng lịch dự phòng LLF',
  'INFEASIBLE' => 'Không xếp đủ theo ràng buộc',
  'ERROR' => 'Lỗi, không phát lệnh',
  _ => '',
};

String controlTypeLabel(Object? value) => switch (_code(value)) {
  'CONTINUOUS' => 'Điều chỉnh liên tục',
  'ON_OFF_SWITCH' => 'Bật/tắt',
  '' => '—',
  final other => other,
};

String dayTypeLabel(Object? value) => switch (_code(value)) {
  'MON_SAT' => 'Thứ 2 – Thứ 7',
  'SUNDAY' => 'Chủ nhật',
  'HOLIDAY' => 'Ngày lễ',
  'WEEKDAY' => 'Ngày thường',
  'WEEKEND' => 'Cuối tuần',
  '' => '—',
  final other => other,
};

String tariffBandLabel(Object? value) => switch (_code(value)) {
  'OFF_PEAK' => 'Thấp điểm',
  'NORMAL' => 'Bình thường',
  'PEAK' => 'Cao điểm',
  '' => '—',
  final other => other,
};

String forecastModelLabel(Object? value) => switch (_code(value)) {
  'BEST' => 'Tốt nhất đã huấn luyện',
  'HOURLY_MEAN' => 'Trung bình theo giờ',
  'RANDOM_FOREST' => 'Random Forest',
  'XGBOOST' => 'XGBoost',
  '' => '—',
  final other => other,
};

String vehicleTypeLabel(Object? value) => switch (_code(value)) {
  'CAR' => 'Ô tô',
  'MOTORBIKE' => 'Xe máy',
  'BOTH' => 'Ô tô và xe máy',
  '' => '—',
  final other => other,
};

String sourceTypeLabel(Object? value) => switch (_code(value)) {
  'REAL' => 'Thực tế',
  'SURVEY' => 'Khảo sát',
  'SIMULATED' => 'Mô phỏng',
  '' => '—',
  final other => other,
};

String requestRef(Object? id) => 'Yêu cầu #${id ?? '—'}';

String sessionRef(Object? id) => 'Phiên sạc #${id ?? '—'}';

String optionKindLabel(Object? kind) => switch (_code(kind)) {
  'AI_RECOMMENDED' => 'AI đề xuất',
  'CHARGE_NOW' => 'Sạc ngay',
  'EARLIEST_FINISH' => 'Xong sớm nhất',
  'CUSTOM' => 'Tự chọn giờ',
  '' => 'AI đề xuất',
  final other => other,
};

String optionCardBadge(Object? kind) => switch (_code(kind)) {
  'AI_RECOMMENDED' => 'AI đề xuất · Rẻ nhất',
  'CHARGE_NOW' => 'Sạc ngay khi cắm',
  'EARLIEST_FINISH' => 'Xong sớm nhất',
  'CUSTOM' => 'Tự chọn giờ',
  '' => 'AI đề xuất',
  final other => other,
};

String optionCardBadgeWithMatches(Object? kind, Iterable<Object?> alsoMatches) {
  final primary = _code(kind);
  final seen = <String>{if (primary.isNotEmpty) primary};
  final extras = <String>[];
  for (final item in alsoMatches) {
    final code = _code(item);
    if (code.isNotEmpty && seen.add(code)) {
      extras.add(code);
    }
  }
  if (extras.isEmpty) return optionCardBadge(kind);
  return [
    optionKindLabel(kind),
    for (final code in extras) optionKindLabel(code),
  ].join(' · ');
}

String optionSourceBadge(Object? kind) => switch (_code(kind)) {
  'AI_RECOMMENDED' || '' => 'AI đề xuất',
  'CHARGE_NOW' => 'Bạn chọn: Sạc ngay',
  'EARLIEST_FINISH' => 'Bạn chọn: Xong sớm nhất',
  'CUSTOM' => 'Bạn chọn: Tự chọn giờ',
  final other => 'Bạn chọn: $other',
};
