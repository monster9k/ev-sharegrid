// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'EV ShareGrid';

  @override
  String get languageSectionTitle => 'Ngôn ngữ / Language';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get languageEnglish => 'English';

  @override
  String get commonCancel => 'Hủy';

  @override
  String get commonSave => 'Lưu';

  @override
  String get commonSaveChanges => 'Lưu thay đổi';

  @override
  String get commonSaving => 'Đang lưu…';

  @override
  String get commonSubmit => 'Gửi';

  @override
  String get commonConfirm => 'Xác nhận';

  @override
  String get commonClose => 'Đóng';

  @override
  String get commonRetry => 'Thử lại';

  @override
  String get commonRefresh => 'Làm mới';

  @override
  String get commonSignIn => 'Đăng nhập';

  @override
  String get commonSignOut => 'Đăng xuất';

  @override
  String get commonBack => 'Quay lại';

  @override
  String get commonDelete => 'Xóa';

  @override
  String get commonEdit => 'Chỉnh sửa';

  @override
  String get commonAdd => 'Thêm';

  @override
  String get commonAll => 'Tất cả';

  @override
  String get commonSimTag => 'Mô phỏng';

  @override
  String get commonSimulatedData => 'Dữ liệu mô phỏng';

  @override
  String get commonIllustration => 'Minh hoạ';

  @override
  String get commonScrollHorizontalHint => 'Kéo ngang để xem đủ các cột →';

  @override
  String get commonNone => '—';

  @override
  String get apiErrUnauthorized =>
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get apiErrForbidden =>
      'Tài khoản không có quyền thực hiện thao tác này.';

  @override
  String get apiErrNotFound => 'Không tìm thấy dữ liệu cần mở.';

  @override
  String get apiErrTimeout => 'Máy chủ phản hồi quá lâu. Vui lòng thử lại.';

  @override
  String get apiErrConflict =>
      'Dữ liệu vừa thay đổi. Vui lòng tải lại rồi thử lại.';

  @override
  String get apiErrTooLarge => 'Dữ liệu gửi lên quá lớn.';

  @override
  String get apiErrInvalid => 'Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.';

  @override
  String get apiErrRateLimit =>
      'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.';

  @override
  String get apiErrServer => 'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.';

  @override
  String get apiErrGeneric => 'Yêu cầu chưa thực hiện được. Vui lòng thử lại.';

  @override
  String get apiErrConnectFallback =>
      'Không thể kết nối máy chủ. Vui lòng thử lại.';

  @override
  String get apiErrLoadFallback => 'Không thể tải dữ liệu từ máy chủ.';

  @override
  String get apiErrSessionChanged => 'Phiên đã thay đổi.';

  @override
  String get apiErrInvalidAccessToken => 'API không trả access_token hợp lệ.';

  @override
  String get apiErrSaveSessionFailed => 'Không thể lưu phiên đăng nhập.';

  @override
  String apiErrInvalidList(Object key) {
    return 'Máy chủ không trả danh sách $key hợp lệ.';
  }

  @override
  String get apiErrInvalidStationData =>
      'API chi tiết trạm không trả object data hợp lệ.';

  @override
  String get apiErrRequestFailed => 'Yêu cầu API thất bại.';

  @override
  String get apiErrInvalidJsonObject =>
      'API trả dữ liệu không đúng định dạng JSON object.';

  @override
  String get benchmarkErrRequestCount =>
      'request_count phải là số nguyên dương.';

  @override
  String benchmarkRepeatLabel(Object repeat) {
    return 'Lượt $repeat';
  }

  @override
  String benchmarkErrJsonObject(Object field) {
    return '$field phải là một đối tượng JSON.';
  }

  @override
  String benchmarkErrJsonList(Object field) {
    return '$field phải là một danh sách JSON.';
  }

  @override
  String get benchmarkErrAlgorithmList =>
      'actual_algorithms phải là một danh sách.';

  @override
  String benchmarkErrMissingField(Object field) {
    return 'Thiếu hoặc sai định dạng $field.';
  }

  @override
  String get jobPollerTempError => 'Bộ lập lịch tạm lỗi.';

  @override
  String jobPollerRetryAt(Object message, Object time) {
    return '$message Máy chủ sẽ thử lại lúc $time.';
  }

  @override
  String jobPollerStatusRetry(Object message) {
    return 'Chưa đọc được trạng thái, đang thử lại… ($message)';
  }

  @override
  String get jobPollerConnectionLost =>
      'Mất kết nối tới máy chủ, đang thử lại…';

  @override
  String get locationServiceDisabled =>
      'Định vị trên máy đang tắt. Hãy bật định vị rồi thử lại.';

  @override
  String get locationPermissionDenied => 'Bạn chưa cấp quyền vị trí cho app.';

  @override
  String get locationPermissionForever =>
      'Quyền vị trí đang bị chặn. Hãy mở lại trong Cài đặt của máy.';

  @override
  String get locationUnavailable =>
      'Không lấy được vị trí hiện tại. Hãy thử lại.';

  @override
  String get plateCarExamples => 'Ô tô: 43A-123.45 hoặc 43A-1234';

  @override
  String get plateMotorbikeExamples => 'Xe máy: 43-B1 123.45 hoặc 43-B1 1234';

  @override
  String get plateErrRequired => 'Vui lòng nhập biển số xe.';

  @override
  String get plateVehicleCar => 'ô tô';

  @override
  String get plateVehicleMotorbike => 'xe máy';

  @override
  String get plateVehicleGeneric => 'xe';

  @override
  String plateErrInvalid(Object vehicleLabel, Object examples) {
    return 'Biển số $vehicleLabel không hợp lệ. Ví dụ đúng: $examples.';
  }

  @override
  String get statusRequestPending => 'Chờ xếp lịch';

  @override
  String get statusRequestScheduled => 'Đã xếp lịch';

  @override
  String get statusRequestConfirmed => 'Đã xác nhận';

  @override
  String get statusRequestCharging => 'Đang sạc';

  @override
  String get statusRequestDone => 'Hoàn tất';

  @override
  String get statusRequestCancelled => 'Đã hủy';

  @override
  String get statusRequestFailed => 'Thất bại';

  @override
  String get statusRequestNoShow => 'Không đến';

  @override
  String get statusStationPending => 'Chờ duyệt';

  @override
  String get statusStationActive => 'Đang hoạt động';

  @override
  String get statusStationMaintenance => 'Bảo trì';

  @override
  String get statusStationOffline => 'Ngừng hoạt động';

  @override
  String get statusStationRejected => 'Bị từ chối';

  @override
  String get statusStationLocked => 'Bị khóa';

  @override
  String get statusPortActive => 'Hoạt động';

  @override
  String get statusPortMaintenance => 'Bảo trì';

  @override
  String get statusPortOffline => 'Ngừng hoạt động';

  @override
  String get statusPortOccupied => 'Đang bị chiếm';

  @override
  String get statusClusterActive => 'Đang hoạt động';

  @override
  String get statusClusterInactive => 'Ngừng hoạt động';

  @override
  String get statusClusterPlanned => 'Đang lên kế hoạch';

  @override
  String get statusSessionCharging => 'Đang sạc';

  @override
  String get statusSessionDone => 'Hoàn tất';

  @override
  String get statusSessionStopped => 'Đã dừng';

  @override
  String get statusSessionFailed => 'Thất bại';

  @override
  String get statusJobQueued => 'Đang chờ';

  @override
  String get statusJobRunning => 'Đang giải';

  @override
  String get statusJobCompleted => 'Hoàn tất';

  @override
  String get statusJobFailed => 'Lỗi';

  @override
  String get statusJobSuperseded => 'Bị lượt mới thay';

  @override
  String get statusJobDead => 'Bỏ qua sau nhiều lần lỗi';

  @override
  String get statusJobPending => 'Chờ xử lý';

  @override
  String get statusJobProcessed => 'Đã xử lý';

  @override
  String get solverHintOptimal => 'Tối ưu trong mô hình';

  @override
  String get solverHintFeasible => 'Hợp lệ, chưa chứng minh tối ưu';

  @override
  String get solverHintFallback => 'Dùng lịch dự phòng LLF';

  @override
  String get solverHintInfeasible => 'Không xếp đủ theo ràng buộc';

  @override
  String get solverHintError => 'Lỗi, không phát lệnh';

  @override
  String get controlContinuous => 'Điều chỉnh liên tục';

  @override
  String get controlOnOff => 'Bật/tắt';

  @override
  String get dayTypeMonSat => 'Thứ 2 – Thứ 7';

  @override
  String get dayTypeSunday => 'Chủ nhật';

  @override
  String get dayTypeHoliday => 'Ngày lễ';

  @override
  String get dayTypeWeekday => 'Ngày thường';

  @override
  String get dayTypeWeekend => 'Cuối tuần';

  @override
  String get tariffOffPeak => 'Thấp điểm';

  @override
  String get tariffNormal => 'Bình thường';

  @override
  String get tariffPeak => 'Cao điểm';

  @override
  String get forecastBest => 'Tốt nhất đã huấn luyện';

  @override
  String get forecastHourlyMean => 'Trung bình theo giờ';

  @override
  String get vehicleTypeCar => 'Ô tô';

  @override
  String get vehicleTypeMotorbike => 'Xe máy';

  @override
  String get vehicleTypeBoth => 'Ô tô và xe máy';

  @override
  String get sourceReal => 'Thực tế';

  @override
  String get sourceSurvey => 'Khảo sát';

  @override
  String get sourceSimulated => 'Mô phỏng';

  @override
  String refRequest(Object id) {
    return 'Yêu cầu #$id';
  }

  @override
  String refSession(Object id) {
    return 'Phiên sạc #$id';
  }

  @override
  String get optionKindAi => 'AI đề xuất';

  @override
  String get optionKindChargeNow => 'Sạc ngay';

  @override
  String get optionKindEarliest => 'Xong sớm nhất';

  @override
  String get optionKindCustom => 'Tự chọn giờ';

  @override
  String get optionBadgeAi => 'AI đề xuất · Rẻ nhất';

  @override
  String get optionBadgeChargeNow => 'Sạc ngay khi cắm';

  @override
  String get optionBadgeEarliest => 'Xong sớm nhất';

  @override
  String get optionBadgeCustom => 'Tự chọn giờ';

  @override
  String optionSourceUser(Object label) {
    return 'Bạn chọn: $label';
  }

  @override
  String get navHome => 'Trang chủ';

  @override
  String get navMap => 'Bản đồ';

  @override
  String get navSmart => 'Thông minh';

  @override
  String get navBookings => 'Lịch đặt';

  @override
  String get navProfile => 'Cá nhân';

  @override
  String get hostNavStations => 'Trạm của tôi';

  @override
  String get hostNavPorts => 'Cổng sạc & bảo trì';

  @override
  String get hostNavSchedule => 'Lịch sạc tại trạm';

  @override
  String get hostNavReport => 'Báo cáo tháng';

  @override
  String get adminNavClusters => 'Cụm điều phối';

  @override
  String get adminNavReview => 'Duyệt trạm';

  @override
  String get adminNavTariff => 'Biểu giá điện';

  @override
  String get adminNavSolver => 'Giám sát solver';

  @override
  String get adminNavBenchmark => 'Mô phỏng & Benchmark';

  @override
  String get adminNavForecast => 'Dự báo nhu cầu (thử nghiệm)';

  @override
  String get adminNavAudit => 'Audit log';

  @override
  String get portalHostTitle => 'Cổng chủ trạm';

  @override
  String get portalAdminTitle => 'Quản trị';

  @override
  String get portalHostSubtitle => 'Cổng chủ trạm (HOST)';

  @override
  String get portalAdminSubtitle => 'Bảng quản trị (ADMIN)';

  @override
  String get portalHostAvatar => 'CT';

  @override
  String get portalAdminAvatar => 'QT';

  @override
  String get portalHostFallbackName => 'Chủ trạm';

  @override
  String get portalAdminFallbackName => 'Quản trị viên';

  @override
  String get portalOpenUserApp => 'Mở app người dùng';

  @override
  String get chartNoTariffSemantics => 'Chưa có biểu giá theo giờ';

  @override
  String get chartTariffSemantics => 'Biểu giá theo giờ từ máy chủ';

  @override
  String chartSlotScheduleSemantics(Object ticks) {
    return 'Biểu đồ lịch sạc theo slot 15 phút, trục giờ $ticks';
  }

  @override
  String get chartFreeGraceLegend => 'Thời gian rời cổng miễn phí';

  @override
  String get chartLineDefaultSemantics => 'Biểu đồ đường';

  @override
  String get locationPickerTitle => 'Chọn vị trí trạm';

  @override
  String get locationPickerHint => 'Chạm vào bản đồ để đặt vị trí trạm.';

  @override
  String get locationPickerEmpty => 'Chưa chọn vị trí.';

  @override
  String locationPickerCoords(Object lat, Object lng) {
    return 'Vĩ độ $lat · Kinh độ $lng';
  }

  @override
  String get locationPickerUseButton => 'Dùng vị trí này';

  @override
  String portalOptDone(Object detail) {
    return 'Đã tối ưu lại lịch cụm ($detail)';
  }

  @override
  String get portalOptQueued => 'Đã gửi tối ưu lại lịch cụm';

  @override
  String get portalOptNotNeeded => 'Không cần tối ưu lại lịch';

  @override
  String get portalOptWaiting => 'Đang chờ máy chủ tối ưu lại lịch';

  @override
  String portalFieldRequired(Object field) {
    return 'Vui lòng nhập $field.';
  }

  @override
  String portalFieldMinLength(Object field, Object min) {
    return '$field cần ít nhất $min ký tự.';
  }

  @override
  String portalFieldMustBeNumber(Object field) {
    return '$field phải là số.';
  }

  @override
  String portalFieldMustBeInteger(Object field) {
    return '$field phải là số nguyên.';
  }

  @override
  String portalFieldMinInclusive(Object field, Object min) {
    return '$field phải từ $min trở lên.';
  }

  @override
  String portalFieldMinExclusive(Object field, Object min) {
    return '$field phải lớn hơn $min.';
  }

  @override
  String portalFieldMax(Object field, Object max) {
    return '$field không được lớn hơn $max.';
  }

  @override
  String get portalStationPickerLabel => 'Trạm (gõ tên để tìm)';

  @override
  String get sourceBadgeVerified => 'Xác nhận';

  @override
  String get sourceBadgeListed => 'Niêm yết';

  @override
  String get sourceBadgeAssumed => 'Giả định';

  @override
  String get sourceBadgeSimulated => 'Mô phỏng';

  @override
  String get sourceBadgeConfig => 'Cấu hình';

  @override
  String get sourceBadgeUnknown => 'Chưa rõ';

  @override
  String get sourceBadgeHostDeclared => 'Chủ trạm khai';

  @override
  String stationSourcePowerCap(Object kw) {
    return 'Trần trạm $kw kW';
  }

  @override
  String get stationSourceOpen24h => 'Mở 24h';

  @override
  String stationSourceOpenRange(Object open, Object close) {
    return 'Mở $open–$close';
  }

  @override
  String stationSourcePorts(Object count) {
    return 'Cổng: $count';
  }

  @override
  String stationSourcePortsWithActive(Object count, Object active) {
    return 'Cổng: $count ($active hoạt động)';
  }

  @override
  String get stationSourceCoordinates => 'Tọa độ';

  @override
  String get stationSourceCoordinatesMissing => 'Tọa độ: chưa có';

  @override
  String get stationSourceApproved => 'Đã duyệt';

  @override
  String get slotGridEmpty => 'Trạm chưa có lịch được phân bổ.';

  @override
  String slotGridTooltip(Object port, Object requestId, Object kw) {
    return 'Cổng $port · yêu cầu #$requestId · $kw kW';
  }

  @override
  String get slotGridHint =>
      'Mỗi ô là một slot 15 phút; màu đậm hơn là công suất cao hơn. Chạm hoặc rê chuột vào ô để xem yêu cầu.';

  @override
  String get notFoundTitle => 'Không tìm thấy trang';

  @override
  String notFoundBody(Object path) {
    return 'Địa chỉ \"$path\" không có trong ứng dụng. Có thể liên kết đã cũ hoặc gõ sai.';
  }

  @override
  String get notFoundGoHome => 'Về trang chính';

  @override
  String get onboardingTitle1 => 'Tìm trạm sạc khắp Đà Nẵng';

  @override
  String get onboardingTitle2 => 'Sạc đúng giờ, trả ít tiền hơn';

  @override
  String get onboardingTitle3 => 'Chia sẻ trụ sạc, cùng giảm tải lưới điện';

  @override
  String get onboardingBody1 =>
      'Trạm công cộng và điểm sạc chia sẻ của người dân trên cùng một bản đồ, xem cổng trống, công suất và giá trước khi đi.';

  @override
  String get onboardingBody2 =>
      'Cho biết pin hiện tại và giờ cần xe. Hệ thống xếp lịch vào khung giờ giá thấp, không vượt trần công suất trạm, và xe vẫn đủ pin trước giờ lấy.';

  @override
  String get onboardingBody3 =>
      'Có trụ sạc ở nhà hoặc cửa hàng? Mở cho cộng đồng vào giờ rảnh, tự đặt giá và nhận thêm thu nhập.';

  @override
  String get onboardingSkip => 'Bỏ qua';

  @override
  String get onboardingStart => 'Bắt đầu';

  @override
  String get onboardingContinue => 'Tiếp tục';

  @override
  String get onboardingAlreadyHaveAccount => 'Tôi đã có tài khoản';

  @override
  String get onboardingTagAvailable => '60 kW · 2 trống';

  @override
  String get onboardingTagFull => 'Hết cổng';

  @override
  String get onboardingMapSea => 'BIỂN MỸ KHÊ';

  @override
  String get onboardingMapRiver => 'SÔNG HÀN';

  @override
  String get onboardingGoodHoursTitle => 'Giờ sạc tốt hôm nay';

  @override
  String get onboardingAvoidPeakTitle => 'Tránh khung giờ cao điểm';

  @override
  String get onboardingClusterTariffNote => 'Giá theo biểu giá của cụm';

  @override
  String get onboardingNodeHome => 'Nhà riêng';

  @override
  String get onboardingNodeShop => 'Cửa hàng';

  @override
  String get onboardingNodeApartment => 'Chung cư';

  @override
  String get onboardingNodeParking => 'Bãi đỗ';

  @override
  String get loginDemoDriver => 'Tài xế';

  @override
  String get loginDemoHost => 'Chủ trạm';

  @override
  String get loginDemoAdmin => 'Quản trị';

  @override
  String get loginErrNameLength => 'Họ tên cần từ 1 đến 100 ký tự.';

  @override
  String get loginErrEmailInvalid => 'Địa chỉ email không hợp lệ.';

  @override
  String get loginErrPasswordLength => 'Mật khẩu cần từ 8 đến 128 ký tự.';

  @override
  String get loginErrPasswordMismatch => 'Hai mật khẩu chưa khớp.';

  @override
  String get loginErrPasswordRequired => 'Vui lòng nhập mật khẩu.';

  @override
  String get loginErrWrongCredentials => 'Email hoặc mật khẩu không đúng.';

  @override
  String get loginErrNetwork =>
      'Không thể kết nối máy chủ. Hãy kiểm tra kết nối và thử lại.';

  @override
  String get loginErrInvalidData => 'Máy chủ trả dữ liệu không hợp lệ.';

  @override
  String get loginErrActionFailed =>
      'Chưa thể hoàn tất thao tác. Vui lòng thử lại.';

  @override
  String get loginActionCreatedAccount => 'Đã tạo tài khoản';

  @override
  String get loginActionAuthenticated => 'Đã xác thực';

  @override
  String loginProfileLoadFailed(Object action, Object message) {
    return '$action nhưng chưa tải được hồ sơ. $message';
  }

  @override
  String get loginWelcome => 'Chào mừng đến\nEV ShareGrid';

  @override
  String get loginSubtitle => 'Mạng lưới sạc xe điện của người Đà Nẵng';

  @override
  String get loginTabRegister => 'Đăng ký';

  @override
  String get loginSessionExpired => 'Phiên đăng nhập đã hết hạn';

  @override
  String get loginFieldFullName => 'Họ tên';

  @override
  String get loginFieldEmail => 'Email';

  @override
  String get loginFieldPassword => 'Mật khẩu';

  @override
  String get loginFieldConfirmPassword => 'Nhập lại mật khẩu';

  @override
  String get loginShowPassword => 'Hiện mật khẩu';

  @override
  String get loginHidePassword => 'Ẩn mật khẩu';

  @override
  String get loginSubmitting => 'Đang gửi…';

  @override
  String get loginCreateAccount => 'Tạo tài khoản';

  @override
  String get loginEnterApp => 'Vào ứng dụng';

  @override
  String get loginSessionHintWeb =>
      'Phiên đăng nhập được khôi phục khi tải lại trang.';

  @override
  String get loginSessionHintApp =>
      'Phiên đăng nhập được giữ khi mở lại ứng dụng.';

  @override
  String get loginDemoTitle => 'Đăng nhập nhanh (Demo)';

  @override
  String get profileTitle => 'Tài khoản';

  @override
  String get profileSignInPrompt => 'Đăng nhập để xem thông tin tài khoản.';

  @override
  String get profileEditTitle => 'Chỉnh sửa hồ sơ';

  @override
  String get profileFieldFullName => 'Họ và tên';

  @override
  String get profileErrFullNameRequired => 'Vui lòng nhập họ và tên';

  @override
  String get profileFieldPhone => 'Số điện thoại';

  @override
  String get profilePhoneHint => 'Ví dụ: 0901234567';

  @override
  String get profileUpdated => 'Cập nhật hồ sơ thành công!';

  @override
  String get profileChangePasswordTitle => 'Đổi mật khẩu';

  @override
  String get profileFieldCurrentPassword => 'Mật khẩu hiện tại';

  @override
  String get profileErrCurrentPasswordRequired =>
      'Vui lòng nhập mật khẩu hiện tại';

  @override
  String get profileFieldNewPassword => 'Mật khẩu mới';

  @override
  String get profilePasswordHelper => 'Từ 8 đến 128 ký tự';

  @override
  String get profileErrNewPasswordLength =>
      'Mật khẩu mới cần từ 8 đến 128 ký tự.';

  @override
  String get profileFieldConfirmNewPassword => 'Xác nhận mật khẩu mới';

  @override
  String get profileErrConfirmMismatch => 'Mật khẩu xác nhận không khớp';

  @override
  String get profileChangingPassword => 'Đang đổi…';

  @override
  String get profilePasswordChanged => 'Đổi mật khẩu thành công!';

  @override
  String get profileManageVehicles => 'Quản lý xe';

  @override
  String get profileNotifications => 'Thông báo';

  @override
  String get homeCityDaNang => 'Đà Nẵng';

  @override
  String get homeGreetingGeneric => 'Chào bạn';

  @override
  String homeGreetingNamed(Object name) {
    return 'Chào $name';
  }

  @override
  String homeNotificationsUnread(int count) {
    return 'Thông báo ($count chưa đọc)';
  }

  @override
  String get homeTariffTitle => 'Khung giờ biểu giá';

  @override
  String homeCurrentHour(Object hour) {
    return 'Hiện tại: ${hour}h';
  }

  @override
  String get homeTariffLoadFailed => 'Chưa tải được biểu giá từ máy chủ.';

  @override
  String get homeActionBook => 'Đặt lịch';

  @override
  String get homeActionSchedule => 'Lịch';

  @override
  String get homeActionMyVehicles => 'Xe của tôi';

  @override
  String get homeActiveStations => 'Trạm đang hoạt động';

  @override
  String get homeViewMap => 'Xem bản đồ';

  @override
  String get homeNoActiveStations => 'Chưa có trạm đang hoạt động.';

  @override
  String get homeStationFallback => 'Trạm sạc';

  @override
  String get homeLatestSchedule => 'Lịch gần nhất';

  @override
  String get homeSignInForSchedules =>
      'Đăng nhập bằng tài khoản User để xem lịch sạc.';

  @override
  String get homeNoSchedules => 'Chưa có lịch sạc.';

  @override
  String homeChargeSpan(Object start, Object end) {
    return 'Sạc $start–$end';
  }

  @override
  String homePortLabel(Object port) {
    return 'Cổng $port';
  }

  @override
  String get garageTitle => 'Xe của tôi';

  @override
  String get garageAddButton => '+ Thêm xe';

  @override
  String get garageSignInPrompt => 'Đăng nhập để xem xe đã đăng ký.';

  @override
  String get garageEmptyTitle => 'Tài khoản chưa có xe đăng ký.';

  @override
  String get garageEmptyBody =>
      'Thêm phương tiện để bắt đầu đặt lịch sạc tại các trạm.';

  @override
  String get garageAddNow => 'Thêm xe ngay';

  @override
  String garageDefaultSet(Object vehicle) {
    return 'Đã đặt $vehicle làm xe mặc định.';
  }

  @override
  String garageDefaultSetError(Object error) {
    return 'Không thể đặt mặc định: $error';
  }

  @override
  String get garageThisVehicle => 'xe này';

  @override
  String garageDeleteTitle(Object plate) {
    return 'Xóa xe $plate?';
  }

  @override
  String get garageDeleteBody =>
      'Hành động này sẽ xóa xe khỏi tài khoản của bạn. Không thể hoàn tác.';

  @override
  String get garageDeleteConfirm => 'Xác nhận xóa';

  @override
  String garageDeleted(Object plate) {
    return 'Đã xóa xe $plate thành công.';
  }

  @override
  String garageDeleteError(Object error) {
    return 'Lỗi khi xóa xe: $error';
  }

  @override
  String get garageModelFallback => 'Mẫu xe';

  @override
  String get garageDefaultBadge => 'Mặc định';

  @override
  String garageVehicleSpecs(Object connector, Object battery, Object maxKw) {
    return '$connector · Pin $battery kWh · Tối đa $maxKw kW';
  }

  @override
  String garageVehicleSpecsWithTarget(
    Object connector,
    Object battery,
    Object maxKw,
    Object target,
  ) {
    return '$connector · Pin $battery kWh · Tối đa $maxKw kW · Sạc tới $target%';
  }

  @override
  String get garageSetDefaultButton => 'Đặt làm mặc định';

  @override
  String get garageEditShort => 'Sửa';

  @override
  String get garageDialogEditTitle => 'Chỉnh sửa xe';

  @override
  String get garageDialogAddTitle => 'Đăng ký xe mới';

  @override
  String get garageFieldModel => 'Mẫu xe';

  @override
  String get garageErrModelRequired => 'Vui lòng chọn mẫu xe';

  @override
  String get garageFieldPlate => 'Biển số xe';

  @override
  String get garagePlateHintMotorbike => 'Ví dụ: 43-B1 123.45';

  @override
  String get garagePlateHintCar => 'Ví dụ: 43A-123.45';

  @override
  String get garageFieldNickname => 'Tên gợi nhớ (tùy chọn)';

  @override
  String get garageNicknameHint => 'Ví dụ: Xe Cưng, VF8 Đi Làm';

  @override
  String garageDefaultSocLabel(Object soc) {
    return 'Mức pin mục tiêu mặc định: $soc%';
  }

  @override
  String garageDefaultSocSemantics(Object soc) {
    return 'Mức pin mục tiêu $soc phần trăm';
  }

  @override
  String get garageSetDefaultSwitch => 'Đặt làm xe mặc định';

  @override
  String get garageAddSubmit => 'Thêm xe';

  @override
  String get mapTitle => 'Bản đồ trạm sạc';

  @override
  String get mapSearchLabel => 'Tìm trạm theo tên hoặc địa chỉ';

  @override
  String get mapAllVehicles => 'Mọi loại xe';

  @override
  String get mapAllConnectors => 'Mọi đầu nối';

  @override
  String get mapAllDistances => 'Mọi khoảng cách';

  @override
  String get mapFilterCollapse => 'Thu gọn';

  @override
  String mapFilterMoreCount(Object count) {
    return 'Xem thêm ($count)';
  }

  @override
  String get mapFilterMore => 'Xem thêm';

  @override
  String get mapFilterOpenNow => 'Đang mở cửa';

  @override
  String get mapDistanceFromCenter =>
      'Khoảng cách tính từ trung tâm Đà Nẵng (chưa định vị).';

  @override
  String get mapDistanceFromUser => 'Khoảng cách tính từ vị trí của bạn.';

  @override
  String get mapNoMatch => 'Không tìm thấy trạm phù hợp bộ lọc.';

  @override
  String get mapStatusClosed => 'Chưa mở';

  @override
  String mapDistanceAway(Object km) {
    return 'Cách $km km';
  }

  @override
  String get mapViewDetail => 'Xem chi tiết';

  @override
  String mapStationCountHint(int count) {
    return '$count trạm trên bản đồ · bấm vào điểm để xem nhanh';
  }

  @override
  String mapFreePortsSummary(Object free, Object total) {
    return '$free/$total cổng trống';
  }

  @override
  String mapServiceFeeSummary(Object fee) {
    return 'phí dịch vụ $fee';
  }

  @override
  String get mapMyLocationTooltip => 'Vị trí của tôi';

  @override
  String get mapOsmBadge => 'Bản đồ OpenStreetMap';

  @override
  String get stationDetailTitle => 'Chi tiết trạm';

  @override
  String get stationDetailInvalidId => 'Mã trạm không hợp lệ.';

  @override
  String get stationDetailNotActive => 'Chưa hoạt động';

  @override
  String get stationDetailNoAddress => 'Chưa có địa chỉ';

  @override
  String get stationDetailOpen247 => 'Mở 24/7';

  @override
  String stationDetailPowerCap(Object kw) {
    return 'Công suất trạm $kw kW';
  }

  @override
  String stationDetailFreePortsNow(Object free, Object total) {
    return '$free/$total cổng trống lúc này';
  }

  @override
  String stationDetailCurrentPrice(Object price) {
    return 'Giá điện hiện tại $price';
  }

  @override
  String stationDetailServiceFee(Object fee) {
    return 'Phí dịch vụ $fee';
  }

  @override
  String get stationDetailDirections => 'Chỉ đường';

  @override
  String get stationDetailMapsError => 'Không thể mở Google Maps.';

  @override
  String get stationDetailWalkInAction => 'Đang ở trạm? Sạc không đặt trước';

  @override
  String get stationDetailTariffHeader => 'Biểu giá điện 24 giờ';

  @override
  String get stationDetailTariffFootnote =>
      'Giá điện theo khung giờ của cụm (giờ Việt Nam); phí dịch vụ của trạm tính riêng.';

  @override
  String get stationDetailPortsHeader => 'Cổng sạc';

  @override
  String get stationDetailNoPorts => 'Chưa có cổng sạc trong danh mục.';

  @override
  String stationDetailQuickCharge(Object time, Object soc) {
    return 'Sạc ngay\nRời $time · cần $soc%';
  }

  @override
  String get stationDetailDetailedBooking => 'Đặt chi tiết';

  @override
  String get notificationsTitle => 'Thông báo';

  @override
  String get notificationsSignInPrompt => 'Đăng nhập để xem thông báo.';

  @override
  String get notificationsEmpty => 'Chưa có thông báo.';

  @override
  String notificationsUnreadCount(int count) {
    return '$count chưa đọc';
  }

  @override
  String get notificationsLive => 'Cập nhật trực tiếp';

  @override
  String get notificationsPolling =>
      'Mất kết nối trực tiếp · tự tải lại định kỳ';

  @override
  String get notificationsUrgentBadge => 'Khẩn · Cần chọn lịch mới';

  @override
  String get notificationsIdleFeeBadge => 'Phí chiếm cổng';

  @override
  String get notificationsUnreadDot => 'Chưa đọc';

  @override
  String get notificationsViewSchedule => 'Xem lịch sạc';

  @override
  String get notificationsMarkRead => 'Đánh dấu đã đọc';

  @override
  String get notificationsPortOnlyChange => 'Đổi cổng · Giờ giữ nguyên';

  @override
  String notificationsVersionSingle(Object version) {
    return 'Phiên bản $version';
  }

  @override
  String notificationsVersionTransition(Object previous, Object version) {
    return 'Phiên bản $previous → $version';
  }

  @override
  String notificationsDiffBefore(Object value) {
    return 'Trước: $value';
  }

  @override
  String notificationsDiffAfter(Object value) {
    return 'Sau: $value';
  }

  @override
  String notificationsDiffReason(Object reason) {
    return 'Lý do: $reason';
  }

  @override
  String notificationsDiffShortfall(Object oldKwh, Object newKwh) {
    return 'Điện còn thiếu: $oldKwh → $newKwh kWh';
  }

  @override
  String get notificationsNoSlots => 'không còn slot nào';

  @override
  String notificationsPortLower(Object port) {
    return 'cổng $port';
  }

  @override
  String get notificationsUrgentOptionsTitle => 'Phương án gợi ý mới';

  @override
  String get notificationsChooseNewOption => 'Chọn phương án mới';

  @override
  String get walkInTitle => 'Sạc không đặt trước';

  @override
  String get walkInIntro =>
      'Đang ở trạm? Nhập mã trạm in trên trụ sạc (hoặc mở bằng mã QR). Giờ đến tính từ bây giờ; bạn vào hàng chờ của trạm.';

  @override
  String get walkInStationCodeLabel => 'Mã trạm (in trên trạm/QR)';

  @override
  String get walkInErrStationCode =>
      'Nhập mã trạm là số in trên trạm hoặc mã QR.';

  @override
  String get walkInErrSignInVehicle => 'Cần đăng nhập và có ít nhất một xe.';

  @override
  String get walkInErrMissingIds =>
      'Máy chủ không trả request_id/job_id cho yêu cầu sạc.';

  @override
  String get walkInNoVehicles =>
      'Tài khoản chưa có xe. Thêm xe ở Garage trước khi sạc.';

  @override
  String get walkInVehicleLabel => 'Xe';

  @override
  String get walkInLeaveAfter => 'Rời trạm sau';

  @override
  String walkInHoursChip(int hours) {
    return '$hours giờ';
  }

  @override
  String walkInLeaveApprox(Object time) {
    return 'Rời lúc khoảng $time';
  }

  @override
  String walkInCurrentSoc(Object soc) {
    return 'Pin hiện tại $soc%';
  }

  @override
  String walkInTargetSoc(Object soc) {
    return 'Pin cần đạt $soc%';
  }

  @override
  String get walkInJoinQueue => 'Vào hàng chờ';

  @override
  String get walkInSchedulerFailed => 'Bộ lập lịch chưa xếp được lịch.';

  @override
  String walkInRequestHeader(Object requestId, Object stationId) {
    return 'Yêu cầu #$requestId · trạm #$stationId';
  }

  @override
  String walkInQueuePosition(Object position, Object total) {
    return 'Vị trí $position / $total';
  }

  @override
  String get walkInEtaUnavailable =>
      'Chưa ước tính được giờ tới lượt trước giờ rời.';

  @override
  String walkInEtaApprox(Object time) {
    return 'Tới lượt khoảng $time (ước tính)';
  }

  @override
  String get walkInEtaDisclaimer =>
      'Giờ tới lượt là ước tính từ lịch đã xếp, không phải cam kết.';

  @override
  String walkInPortHeld(Object port, Object time) {
    return 'Đã giữ cổng $port cho bạn tới $time';
  }

  @override
  String walkInHoldWarning(Object minutes) {
    return 'Check-in trong $minutes phút; quá hạn cổng chuyển cho người kế tiếp.';
  }

  @override
  String walkInPortSeated(Object port) {
    return 'Đã nhận cổng $port';
  }

  @override
  String get walkInHoldExpiredTitle => 'Đã hết giờ giữ cổng';

  @override
  String get walkInHoldExpiredBody =>
      'Yêu cầu được đóng (không đến). Có thể vào hàng chờ lại.';

  @override
  String walkInQueueState(Object state) {
    return 'Trạng thái hàng chờ: $state';
  }

  @override
  String get walkInStateUnknown => 'chưa rõ';

  @override
  String get walkInSchedulingCluster => 'Đang xếp lịch cho cụm…';

  @override
  String get walkInCheckIn => 'Check-in';

  @override
  String get walkInLeaveQueue => 'Rời hàng chờ';

  @override
  String get walkInRejoinQueue => 'Vào hàng chờ lại';

  @override
  String get sessionsTitle => 'Lịch đặt của tôi';

  @override
  String get sessionsFilterUpcoming => 'Sắp tới';

  @override
  String get sessionsSignInPrompt => 'Đăng nhập để xem lịch sạc.';

  @override
  String get sessionsEmptyAll => 'Bạn chưa có yêu cầu sạc nào được tạo.';

  @override
  String sessionsEmptyFiltered(Object filter) {
    return 'Không có yêu cầu nào ở trạng thái \"$filter\".';
  }

  @override
  String get sessionsNewBooking => 'Đặt lịch sạc mới';

  @override
  String get sessionsStopTitle => 'Dừng sạc?';

  @override
  String get sessionsCompleteTitle => 'Hoàn tất sạc?';

  @override
  String sessionsStopBody(Object ref) {
    return 'Phiên sạc của $ref kết thúc ngay; các slot còn lại được nhả cho xe khác và cụm được tối ưu lại. Không thể hoàn tác.';
  }

  @override
  String sessionsCompleteBody(Object ref) {
    return 'Phiên sạc của $ref được đóng với lượng điện đã nạp tới lúc này. Không thể hoàn tác.';
  }

  @override
  String get sessionsStopAction => 'Dừng sạc';

  @override
  String get sessionsCompleteAction => 'Hoàn tất sạc';

  @override
  String sessionsEndedNotice(Object ref) {
    return 'Đã kết thúc phiên sạc của $ref';
  }

  @override
  String sessionsDeliveredSim(Object kwh) {
    return 'đã nạp $kwh kWh (Mô phỏng)';
  }

  @override
  String get sessionsClusterReoptimizing => 'cụm đang được tối ưu lại';

  @override
  String get sessionsReportLateTitle => 'Báo đến trễ';

  @override
  String get sessionsReportLateBody =>
      'Giờ đến mới = giờ đã đặt + số phút trễ. Lịch của cụm sẽ được tối ưu lại.';

  @override
  String sessionsLateCommitmentWarning(Object kwh) {
    return 'Lịch này đang được cam kết cấp $kwh kWh. Báo đến trễ sẽ bỏ cam kết đó; lịch mới có thể cấp ít điện hơn.';
  }

  @override
  String sessionsLateMinutesOption(Object minutes) {
    return 'Trễ $minutes phút';
  }

  @override
  String sessionsLateReported(Object id) {
    return 'Đã báo đến trễ #$id';
  }

  @override
  String sessionsNewArrivalTime(Object time) {
    return 'giờ đến mới $time';
  }

  @override
  String sessionsOverstaySimNotice(Object minutes, Object id) {
    return 'Mô phỏng rời trễ $minutes phút (#$id)';
  }

  @override
  String sessionsIdleFeeCharged(Object fee) {
    return 'phí chiếm cổng $fee';
  }

  @override
  String get sessionsWithinGrace => 'trong thời gian ân hạn miễn phí';

  @override
  String get sessionsNextCarReallocated => 'đã điều phối lại xe kế tiếp';

  @override
  String sessionsArrivalDeparture(Object arrival, Object departure) {
    return 'Đến $arrival  —  Rời $departure';
  }

  @override
  String sessionsNeedEnergy(Object kwh) {
    return 'Nhu cầu: $kwh kWh';
  }

  @override
  String sessionsCostLabel(Object cost) {
    return 'Chi phí: $cost';
  }

  @override
  String sessionsIdleFeeLabel(Object fee) {
    return 'Phí chiếm cổng: $fee';
  }

  @override
  String get sessionsCheckingIn => 'Đang check-in…';

  @override
  String sessionsCheckInFrom(Object time) {
    return 'Check-in từ $time';
  }

  @override
  String get sessionsCheckInAtStation => 'Check-in tại trạm';

  @override
  String get sessionsOverstayDemoTitle => 'Trình diễn rời trễ & phí chiếm cổng';

  @override
  String get sessionsOverstayDemoTag => 'Mô phỏng rời trễ';

  @override
  String get sessionsOverstay20 => 'Rời trễ 20 phút';

  @override
  String get sessionsOverstay40 => 'Rời trễ 40 phút';

  @override
  String get sessionsProgressTitle => 'Tiến độ phiên sạc';

  @override
  String sessionsBatteryTarget(Object soc, Object target) {
    return 'Pin ~$soc% / $target%';
  }

  @override
  String sessionsBatteryCurrent(Object soc) {
    return 'Pin ~$soc%';
  }

  @override
  String sessionsDeliveredKwh(Object kwh) {
    return 'Đã nạp $kwh kWh';
  }

  @override
  String sessionsRemainingMinutes(Object minutes) {
    return 'Còn $minutes phút';
  }

  @override
  String sessionsIdleChargingBanner(Object rate, Object accrued) {
    return 'Đang tính phí chiếm cổng: $rate / 15 phút · đã tính $accrued';
  }

  @override
  String sessionsGraceCountdownBanner(Object countdown) {
    return 'Còn $countdown để rời cổng miễn phí';
  }

  @override
  String get bookingTitle => 'Đặt lịch sạc';

  @override
  String get bookingRescheduleTitle => 'Đổi phương án lịch';

  @override
  String get bookingErrSignInLoad =>
      'Đăng nhập để tải xe và trạm sạc của máy chủ.';

  @override
  String get bookingErrNoActiveStations =>
      'Chưa có trạm nào đang hoạt động để đặt lịch.';

  @override
  String get bookingErrStationInactive =>
      'Trạm được chọn chưa hoạt động. Hãy chọn trạm khác.';

  @override
  String get bookingErrMissingContext =>
      'Thiếu thông tin tài khoản, xe hoặc trạm từ máy chủ.';

  @override
  String get bookingErrQuoteExpired =>
      'Báo giá đã hết hạn. Vui lòng làm mới báo giá.';

  @override
  String get bookingRescheduledSuccess => 'Đã đổi sang phương án lịch sạc mới.';

  @override
  String get bookingErrMissingIds =>
      'Máy chủ không trả request_id/job_id cho yêu cầu đặt lịch.';

  @override
  String get bookingErrQuoteExpired2Min =>
      'Báo giá đã hết hạn 2 phút. Hãy bấm Làm mới báo giá để cập nhật.';

  @override
  String get bookingCustomStartTitle => 'Tự chọn giờ bắt đầu sạc';

  @override
  String bookingCustomStartHint(Object arrival, Object departure) {
    return 'Bước 15 phút trong khoảng xe đỗ $arrival–$departure. Báo giá tự cập nhật khi bạn chọn.';
  }

  @override
  String bookingJobTimedOut(Object requestId) {
    return 'Máy chủ vẫn đang xếp lịch cho yêu cầu #$requestId. Bấm gửi lại để theo dõi tiếp (không tạo yêu cầu mới) hoặc xem ở mục Phiên sạc.';
  }

  @override
  String get bookingJobFailedFallback => 'Bộ lập lịch không xếp được lịch.';

  @override
  String bookingJobStillPending(Object message, Object requestId) {
    return '$message Yêu cầu #$requestId vẫn chờ xếp lịch.';
  }

  @override
  String get bookingJobRejectedFallback => 'Không đọc được lượt tối ưu.';

  @override
  String get bookingErrDepartureBeforeArrival => 'Giờ lấy xe phải sau giờ đến.';

  @override
  String bookingErrExceeds24h(Object end) {
    return 'Chọn giờ trong 24 giờ xếp lịch, đến $end.';
  }

  @override
  String get bookingPickArrivalDate => 'Chọn ngày đến';

  @override
  String get bookingPickDepartureDate => 'Chọn ngày lấy xe';

  @override
  String get bookingToday => 'Hôm nay';

  @override
  String get bookingTomorrow => 'Ngày mai';

  @override
  String get bookingPickArrivalTime => 'Chọn giờ đến';

  @override
  String get bookingPickDepartureTime => 'Chọn giờ lấy xe';

  @override
  String get bookingPickAction => 'Chọn';

  @override
  String get bookingHourLabel => 'Giờ';

  @override
  String get bookingMinuteLabel => 'Phút';

  @override
  String get bookingStepInfo => 'Thông tin';

  @override
  String get bookingStepOptions => 'Chọn lịch';

  @override
  String get bookingQuickStep2Title => '2. Rời lúc mấy giờ, cần bao nhiêu %?';

  @override
  String bookingQuickPlugInHint(Object arrival) {
    return 'Cắm sạc từ $arrival (slot 15 phút kế tiếp).';
  }

  @override
  String get bookingLeaveAtLabel => 'Rời lúc';

  @override
  String bookingQuickHourChip(Object time, Object hours) {
    return '$time (+$hours giờ)';
  }

  @override
  String get bookingOtherTime => 'Giờ khác';

  @override
  String bookingDepartureSummary(Object time) {
    return 'Giờ rời: $time';
  }

  @override
  String get bookingChargeToLabel => 'Cần sạc tới';

  @override
  String get bookingPlugInSocLabel => 'Pin lúc cắm (ước tính)';

  @override
  String bookingQuickEnergyEstimate(
    Object energy,
    Object now,
    Object target,
    Object battery,
  ) {
    return 'Cần khoảng $energy kWh (ước tính từ $now% → $target%, pin $battery kWh). Máy chủ xếp lịch dưới trần trạm/cụm và báo nếu thiếu.';
  }

  @override
  String get bookingErrTargetGreaterThanPlugIn =>
      'Mức cần sạc phải lớn hơn pin lúc cắm.';

  @override
  String get bookingJobRunningHint =>
      'Bộ lập lịch đang xếp cổng, khung 15 phút và công suất cho toàn cụm.';

  @override
  String get bookingJobRetryingHint =>
      'Lượt tối ưu vừa lỗi, máy chủ sẽ tự thử lại.';

  @override
  String get bookingJobQueuedHint =>
      'Yêu cầu đã vào hàng đợi của cụm, chờ bộ lập lịch.';

  @override
  String get bookingOptimizingButton => 'Đang tối ưu…';

  @override
  String get bookingOptimizingTitle => 'Đang tối ưu lịch';

  @override
  String bookingOptimizingSub(Object requestId, Object jobId) {
    return 'Yêu cầu #$requestId · lượt tối ưu #$jobId';
  }

  @override
  String get bookingOptimizingFoot =>
      'Lịch được xếp chung với các yêu cầu đang hoạt động trong cụm; màn kết quả mở khi máy chủ có lịch.';

  @override
  String get bookingChooseOptionsTitle => 'Chọn lịch sạc';

  @override
  String bookingParkedSpan(Object start, Object end) {
    return 'Đỗ $start–$end';
  }

  @override
  String get bookingQuoteExpiredBar => 'Báo giá đã hết hạn';

  @override
  String bookingQuoteValidBar(Object countdown) {
    return 'Báo giá còn hiệu lực $countdown';
  }

  @override
  String get bookingRefreshQuote => 'Làm mới báo giá';

  @override
  String get bookingCustomStartCardSub =>
      'Chọn giờ bắt đầu bước 15 phút trong khoảng xe đỗ';

  @override
  String bookingPolicyWithFee(Object grace, Object rate, Object fee) {
    return 'Sau khi xác nhận, giờ sạc được giữ cố định. Sạc xong có $grace phút để rời cổng; quá $grace phút tính $rate% phí sạc (≈ $fee) mỗi 15 phút.';
  }

  @override
  String bookingPolicyNoFee(Object grace, Object rate) {
    return 'Sau khi xác nhận, giờ sạc được giữ cố định. Sạc xong có $grace phút để rời cổng; quá $grace phút tính $rate% phí sạc mỗi 15 phút.';
  }

  @override
  String get bookingConfirmRescheduleVerb => 'Đổi sang lịch này';

  @override
  String get bookingConfirmBookVerb => 'Đặt lịch này';

  @override
  String get bookingFindingOptions => 'Đang tìm lịch phù hợp…';

  @override
  String get bookingViewOptionsBtn => 'Xem lịch sạc phù hợp';

  @override
  String get bookingSignInToBook => 'Đăng nhập để đặt lịch';

  @override
  String get bookingOpen247Lower => 'mở 24/7';

  @override
  String get bookingModeQuick => 'Nhanh 1 bước';

  @override
  String get bookingModeDetailed => 'Chi tiết';

  @override
  String get bookingNoStationSelected => 'Chưa chọn trạm';

  @override
  String get bookingLoadingStations => 'Đang tải danh sách trạm từ máy chủ.';

  @override
  String bookingStationMeta(Object clusterId, Object hours, Object power) {
    return 'Cụm $clusterId · $hours · trần trạm $power kW';
  }

  @override
  String get bookingChangeStation => 'Đổi trạm';

  @override
  String get bookingStationShortFallback => 'Trạm';

  @override
  String get bookingStep1Vehicle => '1. Chọn xe';

  @override
  String get bookingNoVehiclesPrompt =>
      'Bạn chưa đăng ký xe nào. Thêm xe để đặt lịch sạc.';

  @override
  String get bookingDefaultSuffix => ' (mặc định)';

  @override
  String bookingMaxKwPill(Object kw) {
    return 'Tối đa $kw kW';
  }

  @override
  String get bookingVehicleFromServer =>
      'Xe và thông số được tải từ tài khoản máy chủ. ';

  @override
  String get bookingStep2Time => '2. Thời gian xe ở trạm';

  @override
  String get bookingArrivalLabel => 'Giờ đến';

  @override
  String get bookingDepartureLabel => 'Giờ lấy xe';

  @override
  String get bookingHourlyRoundingTitle => 'Làm tròn theo giờ';

  @override
  String get bookingHourlyRoundingSub =>
      'Khối sạc bắt đầu lúc :00 và dài tròn giờ. Sau khi sạc xong có 15 phút rời cổng miễn phí.';

  @override
  String get bookingStep3Soc => '3. Mức pin';

  @override
  String get bookingCurrentSocLabel => 'Pin hiện tại';

  @override
  String get bookingTargetSocLabel => 'Pin mục tiêu';

  @override
  String get bookingEnergyNeededLabel => 'Năng lượng cần nạp';

  @override
  String bookingEnergyFormula(
    Object target,
    Object now,
    Object battery,
    Object eta,
    Object energy,
  ) {
    return 'Ước tính ($target − $now)% × $battery kWh ÷ $eta = $energy kWh';
  }

  @override
  String get bookingErrSocOrder => 'Pin mục tiêu phải lớn hơn pin hiện tại';

  @override
  String get bookingPrecheckLabel => 'Kiểm tra trước khi xem lịch';

  @override
  String get bookingPrecheckConnectorTitle => 'Đầu nối khớp';

  @override
  String bookingPrecheckConnectorOk(
    Object connector,
    Object count,
    Object codes,
  ) {
    return 'Xe $connector – trạm có $count cổng $connector đang hoạt động ($codes).';
  }

  @override
  String bookingPrecheckConnectorFail(Object connector) {
    return 'Máy chủ chưa xác nhận cổng $connector đang hoạt động tại trạm này.';
  }

  @override
  String get bookingPrecheckSocTimeTitle => 'SOC & giờ hợp lệ';

  @override
  String bookingPrecheckSocTimeOk(Object now, Object target) {
    return '$now% < $target% ≤ 100%, giờ lấy xe sau giờ đến.';
  }

  @override
  String get bookingPrecheckSocTimeFail =>
      'Cần pin hiện tại < pin mục tiêu ≤ 100% và giờ lấy xe sau giờ đến.';

  @override
  String bookingViewConflictRequest(Object ref) {
    return 'Xem $ref đang trùng';
  }

  @override
  String get bookingFallbackAutoBook => 'Đặt lịch để hệ thống tự xếp';

  @override
  String get bookingOptionUnavailable => 'Không khả dụng';

  @override
  String bookingOptionShortfall(Object kwh) {
    return 'Thiếu $kwh kWh';
  }

  @override
  String bookingOptionChargeArrow(Object start, Object end) {
    return 'Sạc $start → $end';
  }

  @override
  String bookingOptionExpectedSoc(Object soc) {
    return 'Pin $soc%';
  }

  @override
  String bookingOptionDeltaVsAi(Object delta) {
    return '+$delta so với AI đề xuất';
  }

  @override
  String get bookingEditCustomStart => 'Đổi giờ bắt đầu';

  @override
  String bookingStationNumber(Object id) {
    return 'Trạm #$id';
  }

  @override
  String bookingSuggestionPorts(Object count, Object connector) {
    return '$count cổng $connector';
  }

  @override
  String get bookingServerSuggestions => 'Gợi ý từ máy chủ';

  @override
  String bookingUseWindow(Object window) {
    return 'Dùng khung giờ $window';
  }

  @override
  String get bookingOtherStationsHint => 'Trạm khác phù hợp (giữ nguyên giờ):';

  @override
  String get resultTitle => 'Kết quả lịch sạc';

  @override
  String get resultLoadErrorFallback => 'Không thể tải lịch từ máy chủ.';

  @override
  String get resultConfirmedSnack =>
      'Đã xác nhận lịch. Khung giờ sạc của bạn đã được cố định.';

  @override
  String get resultCancelDialogTitle => 'Hủy lịch sạc?';

  @override
  String resultCancelDialogBody(Object ref) {
    return 'Hủy $ref sẽ giải phóng cổng sạc cho xe khác. Không thể hoàn tác.';
  }

  @override
  String get resultKeepSchedule => 'Giữ lại';

  @override
  String get resultCancelAction => 'Hủy lịch';

  @override
  String get resultCancelling => 'Đang hủy…';

  @override
  String get resultCancelledSnack => 'Đã hủy lịch sạc.';

  @override
  String get resultRescheduleAction => 'Đổi phương án';

  @override
  String get resultConfirmAction => 'Xác nhận lịch';

  @override
  String get resultConfirming => 'Đang xác nhận…';

  @override
  String resultCommitmentExact(
    Object start,
    Object end,
    Object date,
    Object station,
  ) {
    return 'Giữ khung $start–$end ngày $date tại $station. Hệ thống chỉ có thể đổi cổng, không đổi giờ.';
  }

  @override
  String get resultCommitmentGeneric =>
      'Sau khi xác nhận, hệ thống giữ cứng khung giờ sạc và chỉ đổi cổng nếu cần.';

  @override
  String get resultEmptyPrompt =>
      'Chưa có lịch sạc. Hãy gửi yêu cầu ở màn Đặt lịch.';

  @override
  String get resultPendingTitle => 'Yêu cầu đang chờ bộ xếp lịch.';

  @override
  String get resultPendingSub =>
      'Hệ thống sẽ tự cập nhật khi lượt tối ưu của cụm hoàn tất.';

  @override
  String get resultDoneBanner =>
      'Phiên sạc đã hoàn tất. Các con số dưới đây phản ánh kết quả phiên sạc.';

  @override
  String get resultMetricSocUnplug => 'Pin lúc rút';

  @override
  String get resultMetricSocLeave => 'Pin lúc rời';

  @override
  String get resultMetricEnergy => 'Điện nạp';

  @override
  String get resultMetricTotal => 'Tổng';

  @override
  String resultShortfallAlert(Object kwh) {
    return 'Thiếu $kwh kWh so với mục tiêu pin do giới hạn công suất trạm/cụm.';
  }

  @override
  String get resultChartDoneTitle => 'Slot đã sạc';

  @override
  String get resultChartTitle => 'Lịch sạc theo thời gian';

  @override
  String resultChartSlotsSummary(int count, Object duration) {
    return '$count slot · $duration';
  }

  @override
  String get resultCommitmentTitle => 'Cam kết & quy định';

  @override
  String resultIdleRuleBody(Object grace, Object rate, Object fee) {
    return 'Quy định rời cổng: miễn phí $grace phút sau khi sạc xong; quá $grace phút tính $rate% phí sạc (≈ $fee) mỗi 15 phút.';
  }

  @override
  String get resultWhyTitle => 'Vì sao có lịch này';

  @override
  String get resultWhyFallback =>
      'Lịch được xếp theo biểu giá điện và trần công suất hiện hữu của trạm/cụm.';

  @override
  String get resultFallbackNotice =>
      'Lịch dự phòng được tạo khi bộ giải chính quá giới hạn thời gian hoặc quy mô.';

  @override
  String resultSolveSeconds(Object seconds) {
    return '$seconds giây';
  }

  @override
  String get resultConfirmedLockedBadge => 'Đã xác nhận · Giờ đã cố định';

  @override
  String get resultAwaitingConfirmBadge => 'Chờ xác nhận';

  @override
  String get resultNoWindow => 'Chưa có khung giờ';

  @override
  String get resultYourSchedule => 'Lịch sạc của bạn';

  @override
  String resultPlugInMilestone(Object time) {
    return 'Cắm xe $time';
  }

  @override
  String resultFinishMilestone(Object time) {
    return 'Sạc xong $time';
  }

  @override
  String resultLeaveMilestone(Object time) {
    return 'Rời trạm $time';
  }

  @override
  String get resultConfirmedTicketTitle => 'Phiếu lịch đã chốt';

  @override
  String get resultTicketWindow => 'Khung giờ';

  @override
  String get resultTicketStationPort => 'Trạm & cổng';

  @override
  String get resultTotalPayment => 'Tổng thanh toán';

  @override
  String resultTicketIdleFooter(Object grace, Object rate, Object fee) {
    return 'Rời cổng trong $grace phút miễn phí · quá hạn $rate% ($fee) / 15 phút.';
  }

  @override
  String resultMoreExpensiveThanAi(Object amount) {
    return 'Đắt hơn AI đề xuất $amount';
  }

  @override
  String resultSavedVsChargeNow(Object amount) {
    return 'Tiết kiệm $amount so với Sạc ngay';
  }

  @override
  String get resultCostCardTitle => 'Chi phí';

  @override
  String get resultUnitPriceMissing => 'Đơn giá: —';

  @override
  String resultUnitPriceValue(Object price) {
    return 'Đơn giá: $price';
  }

  @override
  String get resultServiceFee => 'Phí dịch vụ';

  @override
  String get resultIdleFee => 'Phí chiếm cổng';

  @override
  String resultViewEachSlot(int count) {
    return 'Xem từng slot ($count)';
  }

  @override
  String get resultCancelledNotice =>
      'Yêu cầu sạc đã hủy. Các slot tương lai đã được giải phóng.';

  @override
  String get resultNoShowNotice =>
      'Yêu cầu đã chuyển sang không đến do không check-in trong thời gian ân hạn.';

  @override
  String get resultFailedNotice => 'Yêu cầu không được xếp lịch và đã đóng.';

  @override
  String get resultNoActiveSchedule => 'Không còn lịch hiệu lực.';

  @override
  String get resultFeasibilityFull => 'Đủ nhu cầu';

  @override
  String get resultFeasibilityPartial => 'Thiếu một phần';

  @override
  String get resultFeasibilityInfeasible => 'Không khả thi';

  @override
  String get resultFeasibilityTitle => 'Kiểm tra khả thi khi đặt';

  @override
  String resultFeasibilityExpected(Object expected, Object needed) {
    return 'Dự kiến $expected/$needed kWh';
  }

  @override
  String get resultFeasibilityAlternatives => 'Phương án khác';

  @override
  String get resultAltOtherStation => 'Trạm khác cùng cụm';

  @override
  String get resultAltShiftTime => 'Dời giờ';

  @override
  String get resultAltGeneric => 'Phương án';

  @override
  String resultAltExpectedKwh(Object kwh) {
    return '$kwh kWh dự kiến';
  }

  @override
  String get commonDone => 'Xong';

  @override
  String bookingBatteryKwhPill(Object battery) {
    return 'Pin $battery kWh';
  }

  @override
  String get hostBackInUnknown => 'Chưa rõ';

  @override
  String get hostBackIn1h => 'Sau 1 giờ';

  @override
  String get hostBackIn2h => 'Sau 2 giờ';

  @override
  String get hostBackIn4h => 'Sau 4 giờ';

  @override
  String get hostBackIn1d => 'Sau 1 ngày';

  @override
  String get hostExpectedBackLabel => 'Dự kiến hoạt động lại';

  @override
  String hostExpectedBackAt(Object time, Object date) {
    return 'Dự kiến hoạt động lại $time $date';
  }

  @override
  String get hostNoStationsAccount => 'Chưa có trạm của tài khoản này.';

  @override
  String get hostStationNotOwned => 'Trạm không thuộc tài khoản này.';

  @override
  String get hostStationNotOwnedBack =>
      'Trạm không thuộc tài khoản này · Quay về danh sách';

  @override
  String get hostScheduleGridTitle => 'Sử dụng cổng theo slot 15 phút';

  @override
  String hostScheduleActiveSlotsTitle(Object count) {
    return 'Slot theo lịch còn hiệu lực · $count';
  }

  @override
  String hostScheduleSlotSubtitle(
    Object requestId,
    Object port,
    Object version,
  ) {
    return 'Yêu cầu #$requestId · Cổng $port · Lịch v$version';
  }

  @override
  String get hostPortsTitle => 'Cổng sạc và bảo trì';

  @override
  String get hostPortsAddDialogTitle => 'Thêm cổng sạc';

  @override
  String get hostPortsFieldCode => 'Mã cổng';

  @override
  String get hostPortsFieldConnector => 'Đầu nối';

  @override
  String get hostPortsFieldControl => 'Kiểu điều khiển';

  @override
  String get hostPortsFieldMinPower => 'Công suất nhỏ nhất (kW)';

  @override
  String get hostPortsFieldMaxPower => 'Công suất lớn nhất (kW)';

  @override
  String hostPortsAddedMessage(Object code, Object status) {
    return 'Đã thêm cổng $code · $status';
  }

  @override
  String hostPortsEnableTitle(Object code) {
    return 'Bật lại cổng $code?';
  }

  @override
  String hostPortsMaintTitle(Object code) {
    return 'Đưa cổng $code vào bảo trì?';
  }

  @override
  String hostPortsOfflineTitle(Object code) {
    return 'Ngừng cổng $code?';
  }

  @override
  String get hostPortsEnableBody =>
      'Cổng sẽ nhận xe trở lại. Thao tác này tối ưu lại lịch của cả cụm và có thể đổi lịch của người dùng khác.';

  @override
  String get hostPortsDisableBody =>
      'Lịch tương lai trên cổng này được chuyển sang cổng khác nếu còn; nếu không, người dùng bị thiếu điện sẽ được báo. Thao tác này tối ưu lại lịch của cả cụm.';

  @override
  String hostPortsChangedMessage(Object code, Object status, Object opt) {
    return 'Cổng $code · $status · $opt';
  }

  @override
  String get hostPortsAddButton => 'Thêm cổng';

  @override
  String get hostPortsViewScheduleButton => 'Xem lịch trạm';

  @override
  String get hostPortsReoptNote =>
      'Đổi trạng thái cổng sẽ tối ưu lại lịch của cả cụm.';

  @override
  String get hostPortsEmpty => 'Trạm chưa có cổng.';

  @override
  String get hostPortsActionEnable => 'Bật lại cổng';

  @override
  String get hostPortsActionMaint => 'Đưa vào bảo trì';

  @override
  String get hostPortsActionOffline => 'Ngừng cổng';

  @override
  String hostReportCsvDownloaded(Object filename) {
    return 'Đã tải $filename';
  }

  @override
  String hostReportCsvCopied(Object filename) {
    return 'Thiết bị không tải tệp được: đã chép nội dung $filename vào bộ nhớ tạm';
  }

  @override
  String get hostReportMonthLabel => 'Tháng';

  @override
  String get hostReportDownloadCsv => 'Tải CSV';

  @override
  String get hostReportSimFallbackNote =>
      'Mô phỏng: số liệu ước tính theo lịch.';

  @override
  String get hostReportKpiRequests => 'Yêu cầu trong tháng';

  @override
  String hostReportKpiRequestsNote(
    Object done,
    Object noShow,
    Object cancelled,
    Object failed,
    Object open,
  ) {
    return 'Hoàn thành $done · Không đến $noShow · Hủy $cancelled · Thất bại $failed · Đang mở $open';
  }

  @override
  String get hostReportKpiEnergy => 'Điện năng đã nạp';

  @override
  String hostReportKpiSessions(Object count) {
    return '$count phiên';
  }

  @override
  String hostReportKpiSessionsSim(Object count) {
    return '$count phiên · Mô phỏng';
  }

  @override
  String get hostReportKpiSavings => 'Tiết kiệm so với Sạc ngay';

  @override
  String hostReportKpiSavingsNote(Object scheduled, Object chargeNow) {
    return 'Theo lịch $scheduled · Sạc ngay $chargeNow';
  }

  @override
  String get hostReportKpiPeak => 'Đỉnh công suất';

  @override
  String hostReportKpiPeakAt(Object time, Object date) {
    return ' lúc $time $date';
  }

  @override
  String hostReportKpiPeakNote(
    Object peakKw,
    Object peakAt,
    Object pct,
    Object capKw,
    Object overCap,
  ) {
    return 'Đỉnh $peakKw kW theo lịch$peakAt · $pct% trần $capKw kW · $overCap slot vượt trần';
  }

  @override
  String get hostReportKpiOnTime => 'Tỷ lệ đúng hạn';

  @override
  String hostReportKpiOnTimeNote(Object onTime, Object done) {
    return '$onTime/$done yêu cầu hoàn thành';
  }

  @override
  String get hostReportKpiNoShow => 'Tỷ lệ không đến';

  @override
  String hostReportKpiNoShowNote(Object count, Object total) {
    return '$count/$total yêu cầu';
  }

  @override
  String hostReportWithoutRefNote(Object count) {
    return '$count yêu cầu không còn lịch nên không có mốc Sạc ngay, không tính vào tiết kiệm.';
  }

  @override
  String get hostFilterPaused => 'Bảo trì / ngừng';

  @override
  String get hostFilterClosed => 'Bị từ chối / khóa';

  @override
  String hostStationCreatedMsg(Object id, Object status) {
    return 'Trạm #$id · $status';
  }

  @override
  String hostStationUpdatedMsg(Object id, Object status, Object opt) {
    return 'Trạm #$id · $status · $opt';
  }

  @override
  String hostStationStatusOpenTitle(Object name) {
    return 'Mở lại trạm $name?';
  }

  @override
  String hostStationStatusMaintTitle(Object name) {
    return 'Đưa cả trạm $name vào bảo trì?';
  }

  @override
  String hostStationStatusOfflineTitle(Object name) {
    return 'Ngừng cả trạm $name?';
  }

  @override
  String get hostStationStatusOpenBody =>
      'Trạm nhận đặt lịch trở lại. Thao tác này tối ưu lại lịch của cả cụm.';

  @override
  String get hostStationStatusDisableBody =>
      'Mọi yêu cầu đã đặt chưa bắt đầu sạc ở trạm sẽ bị hủy và người dùng được thông báo; phiên đang sạc không bị ngắt. Thao tác này tối ưu lại lịch của cả cụm.';

  @override
  String hostStationAffectedCancelled(Object count) {
    return '$count yêu cầu bị hủy';
  }

  @override
  String get hostStationActionEdit => 'Sửa trạm';

  @override
  String get hostStationActionMaint => 'Bảo trì cả trạm';

  @override
  String get hostStationActionOffline => 'Ngừng cả trạm';

  @override
  String get hostStationActionReopen => 'Mở lại trạm';

  @override
  String get hostStationActionPorts => 'Xem cổng';

  @override
  String get hostStationActionSchedule => 'Lịch sạc';

  @override
  String get hostStationRegisterNew => 'Đăng ký trạm mới';

  @override
  String get hostStationSearchLabel =>
      'Tìm theo tên, địa chỉ, tỉnh hoặc mã trạm';

  @override
  String hostStationCountSummary(Object visible, Object total) {
    return '$visible/$total trạm · trạm mới nhất ở đầu';
  }

  @override
  String get hostStationEmptyList => 'Chưa có trạm đăng ký.';

  @override
  String get hostStationEmptyFilter => 'Không có trạm khớp bộ lọc.';

  @override
  String hostStationCardMeta(Object address, Object status, Object kw) {
    return '$address · $status · trần $kw kW';
  }

  @override
  String get hostStationFormErrRequired => 'Vui lòng nhập giá trị.';

  @override
  String get hostStationFormErrNumber => 'Vui lòng nhập số hợp lệ.';

  @override
  String hostStationFormEditTitle(Object id) {
    return 'Sửa trạm #$id';
  }

  @override
  String get hostStationFormNoClusters =>
      'Chưa có cụm điều phối nào đang hoạt động. Liên hệ ADMIN.';

  @override
  String hostStationFormEditHeader(Object clusterId, Object status) {
    return 'Cụm #$clusterId · $status';
  }

  @override
  String hostStationFormEditHeaderRejected(Object clusterId, Object status) {
    return 'Cụm #$clusterId · $status · lưu sẽ gửi duyệt lại';
  }

  @override
  String get hostStationFormFieldCluster => 'Cụm điều phối';

  @override
  String get hostStationFormFieldName => 'Tên trạm';

  @override
  String get hostStationFormFieldAddress => 'Địa chỉ';

  @override
  String get hostStationFormFieldProvince => 'Tỉnh/thành';

  @override
  String get hostStationFormFieldVehicleType => 'Loại xe phục vụ';

  @override
  String get hostStationFormOpen24h => 'Mở cửa 24 giờ';

  @override
  String get hostStationFormOpenTime => 'Giờ mở cửa (HH:MM)';

  @override
  String get hostStationFormOpenTimeErr => 'Nhập giờ dạng HH:MM, ví dụ 06:00.';

  @override
  String get hostStationFormCloseTime => 'Giờ đóng cửa (HH:MM)';

  @override
  String get hostStationFormCloseTimeErr => 'Nhập giờ dạng HH:MM, ví dụ 22:00.';

  @override
  String get hostStationFormCloseSameErr =>
      'Giờ đóng phải khác giờ mở (hoặc bật Mở cửa 24 giờ).';

  @override
  String get hostStationFormPowerCap => 'Trần công suất trạm (kW)';

  @override
  String get hostStationFormPowerCapErr =>
      'Trần công suất phải lớn hơn 0 (không phải tổng công suất cổng).';

  @override
  String get hostStationFormServiceFee => 'Phí dịch vụ (đ/phiên)';

  @override
  String get hostStationFormServiceFeeErr => 'Phí dịch vụ không được âm.';

  @override
  String get hostStationFormMaxSession => 'Thời lượng phiên tối đa (phút)';

  @override
  String get hostStationFormMaxSessionErr =>
      'Nhập số phút nguyên trong khoảng 15–1440.';

  @override
  String get hostStationFormPickOnMap => 'Chọn vị trí trên bản đồ';

  @override
  String get hostStationFormLat => 'Vĩ độ · cần khi duyệt trạm';

  @override
  String get hostStationFormLatNeedLng => 'Nhập cả kinh độ.';

  @override
  String get hostStationFormLatRange => 'Vĩ độ trong khoảng -90…90.';

  @override
  String get hostStationFormLng => 'Kinh độ · cần khi duyệt trạm';

  @override
  String get hostStationFormLngNeedLat => 'Nhập cả vĩ độ.';

  @override
  String get hostStationFormLngRange => 'Kinh độ trong khoảng -180…180.';

  @override
  String get adminCheckOk => 'Đạt';

  @override
  String get adminCheckWarn => 'Cảnh báo';

  @override
  String get adminCheckFail => 'Lỗi';

  @override
  String get adminAuditActClusterCreated => 'Tạo cụm';

  @override
  String get adminAuditActClusterUpdated => 'Sửa cụm';

  @override
  String get adminAuditActTariffsReplaced => 'Thay biểu giá';

  @override
  String get adminAuditActStationCreated => 'Đăng ký trạm';

  @override
  String get adminAuditActStationUpdated => 'Sửa trạm';

  @override
  String get adminAuditActStationStatus => 'Đổi trạng thái trạm';

  @override
  String get adminAuditActStationVerified => 'Duyệt trạm';

  @override
  String get adminAuditActStationUnverified => 'Gỡ duyệt trạm';

  @override
  String get adminAuditActStationRejected => 'Từ chối trạm';

  @override
  String get adminAuditActStationLocked => 'Khóa trạm';

  @override
  String get adminAuditActPortCreated => 'Thêm cổng';

  @override
  String get adminAuditActPortStatus => 'Đổi trạng thái cổng';

  @override
  String get adminAuditEntityCluster => 'Cụm điều phối';

  @override
  String get adminAuditEntityStation => 'Trạm sạc';

  @override
  String get adminAuditEntityPort => 'Cổng sạc';

  @override
  String get adminAuditFilterEntity => 'Đối tượng';

  @override
  String get adminAuditFilterAllEntities => 'Mọi đối tượng';

  @override
  String get adminAuditFilterAction => 'Thao tác';

  @override
  String get adminAuditFilterAllActions => 'Mọi thao tác';

  @override
  String get adminAuditFilterRole => 'Vai trò';

  @override
  String get adminAuditFilterAllRoles => 'Mọi vai trò';

  @override
  String get adminAuditFilterEntityId => 'Mã đối tượng';

  @override
  String get adminAuditFilterButton => 'Lọc';

  @override
  String get adminAuditEmpty => 'Không có thay đổi nào khớp bộ lọc.';

  @override
  String get adminAuditPrevPage => 'Trang trước';

  @override
  String get adminAuditNextPage => 'Trang sau';

  @override
  String adminClustersEditTitle(Object id) {
    return 'Trần công suất cụm #$id';
  }

  @override
  String get adminClustersFieldGridLimit => 'Trần công suất cụm (kW)';

  @override
  String adminClustersUpdatedMsg(Object id, Object kw, Object opt) {
    return 'Đã đặt trần cụm #$id là $kw kW · $opt';
  }

  @override
  String get adminClustersCreateTitle => 'Tạo cụm điều phối';

  @override
  String get adminClustersFieldName => 'Tên cụm';

  @override
  String get adminClustersFieldLat => 'Vĩ độ tâm cụm (tùy chọn)';

  @override
  String get adminClustersFieldLng => 'Kinh độ tâm cụm (tùy chọn)';

  @override
  String adminClustersCreatedMsg(Object id, Object name, Object kw) {
    return 'Đã tạo cụm #$id $name · trần $kw kW';
  }

  @override
  String adminClustersCreatedNoTariff(Object id, Object name, Object kw) {
    return 'Đã tạo cụm #$id $name · trần $kw kW · chưa có biểu giá';
  }

  @override
  String get adminClustersCreateButton => 'Tạo cụm';

  @override
  String get adminClustersNeedsTariffNote =>
      'Cụm mới chưa có biểu giá: chưa duyệt trạm hay đặt lịch được trong cụm này.';

  @override
  String get adminClustersConfigureTariff => 'Cấu hình biểu giá';

  @override
  String get adminClustersEmpty => 'Chưa có cụm điều phối.';

  @override
  String adminClustersRowSubtitle(Object status, Object kw) {
    return '$status · Trần cụm $kw kW';
  }

  @override
  String get adminClustersEditPower => 'Chỉnh công suất';

  @override
  String adminReviewApproveTitle(Object id) {
    return 'Duyệt và kích hoạt trạm #$id?';
  }

  @override
  String adminReviewApproveMeta(
    Object clusterId,
    Object clusterName,
    Object kw,
    Object ports,
  ) {
    return 'Cụm #$clusterId$clusterName · trần trạm $kw kW · $ports cổng hoạt động';
  }

  @override
  String get adminReviewApproveBody =>
      'Trạm sẽ hiện trên bản đồ và nhận đặt lịch ngay; cụm sẽ được tối ưu lại.';

  @override
  String get adminReviewLater => 'Để sau';

  @override
  String get adminReviewApproveAction => 'Duyệt & kích hoạt';

  @override
  String get adminReviewFieldReason => 'Lý do';

  @override
  String adminReviewRejectTitle(Object id) {
    return 'Từ chối trạm #$id';
  }

  @override
  String adminReviewLockTitle(Object id) {
    return 'Khóa trạm #$id · request đã đặt sẽ bị hủy';
  }

  @override
  String get adminReviewActionReject => 'Từ chối';

  @override
  String get adminReviewActionUnverify => 'Gỡ duyệt · chuyển về chờ duyệt';

  @override
  String get adminReviewActionUnlock => 'Mở khóa';

  @override
  String get adminReviewActionLock => 'Khóa trạm';

  @override
  String get adminReviewEmpty => 'Chưa có trạm ở trạng thái này.';

  @override
  String adminReviewStationMeta(
    Object address,
    Object clusterId,
    Object status,
  ) {
    return '$address · Cụm #$clusterId · $status';
  }

  @override
  String adminReviewRefCoords(Object lat, Object lng) {
    return 'Tọa độ tham khảo · $lat, $lng';
  }

  @override
  String get adminReviewNeedCoords => 'Cần đủ vĩ độ và kinh độ để duyệt.';

  @override
  String get adminForecastTitle => 'Dự báo nhu cầu sạc';

  @override
  String get adminForecastNoHoldout => 'Chưa có sai số holdout';

  @override
  String adminForecastMetrics(Object mae, Object rmse) {
    return 'MAE $mae · RMSE $rmse lượt/giờ';
  }

  @override
  String get adminForecastLabelSim => 'Nhãn: Dự báo · dữ liệu Mô phỏng';

  @override
  String get adminForecastLabelReal =>
      'Nhãn: Dự báo · từ lượt check-in thực tế';

  @override
  String get adminForecastDisclaimer =>
      'Mô phỏng: dự báo số lượt sạc 24 giờ theo lịch sử check-in của cụm. Không dùng để điều khiển công suất.';

  @override
  String get adminForecastClusterLabel => 'Cụm';

  @override
  String get adminForecastModelLabel => 'Mô hình yêu cầu';

  @override
  String get adminForecastUseSimTitle => 'Dùng lịch sử mô phỏng';

  @override
  String get adminForecastUseSimSub =>
      'Thêm lượt check-in mô phỏng vào dữ liệu huấn luyện; kết quả mang nhãn Mô phỏng.';

  @override
  String get adminForecastRunning => 'Đang chạy…';

  @override
  String get adminForecastRunBtn => 'Chạy dự báo AI';

  @override
  String get adminForecastRetrainBtn => 'Huấn luyện lại mô hình';

  @override
  String get adminForecastNoHistoryTitle =>
      'Chưa có lịch sử check-in để dự báo';

  @override
  String get adminForecastNoHistoryWithSim =>
      'Cụm này chưa có lượt check-in nào, kể cả dữ liệu mô phỏng. Hãy nạp lịch sử mô phỏng (bước seed) rồi thử lại.';

  @override
  String get adminForecastNoHistoryRealOnly =>
      'Cụm này chưa có lượt check-in thực tế. Bật \"Dùng lịch sử mô phỏng\" để thử mô hình với dữ liệu mô phỏng.';

  @override
  String get adminForecastEnableSimBtn => 'Bật dữ liệu mô phỏng';

  @override
  String adminForecastTrainedHeader(Object hours, Object best) {
    return 'Đã huấn luyện $hours giờ lịch sử · Tốt nhất: $best';
  }

  @override
  String adminForecastResultHeader(
    Object clusterId,
    Object model,
    Object seconds,
  ) {
    return 'Cụm #$clusterId · Mô hình đã dùng: $model · chạy $seconds giây';
  }

  @override
  String adminForecastArrivalsUnit(Object count) {
    return '$count lượt';
  }

  @override
  String get adminTariffTitle => 'Biểu giá điện theo cụm';

  @override
  String adminTariffErrPrice(Object day, Object row) {
    return '$day dòng $row: giá điện phải là số không âm';
  }

  @override
  String adminTariffErrClock(Object day, Object row) {
    return '$day dòng $row: giờ phải có dạng HH:MM';
  }

  @override
  String adminTariffErrEndBeforeStart(Object day, Object start) {
    return '$day: giờ kết thúc phải sau giờ bắt đầu ($start)';
  }

  @override
  String get adminTariffIssueOverlap => 'chồng';

  @override
  String get adminTariffIssueGap => 'hở';

  @override
  String adminTariffErrGapOverlap(Object day, Object issue, Object time) {
    return '$day: biểu giá bị $issue tại $time';
  }

  @override
  String adminTariffErrCover24h(Object day) {
    return '$day: biểu giá phải phủ tới 24:00';
  }

  @override
  String get adminTariffErrNeedMonSatSun =>
      'Biểu giá phải có đủ Thứ 2 – Thứ 7 và Chủ nhật';

  @override
  String get adminTariffErrDateFmt => 'Ngày hiệu lực phải có dạng YYYY-MM-DD';

  @override
  String get adminTariffErrDatePast => 'Ngày hiệu lực không được ở quá khứ';

  @override
  String adminTariffSavedMsg(Object count, Object validFrom, Object opt) {
    return 'Đã lưu $count khung giá, hiệu lực từ $validFrom · $opt';
  }

  @override
  String get adminTariffIntroNote =>
      'Lưu sẽ thay toàn bộ biểu giá của cụm từ ngày hiệu lực. Mỗi loại ngày phải phủ kín 00:00–24:00, không hở, không chồng. Bộ cũ được đóng lại để giữ lịch sử; sau khi lưu, cụm được tối ưu lại theo giá mới.';

  @override
  String get adminTariffConvertedNote =>
      'Cụm đang dùng biểu giá WEEKDAY/WEEKEND. Editor đã chép sang MON_SAT/SUNDAY; hãy kiểm tra giá thứ Bảy trước khi lưu.';

  @override
  String get adminTariffEditorHeading => 'Soạn biểu giá';

  @override
  String get adminTariffHolidayNote =>
      'Khung ngày lễ được lưu nhưng chưa được áp dụng khi tính lịch (chưa có lịch ngày lễ). Để trống nếu không dùng.';

  @override
  String adminTariffDayEmpty(Object day) {
    return '$day chưa có khung giá.';
  }

  @override
  String get adminTariffAddWindow => 'Thêm khung';

  @override
  String get adminTariffValidFromLabel => 'Ngày hiệu lực (YYYY-MM-DD)';

  @override
  String adminTariffValidationHeader(Object errors) {
    return 'Chưa lưu, biểu giá còn lỗi:\n$errors';
  }

  @override
  String get adminTariffSaveBtn => 'Lưu biểu giá';

  @override
  String get adminTariffDiscardTitle => 'Bỏ biểu giá đang soạn?';

  @override
  String get adminTariffDiscardBody =>
      'Biểu giá đang soạn chưa được lưu. Rời đi sẽ mất các thay đổi này.';

  @override
  String get adminTariffStayBtn => 'Ở lại';

  @override
  String get adminTariffDiscardBtn => 'Bỏ thay đổi';

  @override
  String get adminTariffFieldStart => 'Bắt đầu';

  @override
  String get adminTariffFieldEnd => 'Kết thúc';

  @override
  String get adminTariffFieldBand => 'Khung';

  @override
  String get adminTariffFieldPrice => 'Giá (đ/kWh)';

  @override
  String get adminTariffRemoveTooltip => 'Xóa khung';

  @override
  String get adminTariffCurrentHeading => 'Khung giá đang có hiệu lực hôm nay';

  @override
  String get adminTariffCurrentEmpty => 'Chưa có biểu giá cho cụm này.';

  @override
  String get adminSolverEyebrow =>
      'Quản trị · optimization_job & optimization_run';

  @override
  String get adminSolverTitle => 'Giám sát solver & hàng đợi';

  @override
  String get adminSolverReload => 'Tải lại';

  @override
  String adminSolverClusterFallback(Object id) {
    return 'Cụm #$id';
  }

  @override
  String adminSolverStaleItem(Object cluster, Object time) {
    return '$cluster (từ $time)';
  }

  @override
  String adminSolverStaleBanner(Object items) {
    return 'Có event chờ hơn 1 giờ chưa được xử lý: $items. Kiểm tra worker và hàng đợi tối ưu.';
  }

  @override
  String get adminSolverFallbackThreshold =>
      'số request vượt ngưỡng của bộ giải chính';

  @override
  String get adminSolverFallbackTime => 'bộ giải chính hết thời gian cho phép';

  @override
  String get adminSolverFallbackSeed =>
      'bộ giải chính không cải thiện được nghiệm ban đầu';

  @override
  String get adminSolverFallbackError => 'bộ giải chính gặp lỗi';

  @override
  String adminSolverAckFailed(Object message) {
    return 'Không đánh dấu được: $message';
  }

  @override
  String adminSolverDeadUrgent(Object count, Object clusters, Object covered) {
    return '$count event hết lượt thử (DEAD) chưa có lượt tối ưu nào chạy sau đó$clusters. Kiểm tra AI Engine và worker rồi tối ưu lại cụm.$covered';
  }

  @override
  String adminSolverDeadCoveredExtra(Object count) {
    return ' $count event DEAD khác đã được lượt tối ưu sau phản ánh.';
  }

  @override
  String adminSolverDeadCoveredOnly(Object count) {
    return '$count event hết lượt thử (DEAD) đã được lượt tối ưu chạy sau đó phản ánh vào lịch; lịch hiện tại không bị ảnh hưởng.';
  }

  @override
  String get adminSolverAckButton => 'Đã xử lý';

  @override
  String get adminSolverKpiQueueDepth => 'Độ sâu hàng đợi';

  @override
  String adminSolverKpiQueueNote(Object pending, Object retrying, Object dead) {
    return '$pending chờ · $retrying thử lại · $dead event hết lượt thử';
  }

  @override
  String get adminSolverKpiJobs => 'Job chờ / đang chạy';

  @override
  String adminSolverKpiJobsNote(Object failed) {
    return 'Job lỗi chưa xếp lại: $failed';
  }

  @override
  String get adminSolverKpiFallback => 'FALLBACK / tổng run';

  @override
  String get adminSolverNoRunsYet => 'Chưa có lượt tối ưu';

  @override
  String get adminSolverKpiSolveMs => 'solve_ms trung bình';

  @override
  String adminSolverKpiSolveMsNote(Object max) {
    return 'Cao nhất $max · do AI báo, không gồm độ trễ API';
  }

  @override
  String get adminSolverQueueCardTitle => 'Hàng đợi theo cụm';

  @override
  String adminSolverUpdatedAt(Object time) {
    return 'Cập nhật $time';
  }

  @override
  String get adminSolverColDepth => 'Độ sâu';

  @override
  String get adminSolverColQueued => 'Job chờ';

  @override
  String get adminSolverColRunning => 'Đang chạy';

  @override
  String get adminSolverColFailed => 'Job lỗi';

  @override
  String get adminSolverColPendingEvents => 'Event chờ';

  @override
  String get adminSolverColRetrying => 'Thử lại';

  @override
  String get adminSolverColDead => 'Hết lượt';

  @override
  String get adminSolverColOldest => 'Event cũ nhất';

  @override
  String get adminSolverQueueFootnote =>
      'Độ sâu = event chờ + event chờ thử lại. Nhiều event cùng cụm được gom (coalesce) thành một job; event hết lượt thử không tính vào độ sâu.';

  @override
  String get adminSolverJobsCardTitle => 'Job tối ưu gần đây';

  @override
  String get adminSolverJobsEmpty => 'Chưa có job tối ưu nào.';

  @override
  String get adminSolverColTrigger => 'Kích hoạt';

  @override
  String get adminSolverColAttempts => 'Thử';

  @override
  String get adminSolverColQueuedAt => 'Xếp hàng';

  @override
  String get adminSolverColStatus => 'Trạng thái';

  @override
  String get adminSolverRunsCardTitle => 'Các lần chạy gần đây';

  @override
  String get adminSolverRunsSubtitle => 'Lượt vận hành, không gồm benchmark';

  @override
  String get adminSolverRunsEmpty => 'Chưa có lượt tối ưu vận hành nào.';

  @override
  String get adminSolverColAlgorithm => 'Thuật toán';

  @override
  String get adminSolverColShortfall => 'Thiếu kWh';

  @override
  String get adminSolverColStartedAt => 'Lúc';

  @override
  String get adminSolverRunsFootnote =>
      'FEASIBLE: lịch hợp lệ nhưng chưa chứng minh tối ưu · FALLBACK: dùng LLF, kèm lý do AI trả · INFEASIBLE/ERROR: không phát lịch.';

  @override
  String get adminSolverLeaseExpired => 'lease hết hạn – worker có thể đã dừng';

  @override
  String get adminSolverErrorFallbackCode => 'LỖI';

  @override
  String adminSolverRetryAt(Object time) {
    return 'Thử lại lúc $time';
  }

  @override
  String get adminBenchMilpLimitNote =>
      'MILP_MPC giải cả cụm bằng SCIP (chọn cả cổng), chỉ dùng để đối chiếu và kiểm chứng bài nhỏ; hệ thống xếp lịch bằng MASTER_LP. Số đo 14/12/2026 (seed 42, giá TOU, 10 s mỗi cụm, Intel i5-13420H): bài 8 request giải tối ưu; trên 22 kịch bản benchmark (47–344 request mỗi cụm) MILP_MPC tự xếp được 1/34 cụm (59 request), 30 cụm trả lịch LLF (FALLBACK), 3 cụm trên 250 request chuyển sang MASTER_LP.';

  @override
  String get adminBenchErrScenariosTimeout =>
      'Máy chủ không trả danh sách kịch bản trong 10 giây.';

  @override
  String get adminBenchErrScenariosLoad =>
      'Không tải được danh sách kịch bản benchmark.';

  @override
  String adminBenchRunningProgress(
    Object algorithm,
    Object index,
    Object total,
    Object requests,
  ) {
    return 'Đang chạy $algorithm ($index/$total) · $requests request';
  }

  @override
  String get adminBenchErrRunTimeout =>
      'Máy chủ chưa trả kết quả sau 125 giây.';

  @override
  String get adminBenchErrRunFailed =>
      'Không thể chạy benchmark cho kịch bản đã chọn.';

  @override
  String adminBenchErrReportFormat(Object message) {
    return 'Báo cáo benchmark bị thiếu hoặc sai định dạng. $message';
  }

  @override
  String get adminBenchErrReportTimeout =>
      'Máy chủ benchmark không phản hồi trong 10 giây. Hãy thử tải lại.';

  @override
  String get adminBenchErrUnauthorized =>
      'Hãy đăng nhập bằng tài khoản quản trị để xem benchmark.';

  @override
  String get adminBenchErrForbidden =>
      'Tài khoản hiện tại không có quyền xem benchmark.';

  @override
  String get adminBenchErrNotFound =>
      'Máy chủ không cung cấp dữ liệu benchmark.';

  @override
  String adminBenchErrServer(Object message) {
    return 'Máy chủ không tải được benchmark. $message';
  }

  @override
  String get adminBenchErrConnect =>
      'Không kết nối được máy chủ benchmark. Kiểm tra backend và địa chỉ API, rồi thử tải lại.';

  @override
  String get adminBenchTariffTouEvnExact =>
      'TOU EVN hạ áp 1.620 / 2.700 / 4.212 đ/kWh';

  @override
  String get adminBenchTariffFlatExact => 'Giá phẳng 2.700 đ/kWh (giả định)';

  @override
  String adminBenchTariffFixed(Object prices) {
    return 'Cố định $prices đ/kWh';
  }

  @override
  String adminBenchTariffTouEvn(Object prices) {
    return 'TOU EVN hạ áp $prices đ/kWh';
  }

  @override
  String adminBenchTariffTouAssumed(Object prices) {
    return 'TOU giả định $prices đ/kWh';
  }

  @override
  String get adminBenchSourceDb => 'Nguồn: DB (bảng benchmark_result)';

  @override
  String get adminBenchSourceFile => 'Nguồn: file benchmark_real.json';

  @override
  String adminBenchSourceOther(Object source) {
    return 'Nguồn: $source';
  }

  @override
  String get adminBenchMeasuredReal => 'Đo thật';

  @override
  String get adminBenchCodeVersionMissing => 'code_version chưa ghi';

  @override
  String adminBenchClusterItem(Object id, Object algo, Object status) {
    return 'Cụm $id · $algo · $status';
  }

  @override
  String get adminBenchRunnableBadge => 'Chạy được';

  @override
  String get adminBenchNotRunnableBadge => 'Chỉ có mô tả · không chạy được';

  @override
  String get adminBenchRealDataTag => 'Dữ liệu thật';

  @override
  String adminBenchScenarioId(Object id) {
    return 'Mã $id';
  }

  @override
  String get adminBenchNotInDb => 'Chưa đăng ký trong DB';

  @override
  String adminBenchSavedRuns(Object count) {
    return '$count lượt đã lưu';
  }

  @override
  String get adminBenchScenarioCardTitle => 'Kịch bản';

  @override
  String get adminBenchPage20Title =>
      'Ca kiểm chuẩn Trang 20 (snapshot gửi kèm)';

  @override
  String get adminBenchPage20Details =>
      'Mô phỏng · 4 request, báo cáo mục 16.5 · đăng ký vào DB sau lần chạy đầu tiên';

  @override
  String get adminBenchNotRunnableNote =>
      'Kịch bản này chỉ có mô tả (chưa có dữ liệu đầu vào cho AI Engine) nên không chạy được. Chọn kịch bản có nhãn \"Chạy được\".';

  @override
  String get adminBenchRepeatsLabel => 'Số lần lặp';

  @override
  String get adminBenchAlgosFallbackNote =>
      'Chưa đọc được danh sách thuật toán từ AI Engine; đang hiện các thuật toán theo hợp đồng API.';

  @override
  String get adminBenchLargeScenarioNote =>
      'Kịch bản lớn chạy lần lượt từng thuật toán, mỗi cụm một lượt giải; có thể mất vài phút.';

  @override
  String get adminBenchPickAtLeastOne => 'Chọn ít nhất một thuật toán.';

  @override
  String get adminBenchRunningBtn => 'Đang chạy benchmark…';

  @override
  String get adminBenchRunBtn => 'Chạy benchmark';

  @override
  String adminBenchLatestRunTitle(Object name) {
    return 'Lượt chạy vừa lưu · $name';
  }

  @override
  String adminBenchLatestRunMeta(
    Object version,
    Object seed,
    Object repeats,
    Object wait,
  ) {
    return 'code_version $version · seed $seed · $repeats lần lặp · chờ API $wait (gồm mạng, khác solve_ms)';
  }

  @override
  String adminBenchNotImplemented(Object list) {
    return 'AI Engine chưa hỗ trợ: $list (không lưu).';
  }

  @override
  String adminBenchLatestItemSub(Object actual, Object avg) {
    return 'Thực chạy $actual · thời gian giải TB $avg';
  }

  @override
  String adminBenchHistoryTitleAll(Object count) {
    return 'Kết quả đo · $count lượt';
  }

  @override
  String adminBenchHistoryTitleScenario(Object count, Object id) {
    return 'Kết quả đo · $count lượt · kịch bản $id';
  }

  @override
  String get adminBenchEyebrow => 'Quản trị · số đo từ máy chủ';

  @override
  String get adminBenchTitle => 'Benchmark thuật toán';

  @override
  String get adminBenchSimLabel => 'Kịch bản mô phỏng';

  @override
  String get adminBenchLoadingBtn => 'Đang tải…';

  @override
  String get adminBenchRetryLoad => 'Thử tải lại';

  @override
  String get adminBenchEmptyData =>
      'Chưa có dữ liệu benchmark thật. Máy chủ chưa cung cấp báo cáo có kết quả.';

  @override
  String get adminBenchFileSourceNote =>
      'Bảng benchmark_result còn rỗng: đang hiển thị báo cáo đo sẵn từ file benchmark_real.json. Chạy một kịch bản để lưu kết quả vào DB.';

  @override
  String get adminBenchShowAllScenarios => 'Xem mọi kịch bản';

  @override
  String get adminBenchColScenario => 'Kịch bản / request';

  @override
  String get adminBenchColTariff => 'Biểu giá';

  @override
  String get adminBenchColReqAlgo => 'Thuật toán yêu cầu';

  @override
  String get adminBenchColActualAlgo => 'Thuật toán thực chạy';

  @override
  String get adminBenchColOnTime => 'Đúng hạn';

  @override
  String get adminBenchColCost => 'Chi phí VND';

  @override
  String get adminBenchColPeak => 'Đỉnh kW';

  @override
  String get adminBenchColCapViol => 'Vượt trần';

  @override
  String get adminBenchColStatusReason => 'Trạng thái / lý do';

  @override
  String get adminBenchColProvenance => 'Nhãn · code_version';

  @override
  String adminBenchLlfThroughput(Object milestone) {
    return '$milestone\nbài test thông lượng LLF';
  }

  @override
  String get bookingAltTitle => 'Gợi ý giờ khác rẻ hơn';

  @override
  String get bookingAltSubtitle =>
      'Cùng trạm, giữ nguyên thời lượng đỗ. Tiết kiệm so với AI đề xuất trong khoảng đỗ hiện tại.';

  @override
  String bookingAltWindow(Object start, Object end) {
    return 'Đến $start–$end';
  }

  @override
  String bookingAltTariffPrice(Object tier, Object price) {
    return 'Giá $tier $price';
  }

  @override
  String bookingAltSaving(Object amount) {
    return 'Tiết kiệm khoảng $amount';
  }

  @override
  String bookingAltSavingWithPct(Object amount, Object percent) {
    return 'Tiết kiệm khoảng $amount ($percent%)';
  }

  @override
  String get bookingAltQuoteAction => 'Xem báo giá khung này';

  @override
  String get bookingAltHint =>
      'Bấm một khung để xem báo giá mới; giờ đỗ hiện tại chỉ đổi khi báo giá thành công.';
}
