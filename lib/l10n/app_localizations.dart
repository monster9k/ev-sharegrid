import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'EV ShareGrid'**
  String get appTitle;

  /// No description provided for @languageSectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ / Language'**
  String get languageSectionTitle;

  /// No description provided for @languageVietnamese.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get languageVietnamese;

  /// No description provided for @languageEnglish.
  ///
  /// In vi, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @commonCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get commonSave;

  /// No description provided for @commonSaveChanges.
  ///
  /// In vi, this message translates to:
  /// **'Lưu thay đổi'**
  String get commonSaveChanges;

  /// No description provided for @commonSaving.
  ///
  /// In vi, this message translates to:
  /// **'Đang lưu…'**
  String get commonSaving;

  /// No description provided for @commonSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Gửi'**
  String get commonSubmit;

  /// No description provided for @commonConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get commonConfirm;

  /// No description provided for @commonClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get commonRetry;

  /// No description provided for @commonRefresh.
  ///
  /// In vi, this message translates to:
  /// **'Làm mới'**
  String get commonRefresh;

  /// No description provided for @commonSignIn.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get commonSignIn;

  /// No description provided for @commonSignOut.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get commonSignOut;

  /// No description provided for @commonBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get commonBack;

  /// No description provided for @commonDelete.
  ///
  /// In vi, this message translates to:
  /// **'Xóa'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In vi, this message translates to:
  /// **'Thêm'**
  String get commonAdd;

  /// No description provided for @commonAll.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get commonAll;

  /// No description provided for @commonSimTag.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng'**
  String get commonSimTag;

  /// No description provided for @commonSimulatedData.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu mô phỏng'**
  String get commonSimulatedData;

  /// No description provided for @commonIllustration.
  ///
  /// In vi, this message translates to:
  /// **'Minh hoạ'**
  String get commonIllustration;

  /// No description provided for @commonScrollHorizontalHint.
  ///
  /// In vi, this message translates to:
  /// **'Kéo ngang để xem đủ các cột →'**
  String get commonScrollHorizontalHint;

  /// No description provided for @commonNone.
  ///
  /// In vi, this message translates to:
  /// **'—'**
  String get commonNone;

  /// No description provided for @apiErrUnauthorized.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'**
  String get apiErrUnauthorized;

  /// No description provided for @apiErrForbidden.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản không có quyền thực hiện thao tác này.'**
  String get apiErrForbidden;

  /// No description provided for @apiErrNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy dữ liệu cần mở.'**
  String get apiErrNotFound;

  /// No description provided for @apiErrTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ phản hồi quá lâu. Vui lòng thử lại.'**
  String get apiErrTimeout;

  /// No description provided for @apiErrConflict.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu vừa thay đổi. Vui lòng tải lại rồi thử lại.'**
  String get apiErrConflict;

  /// No description provided for @apiErrTooLarge.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu gửi lên quá lớn.'**
  String get apiErrTooLarge;

  /// No description provided for @apiErrInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu chưa hợp lệ. Vui lòng kiểm tra lại.'**
  String get apiErrInvalid;

  /// No description provided for @apiErrRateLimit.
  ///
  /// In vi, this message translates to:
  /// **'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.'**
  String get apiErrRateLimit;

  /// No description provided for @apiErrServer.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.'**
  String get apiErrServer;

  /// No description provided for @apiErrGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu chưa thực hiện được. Vui lòng thử lại.'**
  String get apiErrGeneric;

  /// No description provided for @apiErrConnectFallback.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối máy chủ. Vui lòng thử lại.'**
  String get apiErrConnectFallback;

  /// No description provided for @apiErrLoadFallback.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải dữ liệu từ máy chủ.'**
  String get apiErrLoadFallback;

  /// No description provided for @apiErrSessionChanged.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đã thay đổi.'**
  String get apiErrSessionChanged;

  /// No description provided for @apiErrInvalidAccessToken.
  ///
  /// In vi, this message translates to:
  /// **'API không trả access_token hợp lệ.'**
  String get apiErrInvalidAccessToken;

  /// No description provided for @apiErrSaveSessionFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể lưu phiên đăng nhập.'**
  String get apiErrSaveSessionFailed;

  /// No description provided for @apiErrInvalidList.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không trả danh sách {key} hợp lệ.'**
  String apiErrInvalidList(Object key);

  /// No description provided for @apiErrInvalidStationData.
  ///
  /// In vi, this message translates to:
  /// **'API chi tiết trạm không trả object data hợp lệ.'**
  String get apiErrInvalidStationData;

  /// No description provided for @apiErrRequestFailed.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu API thất bại.'**
  String get apiErrRequestFailed;

  /// No description provided for @apiErrInvalidJsonObject.
  ///
  /// In vi, this message translates to:
  /// **'API trả dữ liệu không đúng định dạng JSON object.'**
  String get apiErrInvalidJsonObject;

  /// No description provided for @benchmarkErrRequestCount.
  ///
  /// In vi, this message translates to:
  /// **'request_count phải là số nguyên dương.'**
  String get benchmarkErrRequestCount;

  /// No description provided for @benchmarkRepeatLabel.
  ///
  /// In vi, this message translates to:
  /// **'Lượt {repeat}'**
  String benchmarkRepeatLabel(Object repeat);

  /// No description provided for @benchmarkErrJsonObject.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải là một đối tượng JSON.'**
  String benchmarkErrJsonObject(Object field);

  /// No description provided for @benchmarkErrJsonList.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải là một danh sách JSON.'**
  String benchmarkErrJsonList(Object field);

  /// No description provided for @benchmarkErrAlgorithmList.
  ///
  /// In vi, this message translates to:
  /// **'actual_algorithms phải là một danh sách.'**
  String get benchmarkErrAlgorithmList;

  /// No description provided for @benchmarkErrMissingField.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu hoặc sai định dạng {field}.'**
  String benchmarkErrMissingField(Object field);

  /// No description provided for @jobPollerTempError.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lập lịch tạm lỗi.'**
  String get jobPollerTempError;

  /// No description provided for @jobPollerRetryAt.
  ///
  /// In vi, this message translates to:
  /// **'{message} Máy chủ sẽ thử lại lúc {time}.'**
  String jobPollerRetryAt(Object message, Object time);

  /// No description provided for @jobPollerStatusRetry.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc được trạng thái, đang thử lại… ({message})'**
  String jobPollerStatusRetry(Object message);

  /// No description provided for @jobPollerConnectionLost.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối tới máy chủ, đang thử lại…'**
  String get jobPollerConnectionLost;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In vi, this message translates to:
  /// **'Định vị trên máy đang tắt. Hãy bật định vị rồi thử lại.'**
  String get locationServiceDisabled;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa cấp quyền vị trí cho app.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionForever.
  ///
  /// In vi, this message translates to:
  /// **'Quyền vị trí đang bị chặn. Hãy mở lại trong Cài đặt của máy.'**
  String get locationPermissionForever;

  /// No description provided for @locationUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không lấy được vị trí hiện tại. Hãy thử lại.'**
  String get locationUnavailable;

  /// No description provided for @plateCarExamples.
  ///
  /// In vi, this message translates to:
  /// **'Ô tô: 43A-123.45 hoặc 43A-1234'**
  String get plateCarExamples;

  /// No description provided for @plateMotorbikeExamples.
  ///
  /// In vi, this message translates to:
  /// **'Xe máy: 43-B1 123.45 hoặc 43-B1 1234'**
  String get plateMotorbikeExamples;

  /// No description provided for @plateErrRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập biển số xe.'**
  String get plateErrRequired;

  /// No description provided for @plateVehicleCar.
  ///
  /// In vi, this message translates to:
  /// **'ô tô'**
  String get plateVehicleCar;

  /// No description provided for @plateVehicleMotorbike.
  ///
  /// In vi, this message translates to:
  /// **'xe máy'**
  String get plateVehicleMotorbike;

  /// No description provided for @plateVehicleGeneric.
  ///
  /// In vi, this message translates to:
  /// **'xe'**
  String get plateVehicleGeneric;

  /// No description provided for @plateErrInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Biển số {vehicleLabel} không hợp lệ. Ví dụ đúng: {examples}.'**
  String plateErrInvalid(Object vehicleLabel, Object examples);

  /// No description provided for @statusRequestPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ xếp lịch'**
  String get statusRequestPending;

  /// No description provided for @statusRequestScheduled.
  ///
  /// In vi, this message translates to:
  /// **'Đã xếp lịch'**
  String get statusRequestScheduled;

  /// No description provided for @statusRequestConfirmed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận'**
  String get statusRequestConfirmed;

  /// No description provided for @statusRequestCharging.
  ///
  /// In vi, this message translates to:
  /// **'Đang sạc'**
  String get statusRequestCharging;

  /// No description provided for @statusRequestDone.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get statusRequestDone;

  /// No description provided for @statusRequestCancelled.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy'**
  String get statusRequestCancelled;

  /// No description provided for @statusRequestFailed.
  ///
  /// In vi, this message translates to:
  /// **'Thất bại'**
  String get statusRequestFailed;

  /// No description provided for @statusRequestNoShow.
  ///
  /// In vi, this message translates to:
  /// **'Không đến'**
  String get statusRequestNoShow;

  /// No description provided for @statusStationPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ duyệt'**
  String get statusStationPending;

  /// No description provided for @statusStationActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoạt động'**
  String get statusStationActive;

  /// No description provided for @statusStationMaintenance.
  ///
  /// In vi, this message translates to:
  /// **'Bảo trì'**
  String get statusStationMaintenance;

  /// No description provided for @statusStationOffline.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng hoạt động'**
  String get statusStationOffline;

  /// No description provided for @statusStationRejected.
  ///
  /// In vi, this message translates to:
  /// **'Bị từ chối'**
  String get statusStationRejected;

  /// No description provided for @statusStationLocked.
  ///
  /// In vi, this message translates to:
  /// **'Bị khóa'**
  String get statusStationLocked;

  /// No description provided for @statusPortActive.
  ///
  /// In vi, this message translates to:
  /// **'Hoạt động'**
  String get statusPortActive;

  /// No description provided for @statusPortMaintenance.
  ///
  /// In vi, this message translates to:
  /// **'Bảo trì'**
  String get statusPortMaintenance;

  /// No description provided for @statusPortOffline.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng hoạt động'**
  String get statusPortOffline;

  /// No description provided for @statusPortOccupied.
  ///
  /// In vi, this message translates to:
  /// **'Đang bị chiếm'**
  String get statusPortOccupied;

  /// No description provided for @statusClusterActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang hoạt động'**
  String get statusClusterActive;

  /// No description provided for @statusClusterInactive.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng hoạt động'**
  String get statusClusterInactive;

  /// No description provided for @statusClusterPlanned.
  ///
  /// In vi, this message translates to:
  /// **'Đang lên kế hoạch'**
  String get statusClusterPlanned;

  /// No description provided for @statusSessionCharging.
  ///
  /// In vi, this message translates to:
  /// **'Đang sạc'**
  String get statusSessionCharging;

  /// No description provided for @statusSessionDone.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get statusSessionDone;

  /// No description provided for @statusSessionStopped.
  ///
  /// In vi, this message translates to:
  /// **'Đã dừng'**
  String get statusSessionStopped;

  /// No description provided for @statusSessionFailed.
  ///
  /// In vi, this message translates to:
  /// **'Thất bại'**
  String get statusSessionFailed;

  /// No description provided for @statusJobQueued.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ'**
  String get statusJobQueued;

  /// No description provided for @statusJobRunning.
  ///
  /// In vi, this message translates to:
  /// **'Đang giải'**
  String get statusJobRunning;

  /// No description provided for @statusJobCompleted.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất'**
  String get statusJobCompleted;

  /// No description provided for @statusJobFailed.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get statusJobFailed;

  /// No description provided for @statusJobSuperseded.
  ///
  /// In vi, this message translates to:
  /// **'Bị lượt mới thay'**
  String get statusJobSuperseded;

  /// No description provided for @statusJobDead.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua sau nhiều lần lỗi'**
  String get statusJobDead;

  /// No description provided for @statusJobPending.
  ///
  /// In vi, this message translates to:
  /// **'Chờ xử lý'**
  String get statusJobPending;

  /// No description provided for @statusJobProcessed.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get statusJobProcessed;

  /// No description provided for @solverHintOptimal.
  ///
  /// In vi, this message translates to:
  /// **'Tối ưu trong mô hình'**
  String get solverHintOptimal;

  /// No description provided for @solverHintFeasible.
  ///
  /// In vi, this message translates to:
  /// **'Hợp lệ, chưa chứng minh tối ưu'**
  String get solverHintFeasible;

  /// No description provided for @solverHintFallback.
  ///
  /// In vi, this message translates to:
  /// **'Dùng lịch dự phòng LLF'**
  String get solverHintFallback;

  /// No description provided for @solverHintInfeasible.
  ///
  /// In vi, this message translates to:
  /// **'Không xếp đủ theo ràng buộc'**
  String get solverHintInfeasible;

  /// No description provided for @solverHintError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi, không phát lệnh'**
  String get solverHintError;

  /// No description provided for @controlContinuous.
  ///
  /// In vi, this message translates to:
  /// **'Điều chỉnh liên tục'**
  String get controlContinuous;

  /// No description provided for @controlOnOff.
  ///
  /// In vi, this message translates to:
  /// **'Bật/tắt'**
  String get controlOnOff;

  /// No description provided for @dayTypeMonSat.
  ///
  /// In vi, this message translates to:
  /// **'Thứ 2 – Thứ 7'**
  String get dayTypeMonSat;

  /// No description provided for @dayTypeSunday.
  ///
  /// In vi, this message translates to:
  /// **'Chủ nhật'**
  String get dayTypeSunday;

  /// No description provided for @dayTypeHoliday.
  ///
  /// In vi, this message translates to:
  /// **'Ngày lễ'**
  String get dayTypeHoliday;

  /// No description provided for @dayTypeWeekday.
  ///
  /// In vi, this message translates to:
  /// **'Ngày thường'**
  String get dayTypeWeekday;

  /// No description provided for @dayTypeWeekend.
  ///
  /// In vi, this message translates to:
  /// **'Cuối tuần'**
  String get dayTypeWeekend;

  /// No description provided for @tariffOffPeak.
  ///
  /// In vi, this message translates to:
  /// **'Thấp điểm'**
  String get tariffOffPeak;

  /// No description provided for @tariffNormal.
  ///
  /// In vi, this message translates to:
  /// **'Bình thường'**
  String get tariffNormal;

  /// No description provided for @tariffPeak.
  ///
  /// In vi, this message translates to:
  /// **'Cao điểm'**
  String get tariffPeak;

  /// No description provided for @forecastBest.
  ///
  /// In vi, this message translates to:
  /// **'Tốt nhất đã huấn luyện'**
  String get forecastBest;

  /// No description provided for @forecastHourlyMean.
  ///
  /// In vi, this message translates to:
  /// **'Trung bình theo giờ'**
  String get forecastHourlyMean;

  /// No description provided for @vehicleTypeCar.
  ///
  /// In vi, this message translates to:
  /// **'Ô tô'**
  String get vehicleTypeCar;

  /// No description provided for @vehicleTypeMotorbike.
  ///
  /// In vi, this message translates to:
  /// **'Xe máy'**
  String get vehicleTypeMotorbike;

  /// No description provided for @vehicleTypeBoth.
  ///
  /// In vi, this message translates to:
  /// **'Ô tô và xe máy'**
  String get vehicleTypeBoth;

  /// No description provided for @sourceReal.
  ///
  /// In vi, this message translates to:
  /// **'Thực tế'**
  String get sourceReal;

  /// No description provided for @sourceSurvey.
  ///
  /// In vi, this message translates to:
  /// **'Khảo sát'**
  String get sourceSurvey;

  /// No description provided for @sourceSimulated.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng'**
  String get sourceSimulated;

  /// No description provided for @refRequest.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu #{id}'**
  String refRequest(Object id);

  /// No description provided for @refSession.
  ///
  /// In vi, this message translates to:
  /// **'Phiên sạc #{id}'**
  String refSession(Object id);

  /// No description provided for @optionKindAi.
  ///
  /// In vi, this message translates to:
  /// **'AI đề xuất'**
  String get optionKindAi;

  /// No description provided for @optionKindChargeNow.
  ///
  /// In vi, this message translates to:
  /// **'Sạc ngay'**
  String get optionKindChargeNow;

  /// No description provided for @optionKindEarliest.
  ///
  /// In vi, this message translates to:
  /// **'Xong sớm nhất'**
  String get optionKindEarliest;

  /// No description provided for @optionKindCustom.
  ///
  /// In vi, this message translates to:
  /// **'Tự chọn giờ'**
  String get optionKindCustom;

  /// No description provided for @optionBadgeAi.
  ///
  /// In vi, this message translates to:
  /// **'AI đề xuất · Rẻ nhất'**
  String get optionBadgeAi;

  /// No description provided for @optionBadgeChargeNow.
  ///
  /// In vi, this message translates to:
  /// **'Sạc ngay khi cắm'**
  String get optionBadgeChargeNow;

  /// No description provided for @optionBadgeEarliest.
  ///
  /// In vi, this message translates to:
  /// **'Xong sớm nhất'**
  String get optionBadgeEarliest;

  /// No description provided for @optionBadgeCustom.
  ///
  /// In vi, this message translates to:
  /// **'Tự chọn giờ'**
  String get optionBadgeCustom;

  /// No description provided for @optionSourceUser.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chọn: {label}'**
  String optionSourceUser(Object label);

  /// No description provided for @navHome.
  ///
  /// In vi, this message translates to:
  /// **'Trang chủ'**
  String get navHome;

  /// No description provided for @navMap.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ'**
  String get navMap;

  /// No description provided for @navSmart.
  ///
  /// In vi, this message translates to:
  /// **'Thông minh'**
  String get navSmart;

  /// No description provided for @navBookings.
  ///
  /// In vi, this message translates to:
  /// **'Lịch đặt'**
  String get navBookings;

  /// No description provided for @navProfile.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get navProfile;

  /// No description provided for @hostNavStations.
  ///
  /// In vi, this message translates to:
  /// **'Trạm của tôi'**
  String get hostNavStations;

  /// No description provided for @hostNavPorts.
  ///
  /// In vi, this message translates to:
  /// **'Cổng sạc & bảo trì'**
  String get hostNavPorts;

  /// No description provided for @hostNavSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sạc tại trạm'**
  String get hostNavSchedule;

  /// No description provided for @hostNavReport.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo tháng'**
  String get hostNavReport;

  /// No description provided for @adminNavClusters.
  ///
  /// In vi, this message translates to:
  /// **'Cụm điều phối'**
  String get adminNavClusters;

  /// No description provided for @adminNavReview.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt trạm'**
  String get adminNavReview;

  /// No description provided for @adminNavTariff.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá điện'**
  String get adminNavTariff;

  /// No description provided for @adminNavSolver.
  ///
  /// In vi, this message translates to:
  /// **'Giám sát solver'**
  String get adminNavSolver;

  /// No description provided for @adminNavBenchmark.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng & Benchmark'**
  String get adminNavBenchmark;

  /// No description provided for @adminNavForecast.
  ///
  /// In vi, this message translates to:
  /// **'Dự báo nhu cầu (thử nghiệm)'**
  String get adminNavForecast;

  /// No description provided for @adminNavAudit.
  ///
  /// In vi, this message translates to:
  /// **'Audit log'**
  String get adminNavAudit;

  /// No description provided for @portalHostTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cổng chủ trạm'**
  String get portalHostTitle;

  /// No description provided for @portalAdminTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị'**
  String get portalAdminTitle;

  /// No description provided for @portalHostSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Cổng chủ trạm (HOST)'**
  String get portalHostSubtitle;

  /// No description provided for @portalAdminSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Bảng quản trị (ADMIN)'**
  String get portalAdminSubtitle;

  /// No description provided for @portalHostAvatar.
  ///
  /// In vi, this message translates to:
  /// **'CT'**
  String get portalHostAvatar;

  /// No description provided for @portalAdminAvatar.
  ///
  /// In vi, this message translates to:
  /// **'QT'**
  String get portalAdminAvatar;

  /// No description provided for @portalHostFallbackName.
  ///
  /// In vi, this message translates to:
  /// **'Chủ trạm'**
  String get portalHostFallbackName;

  /// No description provided for @portalAdminFallbackName.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị viên'**
  String get portalAdminFallbackName;

  /// No description provided for @portalOpenUserApp.
  ///
  /// In vi, this message translates to:
  /// **'Mở app người dùng'**
  String get portalOpenUserApp;

  /// No description provided for @chartNoTariffSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có biểu giá theo giờ'**
  String get chartNoTariffSemantics;

  /// No description provided for @chartTariffSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá theo giờ từ máy chủ'**
  String get chartTariffSemantics;

  /// No description provided for @chartSlotScheduleSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Biểu đồ lịch sạc theo slot 15 phút, trục giờ {ticks}'**
  String chartSlotScheduleSemantics(Object ticks);

  /// No description provided for @chartFreeGraceLegend.
  ///
  /// In vi, this message translates to:
  /// **'Thời gian rời cổng miễn phí'**
  String get chartFreeGraceLegend;

  /// No description provided for @chartLineDefaultSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Biểu đồ đường'**
  String get chartLineDefaultSemantics;

  /// No description provided for @locationPickerTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn vị trí trạm'**
  String get locationPickerTitle;

  /// No description provided for @locationPickerHint.
  ///
  /// In vi, this message translates to:
  /// **'Chạm vào bản đồ để đặt vị trí trạm.'**
  String get locationPickerHint;

  /// No description provided for @locationPickerEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa chọn vị trí.'**
  String get locationPickerEmpty;

  /// No description provided for @locationPickerCoords.
  ///
  /// In vi, this message translates to:
  /// **'Vĩ độ {lat} · Kinh độ {lng}'**
  String locationPickerCoords(Object lat, Object lng);

  /// No description provided for @locationPickerUseButton.
  ///
  /// In vi, this message translates to:
  /// **'Dùng vị trí này'**
  String get locationPickerUseButton;

  /// No description provided for @portalOptDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã tối ưu lại lịch cụm ({detail})'**
  String portalOptDone(Object detail);

  /// No description provided for @portalOptQueued.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi tối ưu lại lịch cụm'**
  String get portalOptQueued;

  /// No description provided for @portalOptNotNeeded.
  ///
  /// In vi, this message translates to:
  /// **'Không cần tối ưu lại lịch'**
  String get portalOptNotNeeded;

  /// No description provided for @portalOptWaiting.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ máy chủ tối ưu lại lịch'**
  String get portalOptWaiting;

  /// No description provided for @portalFieldRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập {field}.'**
  String portalFieldRequired(Object field);

  /// No description provided for @portalFieldMinLength.
  ///
  /// In vi, this message translates to:
  /// **'{field} cần ít nhất {min} ký tự.'**
  String portalFieldMinLength(Object field, Object min);

  /// No description provided for @portalFieldMustBeNumber.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải là số.'**
  String portalFieldMustBeNumber(Object field);

  /// No description provided for @portalFieldMustBeInteger.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải là số nguyên.'**
  String portalFieldMustBeInteger(Object field);

  /// No description provided for @portalFieldMinInclusive.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải từ {min} trở lên.'**
  String portalFieldMinInclusive(Object field, Object min);

  /// No description provided for @portalFieldMinExclusive.
  ///
  /// In vi, this message translates to:
  /// **'{field} phải lớn hơn {min}.'**
  String portalFieldMinExclusive(Object field, Object min);

  /// No description provided for @portalFieldMax.
  ///
  /// In vi, this message translates to:
  /// **'{field} không được lớn hơn {max}.'**
  String portalFieldMax(Object field, Object max);

  /// No description provided for @portalStationPickerLabel.
  ///
  /// In vi, this message translates to:
  /// **'Trạm (gõ tên để tìm)'**
  String get portalStationPickerLabel;

  /// No description provided for @sourceBadgeVerified.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get sourceBadgeVerified;

  /// No description provided for @sourceBadgeListed.
  ///
  /// In vi, this message translates to:
  /// **'Niêm yết'**
  String get sourceBadgeListed;

  /// No description provided for @sourceBadgeAssumed.
  ///
  /// In vi, this message translates to:
  /// **'Giả định'**
  String get sourceBadgeAssumed;

  /// No description provided for @sourceBadgeSimulated.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng'**
  String get sourceBadgeSimulated;

  /// No description provided for @sourceBadgeConfig.
  ///
  /// In vi, this message translates to:
  /// **'Cấu hình'**
  String get sourceBadgeConfig;

  /// No description provided for @sourceBadgeUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Chưa rõ'**
  String get sourceBadgeUnknown;

  /// No description provided for @sourceBadgeHostDeclared.
  ///
  /// In vi, this message translates to:
  /// **'Chủ trạm khai'**
  String get sourceBadgeHostDeclared;

  /// No description provided for @stationSourcePowerCap.
  ///
  /// In vi, this message translates to:
  /// **'Trần trạm {kw} kW'**
  String stationSourcePowerCap(Object kw);

  /// No description provided for @stationSourceOpen24h.
  ///
  /// In vi, this message translates to:
  /// **'Mở 24h'**
  String get stationSourceOpen24h;

  /// No description provided for @stationSourceOpenRange.
  ///
  /// In vi, this message translates to:
  /// **'Mở {open}–{close}'**
  String stationSourceOpenRange(Object open, Object close);

  /// No description provided for @stationSourcePorts.
  ///
  /// In vi, this message translates to:
  /// **'Cổng: {count}'**
  String stationSourcePorts(Object count);

  /// No description provided for @stationSourcePortsWithActive.
  ///
  /// In vi, this message translates to:
  /// **'Cổng: {count} ({active} hoạt động)'**
  String stationSourcePortsWithActive(Object count, Object active);

  /// No description provided for @stationSourceCoordinates.
  ///
  /// In vi, this message translates to:
  /// **'Tọa độ'**
  String get stationSourceCoordinates;

  /// No description provided for @stationSourceCoordinatesMissing.
  ///
  /// In vi, this message translates to:
  /// **'Tọa độ: chưa có'**
  String get stationSourceCoordinatesMissing;

  /// No description provided for @stationSourceApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đã duyệt'**
  String get stationSourceApproved;

  /// No description provided for @slotGridEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Trạm chưa có lịch được phân bổ.'**
  String get slotGridEmpty;

  /// No description provided for @slotGridTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Cổng {port} · yêu cầu #{requestId} · {kw} kW'**
  String slotGridTooltip(Object port, Object requestId, Object kw);

  /// No description provided for @slotGridHint.
  ///
  /// In vi, this message translates to:
  /// **'Mỗi ô là một slot 15 phút; màu đậm hơn là công suất cao hơn. Chạm hoặc rê chuột vào ô để xem yêu cầu.'**
  String get slotGridHint;

  /// No description provided for @notFoundTitle.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy trang'**
  String get notFoundTitle;

  /// No description provided for @notFoundBody.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ \"{path}\" không có trong ứng dụng. Có thể liên kết đã cũ hoặc gõ sai.'**
  String notFoundBody(Object path);

  /// No description provided for @notFoundGoHome.
  ///
  /// In vi, this message translates to:
  /// **'Về trang chính'**
  String get notFoundGoHome;

  /// No description provided for @onboardingTitle1.
  ///
  /// In vi, this message translates to:
  /// **'Tìm trạm sạc khắp Đà Nẵng'**
  String get onboardingTitle1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In vi, this message translates to:
  /// **'Sạc đúng giờ, trả ít tiền hơn'**
  String get onboardingTitle2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ trụ sạc, cùng giảm tải lưới điện'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody1.
  ///
  /// In vi, this message translates to:
  /// **'Trạm công cộng và điểm sạc chia sẻ của người dân trên cùng một bản đồ, xem cổng trống, công suất và giá trước khi đi.'**
  String get onboardingBody1;

  /// No description provided for @onboardingBody2.
  ///
  /// In vi, this message translates to:
  /// **'Cho biết pin hiện tại và giờ cần xe. Hệ thống xếp lịch vào khung giờ giá thấp, không vượt trần công suất trạm, và xe vẫn đủ pin trước giờ lấy.'**
  String get onboardingBody2;

  /// No description provided for @onboardingBody3.
  ///
  /// In vi, this message translates to:
  /// **'Có trụ sạc ở nhà hoặc cửa hàng? Mở cho cộng đồng vào giờ rảnh, tự đặt giá và nhận thêm thu nhập.'**
  String get onboardingBody3;

  /// No description provided for @onboardingSkip.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get onboardingSkip;

  /// No description provided for @onboardingStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get onboardingStart;

  /// No description provided for @onboardingContinue.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp tục'**
  String get onboardingContinue;

  /// No description provided for @onboardingAlreadyHaveAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tôi đã có tài khoản'**
  String get onboardingAlreadyHaveAccount;

  /// No description provided for @onboardingTagAvailable.
  ///
  /// In vi, this message translates to:
  /// **'60 kW · 2 trống'**
  String get onboardingTagAvailable;

  /// No description provided for @onboardingTagFull.
  ///
  /// In vi, this message translates to:
  /// **'Hết cổng'**
  String get onboardingTagFull;

  /// No description provided for @onboardingMapSea.
  ///
  /// In vi, this message translates to:
  /// **'BIỂN MỸ KHÊ'**
  String get onboardingMapSea;

  /// No description provided for @onboardingMapRiver.
  ///
  /// In vi, this message translates to:
  /// **'SÔNG HÀN'**
  String get onboardingMapRiver;

  /// No description provided for @onboardingGoodHoursTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giờ sạc tốt hôm nay'**
  String get onboardingGoodHoursTitle;

  /// No description provided for @onboardingAvoidPeakTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tránh khung giờ cao điểm'**
  String get onboardingAvoidPeakTitle;

  /// No description provided for @onboardingClusterTariffNote.
  ///
  /// In vi, this message translates to:
  /// **'Giá theo biểu giá của cụm'**
  String get onboardingClusterTariffNote;

  /// No description provided for @onboardingNodeHome.
  ///
  /// In vi, this message translates to:
  /// **'Nhà riêng'**
  String get onboardingNodeHome;

  /// No description provided for @onboardingNodeShop.
  ///
  /// In vi, this message translates to:
  /// **'Cửa hàng'**
  String get onboardingNodeShop;

  /// No description provided for @onboardingNodeApartment.
  ///
  /// In vi, this message translates to:
  /// **'Chung cư'**
  String get onboardingNodeApartment;

  /// No description provided for @onboardingNodeParking.
  ///
  /// In vi, this message translates to:
  /// **'Bãi đỗ'**
  String get onboardingNodeParking;

  /// No description provided for @loginDemoDriver.
  ///
  /// In vi, this message translates to:
  /// **'Tài xế'**
  String get loginDemoDriver;

  /// No description provided for @loginDemoHost.
  ///
  /// In vi, this message translates to:
  /// **'Chủ trạm'**
  String get loginDemoHost;

  /// No description provided for @loginDemoAdmin.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị'**
  String get loginDemoAdmin;

  /// No description provided for @loginErrNameLength.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên cần từ 1 đến 100 ký tự.'**
  String get loginErrNameLength;

  /// No description provided for @loginErrEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ email không hợp lệ.'**
  String get loginErrEmailInvalid;

  /// No description provided for @loginErrPasswordLength.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu cần từ 8 đến 128 ký tự.'**
  String get loginErrPasswordLength;

  /// No description provided for @loginErrPasswordMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Hai mật khẩu chưa khớp.'**
  String get loginErrPasswordMismatch;

  /// No description provided for @loginErrPasswordRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mật khẩu.'**
  String get loginErrPasswordRequired;

  /// No description provided for @loginErrWrongCredentials.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc mật khẩu không đúng.'**
  String get loginErrWrongCredentials;

  /// No description provided for @loginErrNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không thể kết nối máy chủ. Hãy kiểm tra kết nối và thử lại.'**
  String get loginErrNetwork;

  /// No description provided for @loginErrInvalidData.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ trả dữ liệu không hợp lệ.'**
  String get loginErrInvalidData;

  /// No description provided for @loginErrActionFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa thể hoàn tất thao tác. Vui lòng thử lại.'**
  String get loginErrActionFailed;

  /// No description provided for @loginActionCreatedAccount.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo tài khoản'**
  String get loginActionCreatedAccount;

  /// No description provided for @loginActionAuthenticated.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác thực'**
  String get loginActionAuthenticated;

  /// No description provided for @loginProfileLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'{action} nhưng chưa tải được hồ sơ. {message}'**
  String loginProfileLoadFailed(Object action, Object message);

  /// No description provided for @loginWelcome.
  ///
  /// In vi, this message translates to:
  /// **'Chào mừng đến\nEV ShareGrid'**
  String get loginWelcome;

  /// No description provided for @loginSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Mạng lưới sạc xe điện của người Đà Nẵng'**
  String get loginSubtitle;

  /// No description provided for @loginTabRegister.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký'**
  String get loginTabRegister;

  /// No description provided for @loginSessionExpired.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã hết hạn'**
  String get loginSessionExpired;

  /// No description provided for @loginFieldFullName.
  ///
  /// In vi, this message translates to:
  /// **'Họ tên'**
  String get loginFieldFullName;

  /// No description provided for @loginFieldEmail.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get loginFieldEmail;

  /// No description provided for @loginFieldPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get loginFieldPassword;

  /// No description provided for @loginFieldConfirmPassword.
  ///
  /// In vi, this message translates to:
  /// **'Nhập lại mật khẩu'**
  String get loginFieldConfirmPassword;

  /// No description provided for @loginShowPassword.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get loginShowPassword;

  /// No description provided for @loginHidePassword.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get loginHidePassword;

  /// No description provided for @loginSubmitting.
  ///
  /// In vi, this message translates to:
  /// **'Đang gửi…'**
  String get loginSubmitting;

  /// No description provided for @loginCreateAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get loginCreateAccount;

  /// No description provided for @loginEnterApp.
  ///
  /// In vi, this message translates to:
  /// **'Vào ứng dụng'**
  String get loginEnterApp;

  /// No description provided for @loginSessionHintWeb.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập được khôi phục khi tải lại trang.'**
  String get loginSessionHintWeb;

  /// No description provided for @loginSessionHintApp.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập được giữ khi mở lại ứng dụng.'**
  String get loginSessionHintApp;

  /// No description provided for @loginDemoTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập nhanh (Demo)'**
  String get loginDemoTitle;

  /// No description provided for @profileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản'**
  String get profileTitle;

  /// No description provided for @profileSignInPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để xem thông tin tài khoản.'**
  String get profileSignInPrompt;

  /// No description provided for @profileEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa hồ sơ'**
  String get profileEditTitle;

  /// No description provided for @profileFieldFullName.
  ///
  /// In vi, this message translates to:
  /// **'Họ và tên'**
  String get profileFieldFullName;

  /// No description provided for @profileErrFullNameRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập họ và tên'**
  String get profileErrFullNameRequired;

  /// No description provided for @profileFieldPhone.
  ///
  /// In vi, this message translates to:
  /// **'Số điện thoại'**
  String get profileFieldPhone;

  /// No description provided for @profilePhoneHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: 0901234567'**
  String get profilePhoneHint;

  /// No description provided for @profileUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật hồ sơ thành công!'**
  String get profileUpdated;

  /// No description provided for @profileChangePasswordTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mật khẩu'**
  String get profileChangePasswordTitle;

  /// No description provided for @profileFieldCurrentPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu hiện tại'**
  String get profileFieldCurrentPassword;

  /// No description provided for @profileErrCurrentPasswordRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập mật khẩu hiện tại'**
  String get profileErrCurrentPasswordRequired;

  /// No description provided for @profileFieldNewPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu mới'**
  String get profileFieldNewPassword;

  /// No description provided for @profilePasswordHelper.
  ///
  /// In vi, this message translates to:
  /// **'Từ 8 đến 128 ký tự'**
  String get profilePasswordHelper;

  /// No description provided for @profileErrNewPasswordLength.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu mới cần từ 8 đến 128 ký tự.'**
  String get profileErrNewPasswordLength;

  /// No description provided for @profileFieldConfirmNewPassword.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận mật khẩu mới'**
  String get profileFieldConfirmNewPassword;

  /// No description provided for @profileErrConfirmMismatch.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu xác nhận không khớp'**
  String get profileErrConfirmMismatch;

  /// No description provided for @profileChangingPassword.
  ///
  /// In vi, this message translates to:
  /// **'Đang đổi…'**
  String get profileChangingPassword;

  /// No description provided for @profilePasswordChanged.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mật khẩu thành công!'**
  String get profilePasswordChanged;

  /// No description provided for @profileManageVehicles.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý xe'**
  String get profileManageVehicles;

  /// No description provided for @profileNotifications.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get profileNotifications;

  /// No description provided for @homeCityDaNang.
  ///
  /// In vi, this message translates to:
  /// **'Đà Nẵng'**
  String get homeCityDaNang;

  /// No description provided for @homeGreetingGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Chào bạn'**
  String get homeGreetingGeneric;

  /// No description provided for @homeGreetingNamed.
  ///
  /// In vi, this message translates to:
  /// **'Chào {name}'**
  String homeGreetingNamed(Object name);

  /// No description provided for @homeNotificationsUnread.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo ({count} chưa đọc)'**
  String homeNotificationsUnread(int count);

  /// No description provided for @homeTariffTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khung giờ biểu giá'**
  String get homeTariffTitle;

  /// No description provided for @homeCurrentHour.
  ///
  /// In vi, this message translates to:
  /// **'Hiện tại: {hour}h'**
  String homeCurrentHour(Object hour);

  /// No description provided for @homeTariffLoadFailed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa tải được biểu giá từ máy chủ.'**
  String get homeTariffLoadFailed;

  /// No description provided for @homeActionBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch'**
  String get homeActionBook;

  /// No description provided for @homeActionSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch'**
  String get homeActionSchedule;

  /// No description provided for @homeActionMyVehicles.
  ///
  /// In vi, this message translates to:
  /// **'Xe của tôi'**
  String get homeActionMyVehicles;

  /// No description provided for @homeActiveStations.
  ///
  /// In vi, this message translates to:
  /// **'Trạm đang hoạt động'**
  String get homeActiveStations;

  /// No description provided for @homeViewMap.
  ///
  /// In vi, this message translates to:
  /// **'Xem bản đồ'**
  String get homeViewMap;

  /// No description provided for @homeNoActiveStations.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trạm đang hoạt động.'**
  String get homeNoActiveStations;

  /// No description provided for @homeStationFallback.
  ///
  /// In vi, this message translates to:
  /// **'Trạm sạc'**
  String get homeStationFallback;

  /// No description provided for @homeLatestSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch gần nhất'**
  String get homeLatestSchedule;

  /// No description provided for @homeSignInForSchedules.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập bằng tài khoản User để xem lịch sạc.'**
  String get homeSignInForSchedules;

  /// No description provided for @homeNoSchedules.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lịch sạc.'**
  String get homeNoSchedules;

  /// No description provided for @homeChargeSpan.
  ///
  /// In vi, this message translates to:
  /// **'Sạc {start}–{end}'**
  String homeChargeSpan(Object start, Object end);

  /// No description provided for @homePortLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cổng {port}'**
  String homePortLabel(Object port);

  /// No description provided for @garageTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xe của tôi'**
  String get garageTitle;

  /// No description provided for @garageAddButton.
  ///
  /// In vi, this message translates to:
  /// **'+ Thêm xe'**
  String get garageAddButton;

  /// No description provided for @garageSignInPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để xem xe đã đăng ký.'**
  String get garageSignInPrompt;

  /// No description provided for @garageEmptyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản chưa có xe đăng ký.'**
  String get garageEmptyTitle;

  /// No description provided for @garageEmptyBody.
  ///
  /// In vi, this message translates to:
  /// **'Thêm phương tiện để bắt đầu đặt lịch sạc tại các trạm.'**
  String get garageEmptyBody;

  /// No description provided for @garageAddNow.
  ///
  /// In vi, this message translates to:
  /// **'Thêm xe ngay'**
  String get garageAddNow;

  /// No description provided for @garageDefaultSet.
  ///
  /// In vi, this message translates to:
  /// **'Đã đặt {vehicle} làm xe mặc định.'**
  String garageDefaultSet(Object vehicle);

  /// No description provided for @garageDefaultSetError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể đặt mặc định: {error}'**
  String garageDefaultSetError(Object error);

  /// No description provided for @garageThisVehicle.
  ///
  /// In vi, this message translates to:
  /// **'xe này'**
  String get garageThisVehicle;

  /// No description provided for @garageDeleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa xe {plate}?'**
  String garageDeleteTitle(Object plate);

  /// No description provided for @garageDeleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Hành động này sẽ xóa xe khỏi tài khoản của bạn. Không thể hoàn tác.'**
  String get garageDeleteBody;

  /// No description provided for @garageDeleteConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận xóa'**
  String get garageDeleteConfirm;

  /// No description provided for @garageDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa xe {plate} thành công.'**
  String garageDeleted(Object plate);

  /// No description provided for @garageDeleteError.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi khi xóa xe: {error}'**
  String garageDeleteError(Object error);

  /// No description provided for @garageModelFallback.
  ///
  /// In vi, this message translates to:
  /// **'Mẫu xe'**
  String get garageModelFallback;

  /// No description provided for @garageDefaultBadge.
  ///
  /// In vi, this message translates to:
  /// **'Mặc định'**
  String get garageDefaultBadge;

  /// No description provided for @garageVehicleSpecs.
  ///
  /// In vi, this message translates to:
  /// **'{connector} · Pin {battery} kWh · Tối đa {maxKw} kW'**
  String garageVehicleSpecs(Object connector, Object battery, Object maxKw);

  /// No description provided for @garageVehicleSpecsWithTarget.
  ///
  /// In vi, this message translates to:
  /// **'{connector} · Pin {battery} kWh · Tối đa {maxKw} kW · Sạc tới {target}%'**
  String garageVehicleSpecsWithTarget(
    Object connector,
    Object battery,
    Object maxKw,
    Object target,
  );

  /// No description provided for @garageSetDefaultButton.
  ///
  /// In vi, this message translates to:
  /// **'Đặt làm mặc định'**
  String get garageSetDefaultButton;

  /// No description provided for @garageEditShort.
  ///
  /// In vi, this message translates to:
  /// **'Sửa'**
  String get garageEditShort;

  /// No description provided for @garageDialogEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh sửa xe'**
  String get garageDialogEditTitle;

  /// No description provided for @garageDialogAddTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký xe mới'**
  String get garageDialogAddTitle;

  /// No description provided for @garageFieldModel.
  ///
  /// In vi, this message translates to:
  /// **'Mẫu xe'**
  String get garageFieldModel;

  /// No description provided for @garageErrModelRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng chọn mẫu xe'**
  String get garageErrModelRequired;

  /// No description provided for @garageFieldPlate.
  ///
  /// In vi, this message translates to:
  /// **'Biển số xe'**
  String get garageFieldPlate;

  /// No description provided for @garagePlateHintMotorbike.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: 43-B1 123.45'**
  String get garagePlateHintMotorbike;

  /// No description provided for @garagePlateHintCar.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: 43A-123.45'**
  String get garagePlateHintCar;

  /// No description provided for @garageFieldNickname.
  ///
  /// In vi, this message translates to:
  /// **'Tên gợi nhớ (tùy chọn)'**
  String get garageFieldNickname;

  /// No description provided for @garageNicknameHint.
  ///
  /// In vi, this message translates to:
  /// **'Ví dụ: Xe Cưng, VF8 Đi Làm'**
  String get garageNicknameHint;

  /// No description provided for @garageDefaultSocLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mức pin mục tiêu mặc định: {soc}%'**
  String garageDefaultSocLabel(Object soc);

  /// No description provided for @garageDefaultSocSemantics.
  ///
  /// In vi, this message translates to:
  /// **'Mức pin mục tiêu {soc} phần trăm'**
  String garageDefaultSocSemantics(Object soc);

  /// No description provided for @garageSetDefaultSwitch.
  ///
  /// In vi, this message translates to:
  /// **'Đặt làm xe mặc định'**
  String get garageSetDefaultSwitch;

  /// No description provided for @garageAddSubmit.
  ///
  /// In vi, this message translates to:
  /// **'Thêm xe'**
  String get garageAddSubmit;

  /// No description provided for @mapTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ trạm sạc'**
  String get mapTitle;

  /// No description provided for @mapSearchLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tìm trạm theo tên hoặc địa chỉ'**
  String get mapSearchLabel;

  /// No description provided for @mapAllVehicles.
  ///
  /// In vi, this message translates to:
  /// **'Mọi loại xe'**
  String get mapAllVehicles;

  /// No description provided for @mapAllConnectors.
  ///
  /// In vi, this message translates to:
  /// **'Mọi đầu nối'**
  String get mapAllConnectors;

  /// No description provided for @mapAllDistances.
  ///
  /// In vi, this message translates to:
  /// **'Mọi khoảng cách'**
  String get mapAllDistances;

  /// No description provided for @mapFilterCollapse.
  ///
  /// In vi, this message translates to:
  /// **'Thu gọn'**
  String get mapFilterCollapse;

  /// No description provided for @mapFilterMoreCount.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm ({count})'**
  String mapFilterMoreCount(Object count);

  /// No description provided for @mapFilterMore.
  ///
  /// In vi, this message translates to:
  /// **'Xem thêm'**
  String get mapFilterMore;

  /// No description provided for @mapFilterOpenNow.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở cửa'**
  String get mapFilterOpenNow;

  /// No description provided for @mapDistanceFromCenter.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng cách tính từ trung tâm Đà Nẵng (chưa định vị).'**
  String get mapDistanceFromCenter;

  /// No description provided for @mapDistanceFromUser.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng cách tính từ vị trí của bạn.'**
  String get mapDistanceFromUser;

  /// No description provided for @mapNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy trạm phù hợp bộ lọc.'**
  String get mapNoMatch;

  /// No description provided for @mapStatusClosed.
  ///
  /// In vi, this message translates to:
  /// **'Chưa mở'**
  String get mapStatusClosed;

  /// No description provided for @mapDistanceAway.
  ///
  /// In vi, this message translates to:
  /// **'Cách {km} km'**
  String mapDistanceAway(Object km);

  /// No description provided for @mapViewDetail.
  ///
  /// In vi, this message translates to:
  /// **'Xem chi tiết'**
  String get mapViewDetail;

  /// No description provided for @mapStationCountHint.
  ///
  /// In vi, this message translates to:
  /// **'{count} trạm trên bản đồ · bấm vào điểm để xem nhanh'**
  String mapStationCountHint(int count);

  /// No description provided for @mapFreePortsSummary.
  ///
  /// In vi, this message translates to:
  /// **'{free}/{total} cổng trống'**
  String mapFreePortsSummary(Object free, Object total);

  /// No description provided for @mapServiceFeeSummary.
  ///
  /// In vi, this message translates to:
  /// **'phí dịch vụ {fee}'**
  String mapServiceFeeSummary(Object fee);

  /// No description provided for @mapMyLocationTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của tôi'**
  String get mapMyLocationTooltip;

  /// No description provided for @mapOsmBadge.
  ///
  /// In vi, this message translates to:
  /// **'Bản đồ OpenStreetMap'**
  String get mapOsmBadge;

  /// No description provided for @stationDetailTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết trạm'**
  String get stationDetailTitle;

  /// No description provided for @stationDetailInvalidId.
  ///
  /// In vi, this message translates to:
  /// **'Mã trạm không hợp lệ.'**
  String get stationDetailInvalidId;

  /// No description provided for @stationDetailNotActive.
  ///
  /// In vi, this message translates to:
  /// **'Chưa hoạt động'**
  String get stationDetailNotActive;

  /// No description provided for @stationDetailNoAddress.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có địa chỉ'**
  String get stationDetailNoAddress;

  /// No description provided for @stationDetailOpen247.
  ///
  /// In vi, this message translates to:
  /// **'Mở 24/7'**
  String get stationDetailOpen247;

  /// No description provided for @stationDetailPowerCap.
  ///
  /// In vi, this message translates to:
  /// **'Công suất trạm {kw} kW'**
  String stationDetailPowerCap(Object kw);

  /// No description provided for @stationDetailFreePortsNow.
  ///
  /// In vi, this message translates to:
  /// **'{free}/{total} cổng trống lúc này'**
  String stationDetailFreePortsNow(Object free, Object total);

  /// No description provided for @stationDetailCurrentPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá điện hiện tại {price}'**
  String stationDetailCurrentPrice(Object price);

  /// No description provided for @stationDetailServiceFee.
  ///
  /// In vi, this message translates to:
  /// **'Phí dịch vụ {fee}'**
  String stationDetailServiceFee(Object fee);

  /// No description provided for @stationDetailDirections.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ đường'**
  String get stationDetailDirections;

  /// No description provided for @stationDetailMapsError.
  ///
  /// In vi, this message translates to:
  /// **'Không thể mở Google Maps.'**
  String get stationDetailMapsError;

  /// No description provided for @stationDetailWalkInAction.
  ///
  /// In vi, this message translates to:
  /// **'Đang ở trạm? Sạc không đặt trước'**
  String get stationDetailWalkInAction;

  /// No description provided for @stationDetailTariffHeader.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá điện 24 giờ'**
  String get stationDetailTariffHeader;

  /// No description provided for @stationDetailTariffFootnote.
  ///
  /// In vi, this message translates to:
  /// **'Giá điện theo khung giờ của cụm (giờ Việt Nam); phí dịch vụ của trạm tính riêng.'**
  String get stationDetailTariffFootnote;

  /// No description provided for @stationDetailPortsHeader.
  ///
  /// In vi, this message translates to:
  /// **'Cổng sạc'**
  String get stationDetailPortsHeader;

  /// No description provided for @stationDetailNoPorts.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có cổng sạc trong danh mục.'**
  String get stationDetailNoPorts;

  /// No description provided for @stationDetailQuickCharge.
  ///
  /// In vi, this message translates to:
  /// **'Sạc ngay\nRời {time} · cần {soc}%'**
  String stationDetailQuickCharge(Object time, Object soc);

  /// No description provided for @stationDetailDetailedBooking.
  ///
  /// In vi, this message translates to:
  /// **'Đặt chi tiết'**
  String get stationDetailDetailedBooking;

  /// No description provided for @notificationsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thông báo'**
  String get notificationsTitle;

  /// No description provided for @notificationsSignInPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để xem thông báo.'**
  String get notificationsSignInPrompt;

  /// No description provided for @notificationsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có thông báo.'**
  String get notificationsEmpty;

  /// No description provided for @notificationsUnreadCount.
  ///
  /// In vi, this message translates to:
  /// **'{count} chưa đọc'**
  String notificationsUnreadCount(int count);

  /// No description provided for @notificationsLive.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật trực tiếp'**
  String get notificationsLive;

  /// No description provided for @notificationsPolling.
  ///
  /// In vi, this message translates to:
  /// **'Mất kết nối trực tiếp · tự tải lại định kỳ'**
  String get notificationsPolling;

  /// No description provided for @notificationsUrgentBadge.
  ///
  /// In vi, this message translates to:
  /// **'Khẩn · Cần chọn lịch mới'**
  String get notificationsUrgentBadge;

  /// No description provided for @notificationsIdleFeeBadge.
  ///
  /// In vi, this message translates to:
  /// **'Phí chiếm cổng'**
  String get notificationsIdleFeeBadge;

  /// No description provided for @notificationsUnreadDot.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc'**
  String get notificationsUnreadDot;

  /// No description provided for @notificationsViewSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch sạc'**
  String get notificationsViewSchedule;

  /// No description provided for @notificationsMarkRead.
  ///
  /// In vi, this message translates to:
  /// **'Đánh dấu đã đọc'**
  String get notificationsMarkRead;

  /// No description provided for @notificationsPortOnlyChange.
  ///
  /// In vi, this message translates to:
  /// **'Đổi cổng · Giờ giữ nguyên'**
  String get notificationsPortOnlyChange;

  /// No description provided for @notificationsVersionSingle.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản {version}'**
  String notificationsVersionSingle(Object version);

  /// No description provided for @notificationsVersionTransition.
  ///
  /// In vi, this message translates to:
  /// **'Phiên bản {previous} → {version}'**
  String notificationsVersionTransition(Object previous, Object version);

  /// No description provided for @notificationsDiffBefore.
  ///
  /// In vi, this message translates to:
  /// **'Trước: {value}'**
  String notificationsDiffBefore(Object value);

  /// No description provided for @notificationsDiffAfter.
  ///
  /// In vi, this message translates to:
  /// **'Sau: {value}'**
  String notificationsDiffAfter(Object value);

  /// No description provided for @notificationsDiffReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do: {reason}'**
  String notificationsDiffReason(Object reason);

  /// No description provided for @notificationsDiffShortfall.
  ///
  /// In vi, this message translates to:
  /// **'Điện còn thiếu: {oldKwh} → {newKwh} kWh'**
  String notificationsDiffShortfall(Object oldKwh, Object newKwh);

  /// No description provided for @notificationsNoSlots.
  ///
  /// In vi, this message translates to:
  /// **'không còn slot nào'**
  String get notificationsNoSlots;

  /// No description provided for @notificationsPortLower.
  ///
  /// In vi, this message translates to:
  /// **'cổng {port}'**
  String notificationsPortLower(Object port);

  /// No description provided for @notificationsUrgentOptionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phương án gợi ý mới'**
  String get notificationsUrgentOptionsTitle;

  /// No description provided for @notificationsChooseNewOption.
  ///
  /// In vi, this message translates to:
  /// **'Chọn phương án mới'**
  String get notificationsChooseNewOption;

  /// No description provided for @walkInTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sạc không đặt trước'**
  String get walkInTitle;

  /// No description provided for @walkInIntro.
  ///
  /// In vi, this message translates to:
  /// **'Đang ở trạm? Nhập mã trạm in trên trụ sạc (hoặc mở bằng mã QR). Giờ đến tính từ bây giờ; bạn vào hàng chờ của trạm.'**
  String get walkInIntro;

  /// No description provided for @walkInStationCodeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mã trạm (in trên trạm/QR)'**
  String get walkInStationCodeLabel;

  /// No description provided for @walkInErrStationCode.
  ///
  /// In vi, this message translates to:
  /// **'Nhập mã trạm là số in trên trạm hoặc mã QR.'**
  String get walkInErrStationCode;

  /// No description provided for @walkInErrSignInVehicle.
  ///
  /// In vi, this message translates to:
  /// **'Cần đăng nhập và có ít nhất một xe.'**
  String get walkInErrSignInVehicle;

  /// No description provided for @walkInErrMissingIds.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không trả request_id/job_id cho yêu cầu sạc.'**
  String get walkInErrMissingIds;

  /// No description provided for @walkInNoVehicles.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản chưa có xe. Thêm xe ở Garage trước khi sạc.'**
  String get walkInNoVehicles;

  /// No description provided for @walkInVehicleLabel.
  ///
  /// In vi, this message translates to:
  /// **'Xe'**
  String get walkInVehicleLabel;

  /// No description provided for @walkInLeaveAfter.
  ///
  /// In vi, this message translates to:
  /// **'Rời trạm sau'**
  String get walkInLeaveAfter;

  /// No description provided for @walkInHoursChip.
  ///
  /// In vi, this message translates to:
  /// **'{hours} giờ'**
  String walkInHoursChip(int hours);

  /// No description provided for @walkInLeaveApprox.
  ///
  /// In vi, this message translates to:
  /// **'Rời lúc khoảng {time}'**
  String walkInLeaveApprox(Object time);

  /// No description provided for @walkInCurrentSoc.
  ///
  /// In vi, this message translates to:
  /// **'Pin hiện tại {soc}%'**
  String walkInCurrentSoc(Object soc);

  /// No description provided for @walkInTargetSoc.
  ///
  /// In vi, this message translates to:
  /// **'Pin cần đạt {soc}%'**
  String walkInTargetSoc(Object soc);

  /// No description provided for @walkInJoinQueue.
  ///
  /// In vi, this message translates to:
  /// **'Vào hàng chờ'**
  String get walkInJoinQueue;

  /// No description provided for @walkInSchedulerFailed.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lập lịch chưa xếp được lịch.'**
  String get walkInSchedulerFailed;

  /// No description provided for @walkInRequestHeader.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu #{requestId} · trạm #{stationId}'**
  String walkInRequestHeader(Object requestId, Object stationId);

  /// No description provided for @walkInQueuePosition.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí {position} / {total}'**
  String walkInQueuePosition(Object position, Object total);

  /// No description provided for @walkInEtaUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Chưa ước tính được giờ tới lượt trước giờ rời.'**
  String get walkInEtaUnavailable;

  /// No description provided for @walkInEtaApprox.
  ///
  /// In vi, this message translates to:
  /// **'Tới lượt khoảng {time} (ước tính)'**
  String walkInEtaApprox(Object time);

  /// No description provided for @walkInEtaDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Giờ tới lượt là ước tính từ lịch đã xếp, không phải cam kết.'**
  String get walkInEtaDisclaimer;

  /// No description provided for @walkInPortHeld.
  ///
  /// In vi, this message translates to:
  /// **'Đã giữ cổng {port} cho bạn tới {time}'**
  String walkInPortHeld(Object port, Object time);

  /// No description provided for @walkInHoldWarning.
  ///
  /// In vi, this message translates to:
  /// **'Check-in trong {minutes} phút; quá hạn cổng chuyển cho người kế tiếp.'**
  String walkInHoldWarning(Object minutes);

  /// No description provided for @walkInPortSeated.
  ///
  /// In vi, this message translates to:
  /// **'Đã nhận cổng {port}'**
  String walkInPortSeated(Object port);

  /// No description provided for @walkInHoldExpiredTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã hết giờ giữ cổng'**
  String get walkInHoldExpiredTitle;

  /// No description provided for @walkInHoldExpiredBody.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu được đóng (không đến). Có thể vào hàng chờ lại.'**
  String get walkInHoldExpiredBody;

  /// No description provided for @walkInQueueState.
  ///
  /// In vi, this message translates to:
  /// **'Trạng thái hàng chờ: {state}'**
  String walkInQueueState(Object state);

  /// No description provided for @walkInStateUnknown.
  ///
  /// In vi, this message translates to:
  /// **'chưa rõ'**
  String get walkInStateUnknown;

  /// No description provided for @walkInSchedulingCluster.
  ///
  /// In vi, this message translates to:
  /// **'Đang xếp lịch cho cụm…'**
  String get walkInSchedulingCluster;

  /// No description provided for @walkInCheckIn.
  ///
  /// In vi, this message translates to:
  /// **'Check-in'**
  String get walkInCheckIn;

  /// No description provided for @walkInLeaveQueue.
  ///
  /// In vi, this message translates to:
  /// **'Rời hàng chờ'**
  String get walkInLeaveQueue;

  /// No description provided for @walkInRejoinQueue.
  ///
  /// In vi, this message translates to:
  /// **'Vào hàng chờ lại'**
  String get walkInRejoinQueue;

  /// No description provided for @sessionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch đặt của tôi'**
  String get sessionsTitle;

  /// No description provided for @sessionsFilterUpcoming.
  ///
  /// In vi, this message translates to:
  /// **'Sắp tới'**
  String get sessionsFilterUpcoming;

  /// No description provided for @sessionsSignInPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để xem lịch sạc.'**
  String get sessionsSignInPrompt;

  /// No description provided for @sessionsEmptyAll.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa có yêu cầu sạc nào được tạo.'**
  String get sessionsEmptyAll;

  /// No description provided for @sessionsEmptyFiltered.
  ///
  /// In vi, this message translates to:
  /// **'Không có yêu cầu nào ở trạng thái \"{filter}\".'**
  String sessionsEmptyFiltered(Object filter);

  /// No description provided for @sessionsNewBooking.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch sạc mới'**
  String get sessionsNewBooking;

  /// No description provided for @sessionsStopTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dừng sạc?'**
  String get sessionsStopTitle;

  /// No description provided for @sessionsCompleteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất sạc?'**
  String get sessionsCompleteTitle;

  /// No description provided for @sessionsStopBody.
  ///
  /// In vi, this message translates to:
  /// **'Phiên sạc của {ref} kết thúc ngay; các slot còn lại được nhả cho xe khác và cụm được tối ưu lại. Không thể hoàn tác.'**
  String sessionsStopBody(Object ref);

  /// No description provided for @sessionsCompleteBody.
  ///
  /// In vi, this message translates to:
  /// **'Phiên sạc của {ref} được đóng với lượng điện đã nạp tới lúc này. Không thể hoàn tác.'**
  String sessionsCompleteBody(Object ref);

  /// No description provided for @sessionsStopAction.
  ///
  /// In vi, this message translates to:
  /// **'Dừng sạc'**
  String get sessionsStopAction;

  /// No description provided for @sessionsCompleteAction.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn tất sạc'**
  String get sessionsCompleteAction;

  /// No description provided for @sessionsEndedNotice.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết thúc phiên sạc của {ref}'**
  String sessionsEndedNotice(Object ref);

  /// No description provided for @sessionsDeliveredSim.
  ///
  /// In vi, this message translates to:
  /// **'đã nạp {kwh} kWh (Mô phỏng)'**
  String sessionsDeliveredSim(Object kwh);

  /// No description provided for @sessionsClusterReoptimizing.
  ///
  /// In vi, this message translates to:
  /// **'cụm đang được tối ưu lại'**
  String get sessionsClusterReoptimizing;

  /// No description provided for @sessionsReportLateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Báo đến trễ'**
  String get sessionsReportLateTitle;

  /// No description provided for @sessionsReportLateBody.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đến mới = giờ đã đặt + số phút trễ. Lịch của cụm sẽ được tối ưu lại.'**
  String get sessionsReportLateBody;

  /// No description provided for @sessionsLateCommitmentWarning.
  ///
  /// In vi, this message translates to:
  /// **'Lịch này đang được cam kết cấp {kwh} kWh. Báo đến trễ sẽ bỏ cam kết đó; lịch mới có thể cấp ít điện hơn.'**
  String sessionsLateCommitmentWarning(Object kwh);

  /// No description provided for @sessionsLateMinutesOption.
  ///
  /// In vi, this message translates to:
  /// **'Trễ {minutes} phút'**
  String sessionsLateMinutesOption(Object minutes);

  /// No description provided for @sessionsLateReported.
  ///
  /// In vi, this message translates to:
  /// **'Đã báo đến trễ #{id}'**
  String sessionsLateReported(Object id);

  /// No description provided for @sessionsNewArrivalTime.
  ///
  /// In vi, this message translates to:
  /// **'giờ đến mới {time}'**
  String sessionsNewArrivalTime(Object time);

  /// No description provided for @sessionsOverstaySimNotice.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng rời trễ {minutes} phút (#{id})'**
  String sessionsOverstaySimNotice(Object minutes, Object id);

  /// No description provided for @sessionsIdleFeeCharged.
  ///
  /// In vi, this message translates to:
  /// **'phí chiếm cổng {fee}'**
  String sessionsIdleFeeCharged(Object fee);

  /// No description provided for @sessionsWithinGrace.
  ///
  /// In vi, this message translates to:
  /// **'trong thời gian ân hạn miễn phí'**
  String get sessionsWithinGrace;

  /// No description provided for @sessionsNextCarReallocated.
  ///
  /// In vi, this message translates to:
  /// **'đã điều phối lại xe kế tiếp'**
  String get sessionsNextCarReallocated;

  /// No description provided for @sessionsArrivalDeparture.
  ///
  /// In vi, this message translates to:
  /// **'Đến {arrival}  —  Rời {departure}'**
  String sessionsArrivalDeparture(Object arrival, Object departure);

  /// No description provided for @sessionsNeedEnergy.
  ///
  /// In vi, this message translates to:
  /// **'Nhu cầu: {kwh} kWh'**
  String sessionsNeedEnergy(Object kwh);

  /// No description provided for @sessionsCostLabel.
  ///
  /// In vi, this message translates to:
  /// **'Chi phí: {cost}'**
  String sessionsCostLabel(Object cost);

  /// No description provided for @sessionsIdleFeeLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phí chiếm cổng: {fee}'**
  String sessionsIdleFeeLabel(Object fee);

  /// No description provided for @sessionsCheckingIn.
  ///
  /// In vi, this message translates to:
  /// **'Đang check-in…'**
  String get sessionsCheckingIn;

  /// No description provided for @sessionsCheckInFrom.
  ///
  /// In vi, this message translates to:
  /// **'Check-in từ {time}'**
  String sessionsCheckInFrom(Object time);

  /// No description provided for @sessionsCheckInAtStation.
  ///
  /// In vi, this message translates to:
  /// **'Check-in tại trạm'**
  String get sessionsCheckInAtStation;

  /// No description provided for @sessionsOverstayDemoTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trình diễn rời trễ & phí chiếm cổng'**
  String get sessionsOverstayDemoTitle;

  /// No description provided for @sessionsOverstayDemoTag.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng rời trễ'**
  String get sessionsOverstayDemoTag;

  /// No description provided for @sessionsOverstay20.
  ///
  /// In vi, this message translates to:
  /// **'Rời trễ 20 phút'**
  String get sessionsOverstay20;

  /// No description provided for @sessionsOverstay40.
  ///
  /// In vi, this message translates to:
  /// **'Rời trễ 40 phút'**
  String get sessionsOverstay40;

  /// No description provided for @sessionsProgressTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiến độ phiên sạc'**
  String get sessionsProgressTitle;

  /// No description provided for @sessionsBatteryTarget.
  ///
  /// In vi, this message translates to:
  /// **'Pin ~{soc}% / {target}%'**
  String sessionsBatteryTarget(Object soc, Object target);

  /// No description provided for @sessionsBatteryCurrent.
  ///
  /// In vi, this message translates to:
  /// **'Pin ~{soc}%'**
  String sessionsBatteryCurrent(Object soc);

  /// No description provided for @sessionsDeliveredKwh.
  ///
  /// In vi, this message translates to:
  /// **'Đã nạp {kwh} kWh'**
  String sessionsDeliveredKwh(Object kwh);

  /// No description provided for @sessionsRemainingMinutes.
  ///
  /// In vi, this message translates to:
  /// **'Còn {minutes} phút'**
  String sessionsRemainingMinutes(Object minutes);

  /// No description provided for @sessionsIdleChargingBanner.
  ///
  /// In vi, this message translates to:
  /// **'Đang tính phí chiếm cổng: {rate} / 15 phút · đã tính {accrued}'**
  String sessionsIdleChargingBanner(Object rate, Object accrued);

  /// No description provided for @sessionsGraceCountdownBanner.
  ///
  /// In vi, this message translates to:
  /// **'Còn {countdown} để rời cổng miễn phí'**
  String sessionsGraceCountdownBanner(Object countdown);

  /// No description provided for @bookingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch sạc'**
  String get bookingTitle;

  /// No description provided for @bookingRescheduleTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đổi phương án lịch'**
  String get bookingRescheduleTitle;

  /// No description provided for @bookingErrSignInLoad.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để tải xe và trạm sạc của máy chủ.'**
  String get bookingErrSignInLoad;

  /// No description provided for @bookingErrNoActiveStations.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trạm nào đang hoạt động để đặt lịch.'**
  String get bookingErrNoActiveStations;

  /// No description provided for @bookingErrStationInactive.
  ///
  /// In vi, this message translates to:
  /// **'Trạm được chọn chưa hoạt động. Hãy chọn trạm khác.'**
  String get bookingErrStationInactive;

  /// No description provided for @bookingErrMissingContext.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu thông tin tài khoản, xe hoặc trạm từ máy chủ.'**
  String get bookingErrMissingContext;

  /// No description provided for @bookingErrQuoteExpired.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá đã hết hạn. Vui lòng làm mới báo giá.'**
  String get bookingErrQuoteExpired;

  /// No description provided for @bookingRescheduledSuccess.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi sang phương án lịch sạc mới.'**
  String get bookingRescheduledSuccess;

  /// No description provided for @bookingErrMissingIds.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không trả request_id/job_id cho yêu cầu đặt lịch.'**
  String get bookingErrMissingIds;

  /// No description provided for @bookingErrQuoteExpired2Min.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá đã hết hạn 2 phút. Hãy bấm Làm mới báo giá để cập nhật.'**
  String get bookingErrQuoteExpired2Min;

  /// No description provided for @bookingCustomStartTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tự chọn giờ bắt đầu sạc'**
  String get bookingCustomStartTitle;

  /// No description provided for @bookingCustomStartHint.
  ///
  /// In vi, this message translates to:
  /// **'Bước 15 phút trong khoảng xe đỗ {arrival}–{departure}. Báo giá tự cập nhật khi bạn chọn.'**
  String bookingCustomStartHint(Object arrival, Object departure);

  /// No description provided for @bookingJobTimedOut.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ vẫn đang xếp lịch cho yêu cầu #{requestId}. Bấm gửi lại để theo dõi tiếp (không tạo yêu cầu mới) hoặc xem ở mục Phiên sạc.'**
  String bookingJobTimedOut(Object requestId);

  /// No description provided for @bookingJobFailedFallback.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lập lịch không xếp được lịch.'**
  String get bookingJobFailedFallback;

  /// No description provided for @bookingJobStillPending.
  ///
  /// In vi, this message translates to:
  /// **'{message} Yêu cầu #{requestId} vẫn chờ xếp lịch.'**
  String bookingJobStillPending(Object message, Object requestId);

  /// No description provided for @bookingJobRejectedFallback.
  ///
  /// In vi, this message translates to:
  /// **'Không đọc được lượt tối ưu.'**
  String get bookingJobRejectedFallback;

  /// No description provided for @bookingErrDepartureBeforeArrival.
  ///
  /// In vi, this message translates to:
  /// **'Giờ lấy xe phải sau giờ đến.'**
  String get bookingErrDepartureBeforeArrival;

  /// No description provided for @bookingErrExceeds24h.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ trong 24 giờ xếp lịch, đến {end}.'**
  String bookingErrExceeds24h(Object end);

  /// No description provided for @bookingPickArrivalDate.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày đến'**
  String get bookingPickArrivalDate;

  /// No description provided for @bookingPickDepartureDate.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngày lấy xe'**
  String get bookingPickDepartureDate;

  /// No description provided for @bookingToday.
  ///
  /// In vi, this message translates to:
  /// **'Hôm nay'**
  String get bookingToday;

  /// No description provided for @bookingTomorrow.
  ///
  /// In vi, this message translates to:
  /// **'Ngày mai'**
  String get bookingTomorrow;

  /// No description provided for @bookingPickArrivalTime.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ đến'**
  String get bookingPickArrivalTime;

  /// No description provided for @bookingPickDepartureTime.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ lấy xe'**
  String get bookingPickDepartureTime;

  /// No description provided for @bookingPickAction.
  ///
  /// In vi, this message translates to:
  /// **'Chọn'**
  String get bookingPickAction;

  /// No description provided for @bookingHourLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giờ'**
  String get bookingHourLabel;

  /// No description provided for @bookingMinuteLabel.
  ///
  /// In vi, this message translates to:
  /// **'Phút'**
  String get bookingMinuteLabel;

  /// No description provided for @bookingStepInfo.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin'**
  String get bookingStepInfo;

  /// No description provided for @bookingStepOptions.
  ///
  /// In vi, this message translates to:
  /// **'Chọn lịch'**
  String get bookingStepOptions;

  /// No description provided for @bookingQuickStep2Title.
  ///
  /// In vi, this message translates to:
  /// **'2. Rời lúc mấy giờ, cần bao nhiêu %?'**
  String get bookingQuickStep2Title;

  /// No description provided for @bookingQuickPlugInHint.
  ///
  /// In vi, this message translates to:
  /// **'Cắm sạc từ {arrival} (slot 15 phút kế tiếp).'**
  String bookingQuickPlugInHint(Object arrival);

  /// No description provided for @bookingLeaveAtLabel.
  ///
  /// In vi, this message translates to:
  /// **'Rời lúc'**
  String get bookingLeaveAtLabel;

  /// No description provided for @bookingQuickHourChip.
  ///
  /// In vi, this message translates to:
  /// **'{time} (+{hours} giờ)'**
  String bookingQuickHourChip(Object time, Object hours);

  /// No description provided for @bookingOtherTime.
  ///
  /// In vi, this message translates to:
  /// **'Giờ khác'**
  String get bookingOtherTime;

  /// No description provided for @bookingDepartureSummary.
  ///
  /// In vi, this message translates to:
  /// **'Giờ rời: {time}'**
  String bookingDepartureSummary(Object time);

  /// No description provided for @bookingChargeToLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cần sạc tới'**
  String get bookingChargeToLabel;

  /// No description provided for @bookingPlugInSocLabel.
  ///
  /// In vi, this message translates to:
  /// **'Pin lúc cắm (ước tính)'**
  String get bookingPlugInSocLabel;

  /// No description provided for @bookingQuickEnergyEstimate.
  ///
  /// In vi, this message translates to:
  /// **'Cần khoảng {energy} kWh (ước tính từ {now}% → {target}%, pin {battery} kWh). Máy chủ xếp lịch dưới trần trạm/cụm và báo nếu thiếu.'**
  String bookingQuickEnergyEstimate(
    Object energy,
    Object now,
    Object target,
    Object battery,
  );

  /// No description provided for @bookingErrTargetGreaterThanPlugIn.
  ///
  /// In vi, this message translates to:
  /// **'Mức cần sạc phải lớn hơn pin lúc cắm.'**
  String get bookingErrTargetGreaterThanPlugIn;

  /// No description provided for @bookingJobRunningHint.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lập lịch đang xếp cổng, khung 15 phút và công suất cho toàn cụm.'**
  String get bookingJobRunningHint;

  /// No description provided for @bookingJobRetryingHint.
  ///
  /// In vi, this message translates to:
  /// **'Lượt tối ưu vừa lỗi, máy chủ sẽ tự thử lại.'**
  String get bookingJobRetryingHint;

  /// No description provided for @bookingJobQueuedHint.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã vào hàng đợi của cụm, chờ bộ lập lịch.'**
  String get bookingJobQueuedHint;

  /// No description provided for @bookingOptimizingButton.
  ///
  /// In vi, this message translates to:
  /// **'Đang tối ưu…'**
  String get bookingOptimizingButton;

  /// No description provided for @bookingOptimizingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đang tối ưu lịch'**
  String get bookingOptimizingTitle;

  /// No description provided for @bookingOptimizingSub.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu #{requestId} · lượt tối ưu #{jobId}'**
  String bookingOptimizingSub(Object requestId, Object jobId);

  /// No description provided for @bookingOptimizingFoot.
  ///
  /// In vi, this message translates to:
  /// **'Lịch được xếp chung với các yêu cầu đang hoạt động trong cụm; màn kết quả mở khi máy chủ có lịch.'**
  String get bookingOptimizingFoot;

  /// No description provided for @bookingChooseOptionsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chọn lịch sạc'**
  String get bookingChooseOptionsTitle;

  /// No description provided for @bookingParkedSpan.
  ///
  /// In vi, this message translates to:
  /// **'Đỗ {start}–{end}'**
  String bookingParkedSpan(Object start, Object end);

  /// No description provided for @bookingQuoteExpiredBar.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá đã hết hạn'**
  String get bookingQuoteExpiredBar;

  /// No description provided for @bookingQuoteValidBar.
  ///
  /// In vi, this message translates to:
  /// **'Báo giá còn hiệu lực {countdown}'**
  String bookingQuoteValidBar(Object countdown);

  /// No description provided for @bookingRefreshQuote.
  ///
  /// In vi, this message translates to:
  /// **'Làm mới báo giá'**
  String get bookingRefreshQuote;

  /// No description provided for @bookingCustomStartCardSub.
  ///
  /// In vi, this message translates to:
  /// **'Chọn giờ bắt đầu bước 15 phút trong khoảng xe đỗ'**
  String get bookingCustomStartCardSub;

  /// No description provided for @bookingPolicyWithFee.
  ///
  /// In vi, this message translates to:
  /// **'Sau khi xác nhận, giờ sạc được giữ cố định. Sạc xong có {grace} phút để rời cổng; quá {grace} phút tính {rate}% phí sạc (≈ {fee}) mỗi 15 phút.'**
  String bookingPolicyWithFee(Object grace, Object rate, Object fee);

  /// No description provided for @bookingPolicyNoFee.
  ///
  /// In vi, this message translates to:
  /// **'Sau khi xác nhận, giờ sạc được giữ cố định. Sạc xong có {grace} phút để rời cổng; quá {grace} phút tính {rate}% phí sạc mỗi 15 phút.'**
  String bookingPolicyNoFee(Object grace, Object rate);

  /// No description provided for @bookingConfirmRescheduleVerb.
  ///
  /// In vi, this message translates to:
  /// **'Đổi sang lịch này'**
  String get bookingConfirmRescheduleVerb;

  /// No description provided for @bookingConfirmBookVerb.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch này'**
  String get bookingConfirmBookVerb;

  /// No description provided for @bookingFindingOptions.
  ///
  /// In vi, this message translates to:
  /// **'Đang tìm lịch phù hợp…'**
  String get bookingFindingOptions;

  /// No description provided for @bookingViewOptionsBtn.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch sạc phù hợp'**
  String get bookingViewOptionsBtn;

  /// No description provided for @bookingSignInToBook.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập để đặt lịch'**
  String get bookingSignInToBook;

  /// No description provided for @bookingOpen247Lower.
  ///
  /// In vi, this message translates to:
  /// **'mở 24/7'**
  String get bookingOpen247Lower;

  /// No description provided for @bookingModeQuick.
  ///
  /// In vi, this message translates to:
  /// **'Nhanh 1 bước'**
  String get bookingModeQuick;

  /// No description provided for @bookingModeDetailed.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết'**
  String get bookingModeDetailed;

  /// No description provided for @bookingNoStationSelected.
  ///
  /// In vi, this message translates to:
  /// **'Chưa chọn trạm'**
  String get bookingNoStationSelected;

  /// No description provided for @bookingLoadingStations.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải danh sách trạm từ máy chủ.'**
  String get bookingLoadingStations;

  /// No description provided for @bookingStationMeta.
  ///
  /// In vi, this message translates to:
  /// **'Cụm {clusterId} · {hours} · trần trạm {power} kW'**
  String bookingStationMeta(Object clusterId, Object hours, Object power);

  /// No description provided for @bookingChangeStation.
  ///
  /// In vi, this message translates to:
  /// **'Đổi trạm'**
  String get bookingChangeStation;

  /// No description provided for @bookingStationShortFallback.
  ///
  /// In vi, this message translates to:
  /// **'Trạm'**
  String get bookingStationShortFallback;

  /// No description provided for @bookingStep1Vehicle.
  ///
  /// In vi, this message translates to:
  /// **'1. Chọn xe'**
  String get bookingStep1Vehicle;

  /// No description provided for @bookingNoVehiclesPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa đăng ký xe nào. Thêm xe để đặt lịch sạc.'**
  String get bookingNoVehiclesPrompt;

  /// No description provided for @bookingDefaultSuffix.
  ///
  /// In vi, this message translates to:
  /// **' (mặc định)'**
  String get bookingDefaultSuffix;

  /// No description provided for @bookingMaxKwPill.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa {kw} kW'**
  String bookingMaxKwPill(Object kw);

  /// No description provided for @bookingVehicleFromServer.
  ///
  /// In vi, this message translates to:
  /// **'Xe và thông số được tải từ tài khoản máy chủ. '**
  String get bookingVehicleFromServer;

  /// No description provided for @bookingStep2Time.
  ///
  /// In vi, this message translates to:
  /// **'2. Thời gian xe ở trạm'**
  String get bookingStep2Time;

  /// No description provided for @bookingArrivalLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đến'**
  String get bookingArrivalLabel;

  /// No description provided for @bookingDepartureLabel.
  ///
  /// In vi, this message translates to:
  /// **'Giờ lấy xe'**
  String get bookingDepartureLabel;

  /// No description provided for @bookingHourlyRoundingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Làm tròn theo giờ'**
  String get bookingHourlyRoundingTitle;

  /// No description provided for @bookingHourlyRoundingSub.
  ///
  /// In vi, this message translates to:
  /// **'Khối sạc bắt đầu lúc :00 và dài tròn giờ. Sau khi sạc xong có 15 phút rời cổng miễn phí.'**
  String get bookingHourlyRoundingSub;

  /// No description provided for @bookingStep3Soc.
  ///
  /// In vi, this message translates to:
  /// **'3. Mức pin'**
  String get bookingStep3Soc;

  /// No description provided for @bookingCurrentSocLabel.
  ///
  /// In vi, this message translates to:
  /// **'Pin hiện tại'**
  String get bookingCurrentSocLabel;

  /// No description provided for @bookingTargetSocLabel.
  ///
  /// In vi, this message translates to:
  /// **'Pin mục tiêu'**
  String get bookingTargetSocLabel;

  /// No description provided for @bookingEnergyNeededLabel.
  ///
  /// In vi, this message translates to:
  /// **'Năng lượng cần nạp'**
  String get bookingEnergyNeededLabel;

  /// No description provided for @bookingEnergyFormula.
  ///
  /// In vi, this message translates to:
  /// **'Ước tính ({target} − {now})% × {battery} kWh ÷ {eta} = {energy} kWh'**
  String bookingEnergyFormula(
    Object target,
    Object now,
    Object battery,
    Object eta,
    Object energy,
  );

  /// No description provided for @bookingErrSocOrder.
  ///
  /// In vi, this message translates to:
  /// **'Pin mục tiêu phải lớn hơn pin hiện tại'**
  String get bookingErrSocOrder;

  /// No description provided for @bookingPrecheckLabel.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra trước khi xem lịch'**
  String get bookingPrecheckLabel;

  /// No description provided for @bookingPrecheckConnectorTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đầu nối khớp'**
  String get bookingPrecheckConnectorTitle;

  /// No description provided for @bookingPrecheckConnectorOk.
  ///
  /// In vi, this message translates to:
  /// **'Xe {connector} – trạm có {count} cổng {connector} đang hoạt động ({codes}).'**
  String bookingPrecheckConnectorOk(
    Object connector,
    Object count,
    Object codes,
  );

  /// No description provided for @bookingPrecheckConnectorFail.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ chưa xác nhận cổng {connector} đang hoạt động tại trạm này.'**
  String bookingPrecheckConnectorFail(Object connector);

  /// No description provided for @bookingPrecheckSocTimeTitle.
  ///
  /// In vi, this message translates to:
  /// **'SOC & giờ hợp lệ'**
  String get bookingPrecheckSocTimeTitle;

  /// No description provided for @bookingPrecheckSocTimeOk.
  ///
  /// In vi, this message translates to:
  /// **'{now}% < {target}% ≤ 100%, giờ lấy xe sau giờ đến.'**
  String bookingPrecheckSocTimeOk(Object now, Object target);

  /// No description provided for @bookingPrecheckSocTimeFail.
  ///
  /// In vi, this message translates to:
  /// **'Cần pin hiện tại < pin mục tiêu ≤ 100% và giờ lấy xe sau giờ đến.'**
  String get bookingPrecheckSocTimeFail;

  /// No description provided for @bookingViewConflictRequest.
  ///
  /// In vi, this message translates to:
  /// **'Xem {ref} đang trùng'**
  String bookingViewConflictRequest(Object ref);

  /// No description provided for @bookingFallbackAutoBook.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lịch để hệ thống tự xếp'**
  String get bookingFallbackAutoBook;

  /// No description provided for @bookingOptionUnavailable.
  ///
  /// In vi, this message translates to:
  /// **'Không khả dụng'**
  String get bookingOptionUnavailable;

  /// No description provided for @bookingOptionShortfall.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu {kwh} kWh'**
  String bookingOptionShortfall(Object kwh);

  /// No description provided for @bookingOptionChargeArrow.
  ///
  /// In vi, this message translates to:
  /// **'Sạc {start} → {end}'**
  String bookingOptionChargeArrow(Object start, Object end);

  /// No description provided for @bookingOptionExpectedSoc.
  ///
  /// In vi, this message translates to:
  /// **'Pin {soc}%'**
  String bookingOptionExpectedSoc(Object soc);

  /// No description provided for @bookingOptionDeltaVsAi.
  ///
  /// In vi, this message translates to:
  /// **'+{delta} so với AI đề xuất'**
  String bookingOptionDeltaVsAi(Object delta);

  /// No description provided for @bookingEditCustomStart.
  ///
  /// In vi, this message translates to:
  /// **'Đổi giờ bắt đầu'**
  String get bookingEditCustomStart;

  /// No description provided for @bookingStationNumber.
  ///
  /// In vi, this message translates to:
  /// **'Trạm #{id}'**
  String bookingStationNumber(Object id);

  /// No description provided for @bookingSuggestionPorts.
  ///
  /// In vi, this message translates to:
  /// **'{count} cổng {connector}'**
  String bookingSuggestionPorts(Object count, Object connector);

  /// No description provided for @bookingServerSuggestions.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý từ máy chủ'**
  String get bookingServerSuggestions;

  /// No description provided for @bookingUseWindow.
  ///
  /// In vi, this message translates to:
  /// **'Dùng khung giờ {window}'**
  String bookingUseWindow(Object window);

  /// No description provided for @bookingOtherStationsHint.
  ///
  /// In vi, this message translates to:
  /// **'Trạm khác phù hợp (giữ nguyên giờ):'**
  String get bookingOtherStationsHint;

  /// No description provided for @resultTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả lịch sạc'**
  String get resultTitle;

  /// No description provided for @resultLoadErrorFallback.
  ///
  /// In vi, this message translates to:
  /// **'Không thể tải lịch từ máy chủ.'**
  String get resultLoadErrorFallback;

  /// No description provided for @resultConfirmedSnack.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận lịch. Khung giờ sạc của bạn đã được cố định.'**
  String get resultConfirmedSnack;

  /// No description provided for @resultCancelDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hủy lịch sạc?'**
  String get resultCancelDialogTitle;

  /// No description provided for @resultCancelDialogBody.
  ///
  /// In vi, this message translates to:
  /// **'Hủy {ref} sẽ giải phóng cổng sạc cho xe khác. Không thể hoàn tác.'**
  String resultCancelDialogBody(Object ref);

  /// No description provided for @resultKeepSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get resultKeepSchedule;

  /// No description provided for @resultCancelAction.
  ///
  /// In vi, this message translates to:
  /// **'Hủy lịch'**
  String get resultCancelAction;

  /// No description provided for @resultCancelling.
  ///
  /// In vi, this message translates to:
  /// **'Đang hủy…'**
  String get resultCancelling;

  /// No description provided for @resultCancelledSnack.
  ///
  /// In vi, this message translates to:
  /// **'Đã hủy lịch sạc.'**
  String get resultCancelledSnack;

  /// No description provided for @resultRescheduleAction.
  ///
  /// In vi, this message translates to:
  /// **'Đổi phương án'**
  String get resultRescheduleAction;

  /// No description provided for @resultConfirmAction.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận lịch'**
  String get resultConfirmAction;

  /// No description provided for @resultConfirming.
  ///
  /// In vi, this message translates to:
  /// **'Đang xác nhận…'**
  String get resultConfirming;

  /// No description provided for @resultCommitmentExact.
  ///
  /// In vi, this message translates to:
  /// **'Giữ khung {start}–{end} ngày {date} tại {station}. Hệ thống chỉ có thể đổi cổng, không đổi giờ.'**
  String resultCommitmentExact(
    Object start,
    Object end,
    Object date,
    Object station,
  );

  /// No description provided for @resultCommitmentGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Sau khi xác nhận, hệ thống giữ cứng khung giờ sạc và chỉ đổi cổng nếu cần.'**
  String get resultCommitmentGeneric;

  /// No description provided for @resultEmptyPrompt.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lịch sạc. Hãy gửi yêu cầu ở màn Đặt lịch.'**
  String get resultEmptyPrompt;

  /// No description provided for @resultPendingTitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đang chờ bộ xếp lịch.'**
  String get resultPendingTitle;

  /// No description provided for @resultPendingSub.
  ///
  /// In vi, this message translates to:
  /// **'Hệ thống sẽ tự cập nhật khi lượt tối ưu của cụm hoàn tất.'**
  String get resultPendingSub;

  /// No description provided for @resultDoneBanner.
  ///
  /// In vi, this message translates to:
  /// **'Phiên sạc đã hoàn tất. Các con số dưới đây phản ánh kết quả phiên sạc.'**
  String get resultDoneBanner;

  /// No description provided for @resultMetricSocUnplug.
  ///
  /// In vi, this message translates to:
  /// **'Pin lúc rút'**
  String get resultMetricSocUnplug;

  /// No description provided for @resultMetricSocLeave.
  ///
  /// In vi, this message translates to:
  /// **'Pin lúc rời'**
  String get resultMetricSocLeave;

  /// No description provided for @resultMetricEnergy.
  ///
  /// In vi, this message translates to:
  /// **'Điện nạp'**
  String get resultMetricEnergy;

  /// No description provided for @resultMetricTotal.
  ///
  /// In vi, this message translates to:
  /// **'Tổng'**
  String get resultMetricTotal;

  /// No description provided for @resultShortfallAlert.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu {kwh} kWh so với mục tiêu pin do giới hạn công suất trạm/cụm.'**
  String resultShortfallAlert(Object kwh);

  /// No description provided for @resultChartDoneTitle.
  ///
  /// In vi, this message translates to:
  /// **'Slot đã sạc'**
  String get resultChartDoneTitle;

  /// No description provided for @resultChartTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sạc theo thời gian'**
  String get resultChartTitle;

  /// No description provided for @resultChartSlotsSummary.
  ///
  /// In vi, this message translates to:
  /// **'{count} slot · {duration}'**
  String resultChartSlotsSummary(int count, Object duration);

  /// No description provided for @resultCommitmentTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cam kết & quy định'**
  String get resultCommitmentTitle;

  /// No description provided for @resultIdleRuleBody.
  ///
  /// In vi, this message translates to:
  /// **'Quy định rời cổng: miễn phí {grace} phút sau khi sạc xong; quá {grace} phút tính {rate}% phí sạc (≈ {fee}) mỗi 15 phút.'**
  String resultIdleRuleBody(Object grace, Object rate, Object fee);

  /// No description provided for @resultWhyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Vì sao có lịch này'**
  String get resultWhyTitle;

  /// No description provided for @resultWhyFallback.
  ///
  /// In vi, this message translates to:
  /// **'Lịch được xếp theo biểu giá điện và trần công suất hiện hữu của trạm/cụm.'**
  String get resultWhyFallback;

  /// No description provided for @resultFallbackNotice.
  ///
  /// In vi, this message translates to:
  /// **'Lịch dự phòng được tạo khi bộ giải chính quá giới hạn thời gian hoặc quy mô.'**
  String get resultFallbackNotice;

  /// No description provided for @resultSolveSeconds.
  ///
  /// In vi, this message translates to:
  /// **'{seconds} giây'**
  String resultSolveSeconds(Object seconds);

  /// No description provided for @resultConfirmedLockedBadge.
  ///
  /// In vi, this message translates to:
  /// **'Đã xác nhận · Giờ đã cố định'**
  String get resultConfirmedLockedBadge;

  /// No description provided for @resultAwaitingConfirmBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chờ xác nhận'**
  String get resultAwaitingConfirmBadge;

  /// No description provided for @resultNoWindow.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có khung giờ'**
  String get resultNoWindow;

  /// No description provided for @resultYourSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sạc của bạn'**
  String get resultYourSchedule;

  /// No description provided for @resultPlugInMilestone.
  ///
  /// In vi, this message translates to:
  /// **'Cắm xe {time}'**
  String resultPlugInMilestone(Object time);

  /// No description provided for @resultFinishMilestone.
  ///
  /// In vi, this message translates to:
  /// **'Sạc xong {time}'**
  String resultFinishMilestone(Object time);

  /// No description provided for @resultLeaveMilestone.
  ///
  /// In vi, this message translates to:
  /// **'Rời trạm {time}'**
  String resultLeaveMilestone(Object time);

  /// No description provided for @resultConfirmedTicketTitle.
  ///
  /// In vi, this message translates to:
  /// **'Phiếu lịch đã chốt'**
  String get resultConfirmedTicketTitle;

  /// No description provided for @resultTicketWindow.
  ///
  /// In vi, this message translates to:
  /// **'Khung giờ'**
  String get resultTicketWindow;

  /// No description provided for @resultTicketStationPort.
  ///
  /// In vi, this message translates to:
  /// **'Trạm & cổng'**
  String get resultTicketStationPort;

  /// No description provided for @resultTotalPayment.
  ///
  /// In vi, this message translates to:
  /// **'Tổng thanh toán'**
  String get resultTotalPayment;

  /// No description provided for @resultTicketIdleFooter.
  ///
  /// In vi, this message translates to:
  /// **'Rời cổng trong {grace} phút miễn phí · quá hạn {rate}% ({fee}) / 15 phút.'**
  String resultTicketIdleFooter(Object grace, Object rate, Object fee);

  /// No description provided for @resultMoreExpensiveThanAi.
  ///
  /// In vi, this message translates to:
  /// **'Đắt hơn AI đề xuất {amount}'**
  String resultMoreExpensiveThanAi(Object amount);

  /// No description provided for @resultSavedVsChargeNow.
  ///
  /// In vi, this message translates to:
  /// **'Tiết kiệm {amount} so với Sạc ngay'**
  String resultSavedVsChargeNow(Object amount);

  /// No description provided for @resultCostCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chi phí'**
  String get resultCostCardTitle;

  /// No description provided for @resultUnitPriceMissing.
  ///
  /// In vi, this message translates to:
  /// **'Đơn giá: —'**
  String get resultUnitPriceMissing;

  /// No description provided for @resultUnitPriceValue.
  ///
  /// In vi, this message translates to:
  /// **'Đơn giá: {price}'**
  String resultUnitPriceValue(Object price);

  /// No description provided for @resultServiceFee.
  ///
  /// In vi, this message translates to:
  /// **'Phí dịch vụ'**
  String get resultServiceFee;

  /// No description provided for @resultIdleFee.
  ///
  /// In vi, this message translates to:
  /// **'Phí chiếm cổng'**
  String get resultIdleFee;

  /// No description provided for @resultViewEachSlot.
  ///
  /// In vi, this message translates to:
  /// **'Xem từng slot ({count})'**
  String resultViewEachSlot(int count);

  /// No description provided for @resultCancelledNotice.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu sạc đã hủy. Các slot tương lai đã được giải phóng.'**
  String get resultCancelledNotice;

  /// No description provided for @resultNoShowNotice.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu đã chuyển sang không đến do không check-in trong thời gian ân hạn.'**
  String get resultNoShowNotice;

  /// No description provided for @resultFailedNotice.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu không được xếp lịch và đã đóng.'**
  String get resultFailedNotice;

  /// No description provided for @resultNoActiveSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Không còn lịch hiệu lực.'**
  String get resultNoActiveSchedule;

  /// No description provided for @resultFeasibilityFull.
  ///
  /// In vi, this message translates to:
  /// **'Đủ nhu cầu'**
  String get resultFeasibilityFull;

  /// No description provided for @resultFeasibilityPartial.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu một phần'**
  String get resultFeasibilityPartial;

  /// No description provided for @resultFeasibilityInfeasible.
  ///
  /// In vi, this message translates to:
  /// **'Không khả thi'**
  String get resultFeasibilityInfeasible;

  /// No description provided for @resultFeasibilityTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm tra khả thi khi đặt'**
  String get resultFeasibilityTitle;

  /// No description provided for @resultFeasibilityExpected.
  ///
  /// In vi, this message translates to:
  /// **'Dự kiến {expected}/{needed} kWh'**
  String resultFeasibilityExpected(Object expected, Object needed);

  /// No description provided for @resultFeasibilityAlternatives.
  ///
  /// In vi, this message translates to:
  /// **'Phương án khác'**
  String get resultFeasibilityAlternatives;

  /// No description provided for @resultAltOtherStation.
  ///
  /// In vi, this message translates to:
  /// **'Trạm khác cùng cụm'**
  String get resultAltOtherStation;

  /// No description provided for @resultAltShiftTime.
  ///
  /// In vi, this message translates to:
  /// **'Dời giờ'**
  String get resultAltShiftTime;

  /// No description provided for @resultAltGeneric.
  ///
  /// In vi, this message translates to:
  /// **'Phương án'**
  String get resultAltGeneric;

  /// No description provided for @resultAltExpectedKwh.
  ///
  /// In vi, this message translates to:
  /// **'{kwh} kWh dự kiến'**
  String resultAltExpectedKwh(Object kwh);

  /// No description provided for @commonDone.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get commonDone;

  /// No description provided for @bookingBatteryKwhPill.
  ///
  /// In vi, this message translates to:
  /// **'Pin {battery} kWh'**
  String bookingBatteryKwhPill(Object battery);

  /// No description provided for @hostBackInUnknown.
  ///
  /// In vi, this message translates to:
  /// **'Chưa rõ'**
  String get hostBackInUnknown;

  /// No description provided for @hostBackIn1h.
  ///
  /// In vi, this message translates to:
  /// **'Sau 1 giờ'**
  String get hostBackIn1h;

  /// No description provided for @hostBackIn2h.
  ///
  /// In vi, this message translates to:
  /// **'Sau 2 giờ'**
  String get hostBackIn2h;

  /// No description provided for @hostBackIn4h.
  ///
  /// In vi, this message translates to:
  /// **'Sau 4 giờ'**
  String get hostBackIn4h;

  /// No description provided for @hostBackIn1d.
  ///
  /// In vi, this message translates to:
  /// **'Sau 1 ngày'**
  String get hostBackIn1d;

  /// No description provided for @hostExpectedBackLabel.
  ///
  /// In vi, this message translates to:
  /// **'Dự kiến hoạt động lại'**
  String get hostExpectedBackLabel;

  /// No description provided for @hostExpectedBackAt.
  ///
  /// In vi, this message translates to:
  /// **'Dự kiến hoạt động lại {time} {date}'**
  String hostExpectedBackAt(Object time, Object date);

  /// No description provided for @hostNoStationsAccount.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trạm của tài khoản này.'**
  String get hostNoStationsAccount;

  /// No description provided for @hostStationNotOwned.
  ///
  /// In vi, this message translates to:
  /// **'Trạm không thuộc tài khoản này.'**
  String get hostStationNotOwned;

  /// No description provided for @hostStationNotOwnedBack.
  ///
  /// In vi, this message translates to:
  /// **'Trạm không thuộc tài khoản này · Quay về danh sách'**
  String get hostStationNotOwnedBack;

  /// No description provided for @hostScheduleGridTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sử dụng cổng theo slot 15 phút'**
  String get hostScheduleGridTitle;

  /// No description provided for @hostScheduleActiveSlotsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Slot theo lịch còn hiệu lực · {count}'**
  String hostScheduleActiveSlotsTitle(Object count);

  /// No description provided for @hostScheduleSlotSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu #{requestId} · Cổng {port} · Lịch v{version}'**
  String hostScheduleSlotSubtitle(
    Object requestId,
    Object port,
    Object version,
  );

  /// No description provided for @hostPortsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cổng sạc và bảo trì'**
  String get hostPortsTitle;

  /// No description provided for @hostPortsAddDialogTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm cổng sạc'**
  String get hostPortsAddDialogTitle;

  /// No description provided for @hostPortsFieldCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã cổng'**
  String get hostPortsFieldCode;

  /// No description provided for @hostPortsFieldConnector.
  ///
  /// In vi, this message translates to:
  /// **'Đầu nối'**
  String get hostPortsFieldConnector;

  /// No description provided for @hostPortsFieldControl.
  ///
  /// In vi, this message translates to:
  /// **'Kiểu điều khiển'**
  String get hostPortsFieldControl;

  /// No description provided for @hostPortsFieldMinPower.
  ///
  /// In vi, this message translates to:
  /// **'Công suất nhỏ nhất (kW)'**
  String get hostPortsFieldMinPower;

  /// No description provided for @hostPortsFieldMaxPower.
  ///
  /// In vi, this message translates to:
  /// **'Công suất lớn nhất (kW)'**
  String get hostPortsFieldMaxPower;

  /// No description provided for @hostPortsAddedMessage.
  ///
  /// In vi, this message translates to:
  /// **'Đã thêm cổng {code} · {status}'**
  String hostPortsAddedMessage(Object code, Object status);

  /// No description provided for @hostPortsEnableTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bật lại cổng {code}?'**
  String hostPortsEnableTitle(Object code);

  /// No description provided for @hostPortsMaintTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đưa cổng {code} vào bảo trì?'**
  String hostPortsMaintTitle(Object code);

  /// No description provided for @hostPortsOfflineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng cổng {code}?'**
  String hostPortsOfflineTitle(Object code);

  /// No description provided for @hostPortsEnableBody.
  ///
  /// In vi, this message translates to:
  /// **'Cổng sẽ nhận xe trở lại. Thao tác này tối ưu lại lịch của cả cụm và có thể đổi lịch của người dùng khác.'**
  String get hostPortsEnableBody;

  /// No description provided for @hostPortsDisableBody.
  ///
  /// In vi, this message translates to:
  /// **'Lịch tương lai trên cổng này được chuyển sang cổng khác nếu còn; nếu không, người dùng bị thiếu điện sẽ được báo. Thao tác này tối ưu lại lịch của cả cụm.'**
  String get hostPortsDisableBody;

  /// No description provided for @hostPortsChangedMessage.
  ///
  /// In vi, this message translates to:
  /// **'Cổng {code} · {status} · {opt}'**
  String hostPortsChangedMessage(Object code, Object status, Object opt);

  /// No description provided for @hostPortsAddButton.
  ///
  /// In vi, this message translates to:
  /// **'Thêm cổng'**
  String get hostPortsAddButton;

  /// No description provided for @hostPortsViewScheduleButton.
  ///
  /// In vi, this message translates to:
  /// **'Xem lịch trạm'**
  String get hostPortsViewScheduleButton;

  /// No description provided for @hostPortsReoptNote.
  ///
  /// In vi, this message translates to:
  /// **'Đổi trạng thái cổng sẽ tối ưu lại lịch của cả cụm.'**
  String get hostPortsReoptNote;

  /// No description provided for @hostPortsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Trạm chưa có cổng.'**
  String get hostPortsEmpty;

  /// No description provided for @hostPortsActionEnable.
  ///
  /// In vi, this message translates to:
  /// **'Bật lại cổng'**
  String get hostPortsActionEnable;

  /// No description provided for @hostPortsActionMaint.
  ///
  /// In vi, this message translates to:
  /// **'Đưa vào bảo trì'**
  String get hostPortsActionMaint;

  /// No description provided for @hostPortsActionOffline.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng cổng'**
  String get hostPortsActionOffline;

  /// No description provided for @hostReportCsvDownloaded.
  ///
  /// In vi, this message translates to:
  /// **'Đã tải {filename}'**
  String hostReportCsvDownloaded(Object filename);

  /// No description provided for @hostReportCsvCopied.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị không tải tệp được: đã chép nội dung {filename} vào bộ nhớ tạm'**
  String hostReportCsvCopied(Object filename);

  /// No description provided for @hostReportMonthLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tháng'**
  String get hostReportMonthLabel;

  /// No description provided for @hostReportDownloadCsv.
  ///
  /// In vi, this message translates to:
  /// **'Tải CSV'**
  String get hostReportDownloadCsv;

  /// No description provided for @hostReportSimFallbackNote.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng: số liệu ước tính theo lịch.'**
  String get hostReportSimFallbackNote;

  /// No description provided for @hostReportKpiRequests.
  ///
  /// In vi, this message translates to:
  /// **'Yêu cầu trong tháng'**
  String get hostReportKpiRequests;

  /// No description provided for @hostReportKpiRequestsNote.
  ///
  /// In vi, this message translates to:
  /// **'Hoàn thành {done} · Không đến {noShow} · Hủy {cancelled} · Thất bại {failed} · Đang mở {open}'**
  String hostReportKpiRequestsNote(
    Object done,
    Object noShow,
    Object cancelled,
    Object failed,
    Object open,
  );

  /// No description provided for @hostReportKpiEnergy.
  ///
  /// In vi, this message translates to:
  /// **'Điện năng đã nạp'**
  String get hostReportKpiEnergy;

  /// No description provided for @hostReportKpiSessions.
  ///
  /// In vi, this message translates to:
  /// **'{count} phiên'**
  String hostReportKpiSessions(Object count);

  /// No description provided for @hostReportKpiSessionsSim.
  ///
  /// In vi, this message translates to:
  /// **'{count} phiên · Mô phỏng'**
  String hostReportKpiSessionsSim(Object count);

  /// No description provided for @hostReportKpiSavings.
  ///
  /// In vi, this message translates to:
  /// **'Tiết kiệm so với Sạc ngay'**
  String get hostReportKpiSavings;

  /// No description provided for @hostReportKpiSavingsNote.
  ///
  /// In vi, this message translates to:
  /// **'Theo lịch {scheduled} · Sạc ngay {chargeNow}'**
  String hostReportKpiSavingsNote(Object scheduled, Object chargeNow);

  /// No description provided for @hostReportKpiPeak.
  ///
  /// In vi, this message translates to:
  /// **'Đỉnh công suất'**
  String get hostReportKpiPeak;

  /// No description provided for @hostReportKpiPeakAt.
  ///
  /// In vi, this message translates to:
  /// **' lúc {time} {date}'**
  String hostReportKpiPeakAt(Object time, Object date);

  /// No description provided for @hostReportKpiPeakNote.
  ///
  /// In vi, this message translates to:
  /// **'Đỉnh {peakKw} kW theo lịch{peakAt} · {pct}% trần {capKw} kW · {overCap} slot vượt trần'**
  String hostReportKpiPeakNote(
    Object peakKw,
    Object peakAt,
    Object pct,
    Object capKw,
    Object overCap,
  );

  /// No description provided for @hostReportKpiOnTime.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ đúng hạn'**
  String get hostReportKpiOnTime;

  /// No description provided for @hostReportKpiOnTimeNote.
  ///
  /// In vi, this message translates to:
  /// **'{onTime}/{done} yêu cầu hoàn thành'**
  String hostReportKpiOnTimeNote(Object onTime, Object done);

  /// No description provided for @hostReportKpiNoShow.
  ///
  /// In vi, this message translates to:
  /// **'Tỷ lệ không đến'**
  String get hostReportKpiNoShow;

  /// No description provided for @hostReportKpiNoShowNote.
  ///
  /// In vi, this message translates to:
  /// **'{count}/{total} yêu cầu'**
  String hostReportKpiNoShowNote(Object count, Object total);

  /// No description provided for @hostReportWithoutRefNote.
  ///
  /// In vi, this message translates to:
  /// **'{count} yêu cầu không còn lịch nên không có mốc Sạc ngay, không tính vào tiết kiệm.'**
  String hostReportWithoutRefNote(Object count);

  /// No description provided for @hostFilterPaused.
  ///
  /// In vi, this message translates to:
  /// **'Bảo trì / ngừng'**
  String get hostFilterPaused;

  /// No description provided for @hostFilterClosed.
  ///
  /// In vi, this message translates to:
  /// **'Bị từ chối / khóa'**
  String get hostFilterClosed;

  /// No description provided for @hostStationCreatedMsg.
  ///
  /// In vi, this message translates to:
  /// **'Trạm #{id} · {status}'**
  String hostStationCreatedMsg(Object id, Object status);

  /// No description provided for @hostStationUpdatedMsg.
  ///
  /// In vi, this message translates to:
  /// **'Trạm #{id} · {status} · {opt}'**
  String hostStationUpdatedMsg(Object id, Object status, Object opt);

  /// No description provided for @hostStationStatusOpenTitle.
  ///
  /// In vi, this message translates to:
  /// **'Mở lại trạm {name}?'**
  String hostStationStatusOpenTitle(Object name);

  /// No description provided for @hostStationStatusMaintTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đưa cả trạm {name} vào bảo trì?'**
  String hostStationStatusMaintTitle(Object name);

  /// No description provided for @hostStationStatusOfflineTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng cả trạm {name}?'**
  String hostStationStatusOfflineTitle(Object name);

  /// No description provided for @hostStationStatusOpenBody.
  ///
  /// In vi, this message translates to:
  /// **'Trạm nhận đặt lịch trở lại. Thao tác này tối ưu lại lịch của cả cụm.'**
  String get hostStationStatusOpenBody;

  /// No description provided for @hostStationStatusDisableBody.
  ///
  /// In vi, this message translates to:
  /// **'Mọi yêu cầu đã đặt chưa bắt đầu sạc ở trạm sẽ bị hủy và người dùng được thông báo; phiên đang sạc không bị ngắt. Thao tác này tối ưu lại lịch của cả cụm.'**
  String get hostStationStatusDisableBody;

  /// No description provided for @hostStationAffectedCancelled.
  ///
  /// In vi, this message translates to:
  /// **'{count} yêu cầu bị hủy'**
  String hostStationAffectedCancelled(Object count);

  /// No description provided for @hostStationActionEdit.
  ///
  /// In vi, this message translates to:
  /// **'Sửa trạm'**
  String get hostStationActionEdit;

  /// No description provided for @hostStationActionMaint.
  ///
  /// In vi, this message translates to:
  /// **'Bảo trì cả trạm'**
  String get hostStationActionMaint;

  /// No description provided for @hostStationActionOffline.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng cả trạm'**
  String get hostStationActionOffline;

  /// No description provided for @hostStationActionReopen.
  ///
  /// In vi, this message translates to:
  /// **'Mở lại trạm'**
  String get hostStationActionReopen;

  /// No description provided for @hostStationActionPorts.
  ///
  /// In vi, this message translates to:
  /// **'Xem cổng'**
  String get hostStationActionPorts;

  /// No description provided for @hostStationActionSchedule.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sạc'**
  String get hostStationActionSchedule;

  /// No description provided for @hostStationRegisterNew.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký trạm mới'**
  String get hostStationRegisterNew;

  /// No description provided for @hostStationSearchLabel.
  ///
  /// In vi, this message translates to:
  /// **'Tìm theo tên, địa chỉ, tỉnh hoặc mã trạm'**
  String get hostStationSearchLabel;

  /// No description provided for @hostStationCountSummary.
  ///
  /// In vi, this message translates to:
  /// **'{visible}/{total} trạm · trạm mới nhất ở đầu'**
  String hostStationCountSummary(Object visible, Object total);

  /// No description provided for @hostStationEmptyList.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trạm đăng ký.'**
  String get hostStationEmptyList;

  /// No description provided for @hostStationEmptyFilter.
  ///
  /// In vi, this message translates to:
  /// **'Không có trạm khớp bộ lọc.'**
  String get hostStationEmptyFilter;

  /// No description provided for @hostStationCardMeta.
  ///
  /// In vi, this message translates to:
  /// **'{address} · {status} · trần {kw} kW'**
  String hostStationCardMeta(Object address, Object status, Object kw);

  /// No description provided for @hostStationFormErrRequired.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập giá trị.'**
  String get hostStationFormErrRequired;

  /// No description provided for @hostStationFormErrNumber.
  ///
  /// In vi, this message translates to:
  /// **'Vui lòng nhập số hợp lệ.'**
  String get hostStationFormErrNumber;

  /// No description provided for @hostStationFormEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Sửa trạm #{id}'**
  String hostStationFormEditTitle(Object id);

  /// No description provided for @hostStationFormNoClusters.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có cụm điều phối nào đang hoạt động. Liên hệ ADMIN.'**
  String get hostStationFormNoClusters;

  /// No description provided for @hostStationFormEditHeader.
  ///
  /// In vi, this message translates to:
  /// **'Cụm #{clusterId} · {status}'**
  String hostStationFormEditHeader(Object clusterId, Object status);

  /// No description provided for @hostStationFormEditHeaderRejected.
  ///
  /// In vi, this message translates to:
  /// **'Cụm #{clusterId} · {status} · lưu sẽ gửi duyệt lại'**
  String hostStationFormEditHeaderRejected(Object clusterId, Object status);

  /// No description provided for @hostStationFormFieldCluster.
  ///
  /// In vi, this message translates to:
  /// **'Cụm điều phối'**
  String get hostStationFormFieldCluster;

  /// No description provided for @hostStationFormFieldName.
  ///
  /// In vi, this message translates to:
  /// **'Tên trạm'**
  String get hostStationFormFieldName;

  /// No description provided for @hostStationFormFieldAddress.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ'**
  String get hostStationFormFieldAddress;

  /// No description provided for @hostStationFormFieldProvince.
  ///
  /// In vi, this message translates to:
  /// **'Tỉnh/thành'**
  String get hostStationFormFieldProvince;

  /// No description provided for @hostStationFormFieldVehicleType.
  ///
  /// In vi, this message translates to:
  /// **'Loại xe phục vụ'**
  String get hostStationFormFieldVehicleType;

  /// No description provided for @hostStationFormOpen24h.
  ///
  /// In vi, this message translates to:
  /// **'Mở cửa 24 giờ'**
  String get hostStationFormOpen24h;

  /// No description provided for @hostStationFormOpenTime.
  ///
  /// In vi, this message translates to:
  /// **'Giờ mở cửa (HH:MM)'**
  String get hostStationFormOpenTime;

  /// No description provided for @hostStationFormOpenTimeErr.
  ///
  /// In vi, this message translates to:
  /// **'Nhập giờ dạng HH:MM, ví dụ 06:00.'**
  String get hostStationFormOpenTimeErr;

  /// No description provided for @hostStationFormCloseTime.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đóng cửa (HH:MM)'**
  String get hostStationFormCloseTime;

  /// No description provided for @hostStationFormCloseTimeErr.
  ///
  /// In vi, this message translates to:
  /// **'Nhập giờ dạng HH:MM, ví dụ 22:00.'**
  String get hostStationFormCloseTimeErr;

  /// No description provided for @hostStationFormCloseSameErr.
  ///
  /// In vi, this message translates to:
  /// **'Giờ đóng phải khác giờ mở (hoặc bật Mở cửa 24 giờ).'**
  String get hostStationFormCloseSameErr;

  /// No description provided for @hostStationFormPowerCap.
  ///
  /// In vi, this message translates to:
  /// **'Trần công suất trạm (kW)'**
  String get hostStationFormPowerCap;

  /// No description provided for @hostStationFormPowerCapErr.
  ///
  /// In vi, this message translates to:
  /// **'Trần công suất phải lớn hơn 0 (không phải tổng công suất cổng).'**
  String get hostStationFormPowerCapErr;

  /// No description provided for @hostStationFormServiceFee.
  ///
  /// In vi, this message translates to:
  /// **'Phí dịch vụ (đ/phiên)'**
  String get hostStationFormServiceFee;

  /// No description provided for @hostStationFormServiceFeeErr.
  ///
  /// In vi, this message translates to:
  /// **'Phí dịch vụ không được âm.'**
  String get hostStationFormServiceFeeErr;

  /// No description provided for @hostStationFormMaxSession.
  ///
  /// In vi, this message translates to:
  /// **'Thời lượng phiên tối đa (phút)'**
  String get hostStationFormMaxSession;

  /// No description provided for @hostStationFormMaxSessionErr.
  ///
  /// In vi, this message translates to:
  /// **'Nhập số phút nguyên trong khoảng 15–1440.'**
  String get hostStationFormMaxSessionErr;

  /// No description provided for @hostStationFormPickOnMap.
  ///
  /// In vi, this message translates to:
  /// **'Chọn vị trí trên bản đồ'**
  String get hostStationFormPickOnMap;

  /// No description provided for @hostStationFormLat.
  ///
  /// In vi, this message translates to:
  /// **'Vĩ độ · cần khi duyệt trạm'**
  String get hostStationFormLat;

  /// No description provided for @hostStationFormLatNeedLng.
  ///
  /// In vi, this message translates to:
  /// **'Nhập cả kinh độ.'**
  String get hostStationFormLatNeedLng;

  /// No description provided for @hostStationFormLatRange.
  ///
  /// In vi, this message translates to:
  /// **'Vĩ độ trong khoảng -90…90.'**
  String get hostStationFormLatRange;

  /// No description provided for @hostStationFormLng.
  ///
  /// In vi, this message translates to:
  /// **'Kinh độ · cần khi duyệt trạm'**
  String get hostStationFormLng;

  /// No description provided for @hostStationFormLngNeedLat.
  ///
  /// In vi, this message translates to:
  /// **'Nhập cả vĩ độ.'**
  String get hostStationFormLngNeedLat;

  /// No description provided for @hostStationFormLngRange.
  ///
  /// In vi, this message translates to:
  /// **'Kinh độ trong khoảng -180…180.'**
  String get hostStationFormLngRange;

  /// No description provided for @adminCheckOk.
  ///
  /// In vi, this message translates to:
  /// **'Đạt'**
  String get adminCheckOk;

  /// No description provided for @adminCheckWarn.
  ///
  /// In vi, this message translates to:
  /// **'Cảnh báo'**
  String get adminCheckWarn;

  /// No description provided for @adminCheckFail.
  ///
  /// In vi, this message translates to:
  /// **'Lỗi'**
  String get adminCheckFail;

  /// No description provided for @adminAuditActClusterCreated.
  ///
  /// In vi, this message translates to:
  /// **'Tạo cụm'**
  String get adminAuditActClusterCreated;

  /// No description provided for @adminAuditActClusterUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Sửa cụm'**
  String get adminAuditActClusterUpdated;

  /// No description provided for @adminAuditActTariffsReplaced.
  ///
  /// In vi, this message translates to:
  /// **'Thay biểu giá'**
  String get adminAuditActTariffsReplaced;

  /// No description provided for @adminAuditActStationCreated.
  ///
  /// In vi, this message translates to:
  /// **'Đăng ký trạm'**
  String get adminAuditActStationCreated;

  /// No description provided for @adminAuditActStationUpdated.
  ///
  /// In vi, this message translates to:
  /// **'Sửa trạm'**
  String get adminAuditActStationUpdated;

  /// No description provided for @adminAuditActStationStatus.
  ///
  /// In vi, this message translates to:
  /// **'Đổi trạng thái trạm'**
  String get adminAuditActStationStatus;

  /// No description provided for @adminAuditActStationVerified.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt trạm'**
  String get adminAuditActStationVerified;

  /// No description provided for @adminAuditActStationUnverified.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ duyệt trạm'**
  String get adminAuditActStationUnverified;

  /// No description provided for @adminAuditActStationRejected.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối trạm'**
  String get adminAuditActStationRejected;

  /// No description provided for @adminAuditActStationLocked.
  ///
  /// In vi, this message translates to:
  /// **'Khóa trạm'**
  String get adminAuditActStationLocked;

  /// No description provided for @adminAuditActPortCreated.
  ///
  /// In vi, this message translates to:
  /// **'Thêm cổng'**
  String get adminAuditActPortCreated;

  /// No description provided for @adminAuditActPortStatus.
  ///
  /// In vi, this message translates to:
  /// **'Đổi trạng thái cổng'**
  String get adminAuditActPortStatus;

  /// No description provided for @adminAuditEntityCluster.
  ///
  /// In vi, this message translates to:
  /// **'Cụm điều phối'**
  String get adminAuditEntityCluster;

  /// No description provided for @adminAuditEntityStation.
  ///
  /// In vi, this message translates to:
  /// **'Trạm sạc'**
  String get adminAuditEntityStation;

  /// No description provided for @adminAuditEntityPort.
  ///
  /// In vi, this message translates to:
  /// **'Cổng sạc'**
  String get adminAuditEntityPort;

  /// No description provided for @adminAuditFilterEntity.
  ///
  /// In vi, this message translates to:
  /// **'Đối tượng'**
  String get adminAuditFilterEntity;

  /// No description provided for @adminAuditFilterAllEntities.
  ///
  /// In vi, this message translates to:
  /// **'Mọi đối tượng'**
  String get adminAuditFilterAllEntities;

  /// No description provided for @adminAuditFilterAction.
  ///
  /// In vi, this message translates to:
  /// **'Thao tác'**
  String get adminAuditFilterAction;

  /// No description provided for @adminAuditFilterAllActions.
  ///
  /// In vi, this message translates to:
  /// **'Mọi thao tác'**
  String get adminAuditFilterAllActions;

  /// No description provided for @adminAuditFilterRole.
  ///
  /// In vi, this message translates to:
  /// **'Vai trò'**
  String get adminAuditFilterRole;

  /// No description provided for @adminAuditFilterAllRoles.
  ///
  /// In vi, this message translates to:
  /// **'Mọi vai trò'**
  String get adminAuditFilterAllRoles;

  /// No description provided for @adminAuditFilterEntityId.
  ///
  /// In vi, this message translates to:
  /// **'Mã đối tượng'**
  String get adminAuditFilterEntityId;

  /// No description provided for @adminAuditFilterButton.
  ///
  /// In vi, this message translates to:
  /// **'Lọc'**
  String get adminAuditFilterButton;

  /// No description provided for @adminAuditEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không có thay đổi nào khớp bộ lọc.'**
  String get adminAuditEmpty;

  /// No description provided for @adminAuditPrevPage.
  ///
  /// In vi, this message translates to:
  /// **'Trang trước'**
  String get adminAuditPrevPage;

  /// No description provided for @adminAuditNextPage.
  ///
  /// In vi, this message translates to:
  /// **'Trang sau'**
  String get adminAuditNextPage;

  /// No description provided for @adminClustersEditTitle.
  ///
  /// In vi, this message translates to:
  /// **'Trần công suất cụm #{id}'**
  String adminClustersEditTitle(Object id);

  /// No description provided for @adminClustersFieldGridLimit.
  ///
  /// In vi, this message translates to:
  /// **'Trần công suất cụm (kW)'**
  String get adminClustersFieldGridLimit;

  /// No description provided for @adminClustersUpdatedMsg.
  ///
  /// In vi, this message translates to:
  /// **'Đã đặt trần cụm #{id} là {kw} kW · {opt}'**
  String adminClustersUpdatedMsg(Object id, Object kw, Object opt);

  /// No description provided for @adminClustersCreateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tạo cụm điều phối'**
  String get adminClustersCreateTitle;

  /// No description provided for @adminClustersFieldName.
  ///
  /// In vi, this message translates to:
  /// **'Tên cụm'**
  String get adminClustersFieldName;

  /// No description provided for @adminClustersFieldLat.
  ///
  /// In vi, this message translates to:
  /// **'Vĩ độ tâm cụm (tùy chọn)'**
  String get adminClustersFieldLat;

  /// No description provided for @adminClustersFieldLng.
  ///
  /// In vi, this message translates to:
  /// **'Kinh độ tâm cụm (tùy chọn)'**
  String get adminClustersFieldLng;

  /// No description provided for @adminClustersCreatedMsg.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo cụm #{id} {name} · trần {kw} kW'**
  String adminClustersCreatedMsg(Object id, Object name, Object kw);

  /// No description provided for @adminClustersCreatedNoTariff.
  ///
  /// In vi, this message translates to:
  /// **'Đã tạo cụm #{id} {name} · trần {kw} kW · chưa có biểu giá'**
  String adminClustersCreatedNoTariff(Object id, Object name, Object kw);

  /// No description provided for @adminClustersCreateButton.
  ///
  /// In vi, this message translates to:
  /// **'Tạo cụm'**
  String get adminClustersCreateButton;

  /// No description provided for @adminClustersNeedsTariffNote.
  ///
  /// In vi, this message translates to:
  /// **'Cụm mới chưa có biểu giá: chưa duyệt trạm hay đặt lịch được trong cụm này.'**
  String get adminClustersNeedsTariffNote;

  /// No description provided for @adminClustersConfigureTariff.
  ///
  /// In vi, this message translates to:
  /// **'Cấu hình biểu giá'**
  String get adminClustersConfigureTariff;

  /// No description provided for @adminClustersEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có cụm điều phối.'**
  String get adminClustersEmpty;

  /// No description provided for @adminClustersRowSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'{status} · Trần cụm {kw} kW'**
  String adminClustersRowSubtitle(Object status, Object kw);

  /// No description provided for @adminClustersEditPower.
  ///
  /// In vi, this message translates to:
  /// **'Chỉnh công suất'**
  String get adminClustersEditPower;

  /// No description provided for @adminReviewApproveTitle.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt và kích hoạt trạm #{id}?'**
  String adminReviewApproveTitle(Object id);

  /// No description provided for @adminReviewApproveMeta.
  ///
  /// In vi, this message translates to:
  /// **'Cụm #{clusterId}{clusterName} · trần trạm {kw} kW · {ports} cổng hoạt động'**
  String adminReviewApproveMeta(
    Object clusterId,
    Object clusterName,
    Object kw,
    Object ports,
  );

  /// No description provided for @adminReviewApproveBody.
  ///
  /// In vi, this message translates to:
  /// **'Trạm sẽ hiện trên bản đồ và nhận đặt lịch ngay; cụm sẽ được tối ưu lại.'**
  String get adminReviewApproveBody;

  /// No description provided for @adminReviewLater.
  ///
  /// In vi, this message translates to:
  /// **'Để sau'**
  String get adminReviewLater;

  /// No description provided for @adminReviewApproveAction.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt & kích hoạt'**
  String get adminReviewApproveAction;

  /// No description provided for @adminReviewFieldReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do'**
  String get adminReviewFieldReason;

  /// No description provided for @adminReviewRejectTitle.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối trạm #{id}'**
  String adminReviewRejectTitle(Object id);

  /// No description provided for @adminReviewLockTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khóa trạm #{id} · request đã đặt sẽ bị hủy'**
  String adminReviewLockTitle(Object id);

  /// No description provided for @adminReviewActionReject.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get adminReviewActionReject;

  /// No description provided for @adminReviewActionUnverify.
  ///
  /// In vi, this message translates to:
  /// **'Gỡ duyệt · chuyển về chờ duyệt'**
  String get adminReviewActionUnverify;

  /// No description provided for @adminReviewActionUnlock.
  ///
  /// In vi, this message translates to:
  /// **'Mở khóa'**
  String get adminReviewActionUnlock;

  /// No description provided for @adminReviewActionLock.
  ///
  /// In vi, this message translates to:
  /// **'Khóa trạm'**
  String get adminReviewActionLock;

  /// No description provided for @adminReviewEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có trạm ở trạng thái này.'**
  String get adminReviewEmpty;

  /// No description provided for @adminReviewStationMeta.
  ///
  /// In vi, this message translates to:
  /// **'{address} · Cụm #{clusterId} · {status}'**
  String adminReviewStationMeta(
    Object address,
    Object clusterId,
    Object status,
  );

  /// No description provided for @adminReviewRefCoords.
  ///
  /// In vi, this message translates to:
  /// **'Tọa độ tham khảo · {lat}, {lng}'**
  String adminReviewRefCoords(Object lat, Object lng);

  /// No description provided for @adminReviewNeedCoords.
  ///
  /// In vi, this message translates to:
  /// **'Cần đủ vĩ độ và kinh độ để duyệt.'**
  String get adminReviewNeedCoords;

  /// No description provided for @adminForecastTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dự báo nhu cầu sạc'**
  String get adminForecastTitle;

  /// No description provided for @adminForecastNoHoldout.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có sai số holdout'**
  String get adminForecastNoHoldout;

  /// No description provided for @adminForecastMetrics.
  ///
  /// In vi, this message translates to:
  /// **'MAE {mae} · RMSE {rmse} lượt/giờ'**
  String adminForecastMetrics(Object mae, Object rmse);

  /// No description provided for @adminForecastLabelSim.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn: Dự báo · dữ liệu Mô phỏng'**
  String get adminForecastLabelSim;

  /// No description provided for @adminForecastLabelReal.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn: Dự báo · từ lượt check-in thực tế'**
  String get adminForecastLabelReal;

  /// No description provided for @adminForecastDisclaimer.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng: dự báo số lượt sạc 24 giờ theo lịch sử check-in của cụm. Không dùng để điều khiển công suất.'**
  String get adminForecastDisclaimer;

  /// No description provided for @adminForecastClusterLabel.
  ///
  /// In vi, this message translates to:
  /// **'Cụm'**
  String get adminForecastClusterLabel;

  /// No description provided for @adminForecastModelLabel.
  ///
  /// In vi, this message translates to:
  /// **'Mô hình yêu cầu'**
  String get adminForecastModelLabel;

  /// No description provided for @adminForecastUseSimTitle.
  ///
  /// In vi, this message translates to:
  /// **'Dùng lịch sử mô phỏng'**
  String get adminForecastUseSimTitle;

  /// No description provided for @adminForecastUseSimSub.
  ///
  /// In vi, this message translates to:
  /// **'Thêm lượt check-in mô phỏng vào dữ liệu huấn luyện; kết quả mang nhãn Mô phỏng.'**
  String get adminForecastUseSimSub;

  /// No description provided for @adminForecastRunning.
  ///
  /// In vi, this message translates to:
  /// **'Đang chạy…'**
  String get adminForecastRunning;

  /// No description provided for @adminForecastRunBtn.
  ///
  /// In vi, this message translates to:
  /// **'Chạy dự báo AI'**
  String get adminForecastRunBtn;

  /// No description provided for @adminForecastRetrainBtn.
  ///
  /// In vi, this message translates to:
  /// **'Huấn luyện lại mô hình'**
  String get adminForecastRetrainBtn;

  /// No description provided for @adminForecastNoHistoryTitle.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lịch sử check-in để dự báo'**
  String get adminForecastNoHistoryTitle;

  /// No description provided for @adminForecastNoHistoryWithSim.
  ///
  /// In vi, this message translates to:
  /// **'Cụm này chưa có lượt check-in nào, kể cả dữ liệu mô phỏng. Hãy nạp lịch sử mô phỏng (bước seed) rồi thử lại.'**
  String get adminForecastNoHistoryWithSim;

  /// No description provided for @adminForecastNoHistoryRealOnly.
  ///
  /// In vi, this message translates to:
  /// **'Cụm này chưa có lượt check-in thực tế. Bật \"Dùng lịch sử mô phỏng\" để thử mô hình với dữ liệu mô phỏng.'**
  String get adminForecastNoHistoryRealOnly;

  /// No description provided for @adminForecastEnableSimBtn.
  ///
  /// In vi, this message translates to:
  /// **'Bật dữ liệu mô phỏng'**
  String get adminForecastEnableSimBtn;

  /// No description provided for @adminForecastTrainedHeader.
  ///
  /// In vi, this message translates to:
  /// **'Đã huấn luyện {hours} giờ lịch sử · Tốt nhất: {best}'**
  String adminForecastTrainedHeader(Object hours, Object best);

  /// No description provided for @adminForecastResultHeader.
  ///
  /// In vi, this message translates to:
  /// **'Cụm #{clusterId} · Mô hình đã dùng: {model} · chạy {seconds} giây'**
  String adminForecastResultHeader(
    Object clusterId,
    Object model,
    Object seconds,
  );

  /// No description provided for @adminForecastArrivalsUnit.
  ///
  /// In vi, this message translates to:
  /// **'{count} lượt'**
  String adminForecastArrivalsUnit(Object count);

  /// No description provided for @adminTariffTitle.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá điện theo cụm'**
  String get adminTariffTitle;

  /// No description provided for @adminTariffErrPrice.
  ///
  /// In vi, this message translates to:
  /// **'{day} dòng {row}: giá điện phải là số không âm'**
  String adminTariffErrPrice(Object day, Object row);

  /// No description provided for @adminTariffErrClock.
  ///
  /// In vi, this message translates to:
  /// **'{day} dòng {row}: giờ phải có dạng HH:MM'**
  String adminTariffErrClock(Object day, Object row);

  /// No description provided for @adminTariffErrEndBeforeStart.
  ///
  /// In vi, this message translates to:
  /// **'{day}: giờ kết thúc phải sau giờ bắt đầu ({start})'**
  String adminTariffErrEndBeforeStart(Object day, Object start);

  /// No description provided for @adminTariffIssueOverlap.
  ///
  /// In vi, this message translates to:
  /// **'chồng'**
  String get adminTariffIssueOverlap;

  /// No description provided for @adminTariffIssueGap.
  ///
  /// In vi, this message translates to:
  /// **'hở'**
  String get adminTariffIssueGap;

  /// No description provided for @adminTariffErrGapOverlap.
  ///
  /// In vi, this message translates to:
  /// **'{day}: biểu giá bị {issue} tại {time}'**
  String adminTariffErrGapOverlap(Object day, Object issue, Object time);

  /// No description provided for @adminTariffErrCover24h.
  ///
  /// In vi, this message translates to:
  /// **'{day}: biểu giá phải phủ tới 24:00'**
  String adminTariffErrCover24h(Object day);

  /// No description provided for @adminTariffErrNeedMonSatSun.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá phải có đủ Thứ 2 – Thứ 7 và Chủ nhật'**
  String get adminTariffErrNeedMonSatSun;

  /// No description provided for @adminTariffErrDateFmt.
  ///
  /// In vi, this message translates to:
  /// **'Ngày hiệu lực phải có dạng YYYY-MM-DD'**
  String get adminTariffErrDateFmt;

  /// No description provided for @adminTariffErrDatePast.
  ///
  /// In vi, this message translates to:
  /// **'Ngày hiệu lực không được ở quá khứ'**
  String get adminTariffErrDatePast;

  /// No description provided for @adminTariffSavedMsg.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu {count} khung giá, hiệu lực từ {validFrom} · {opt}'**
  String adminTariffSavedMsg(Object count, Object validFrom, Object opt);

  /// No description provided for @adminTariffIntroNote.
  ///
  /// In vi, this message translates to:
  /// **'Lưu sẽ thay toàn bộ biểu giá của cụm từ ngày hiệu lực. Mỗi loại ngày phải phủ kín 00:00–24:00, không hở, không chồng. Bộ cũ được đóng lại để giữ lịch sử; sau khi lưu, cụm được tối ưu lại theo giá mới.'**
  String get adminTariffIntroNote;

  /// No description provided for @adminTariffConvertedNote.
  ///
  /// In vi, this message translates to:
  /// **'Cụm đang dùng biểu giá WEEKDAY/WEEKEND. Editor đã chép sang MON_SAT/SUNDAY; hãy kiểm tra giá thứ Bảy trước khi lưu.'**
  String get adminTariffConvertedNote;

  /// No description provided for @adminTariffEditorHeading.
  ///
  /// In vi, this message translates to:
  /// **'Soạn biểu giá'**
  String get adminTariffEditorHeading;

  /// No description provided for @adminTariffHolidayNote.
  ///
  /// In vi, this message translates to:
  /// **'Khung ngày lễ được lưu nhưng chưa được áp dụng khi tính lịch (chưa có lịch ngày lễ). Để trống nếu không dùng.'**
  String get adminTariffHolidayNote;

  /// No description provided for @adminTariffDayEmpty.
  ///
  /// In vi, this message translates to:
  /// **'{day} chưa có khung giá.'**
  String adminTariffDayEmpty(Object day);

  /// No description provided for @adminTariffAddWindow.
  ///
  /// In vi, this message translates to:
  /// **'Thêm khung'**
  String get adminTariffAddWindow;

  /// No description provided for @adminTariffValidFromLabel.
  ///
  /// In vi, this message translates to:
  /// **'Ngày hiệu lực (YYYY-MM-DD)'**
  String get adminTariffValidFromLabel;

  /// No description provided for @adminTariffValidationHeader.
  ///
  /// In vi, this message translates to:
  /// **'Chưa lưu, biểu giá còn lỗi:\n{errors}'**
  String adminTariffValidationHeader(Object errors);

  /// No description provided for @adminTariffSaveBtn.
  ///
  /// In vi, this message translates to:
  /// **'Lưu biểu giá'**
  String get adminTariffSaveBtn;

  /// No description provided for @adminTariffDiscardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ biểu giá đang soạn?'**
  String get adminTariffDiscardTitle;

  /// No description provided for @adminTariffDiscardBody.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá đang soạn chưa được lưu. Rời đi sẽ mất các thay đổi này.'**
  String get adminTariffDiscardBody;

  /// No description provided for @adminTariffStayBtn.
  ///
  /// In vi, this message translates to:
  /// **'Ở lại'**
  String get adminTariffStayBtn;

  /// No description provided for @adminTariffDiscardBtn.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ thay đổi'**
  String get adminTariffDiscardBtn;

  /// No description provided for @adminTariffFieldStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get adminTariffFieldStart;

  /// No description provided for @adminTariffFieldEnd.
  ///
  /// In vi, this message translates to:
  /// **'Kết thúc'**
  String get adminTariffFieldEnd;

  /// No description provided for @adminTariffFieldBand.
  ///
  /// In vi, this message translates to:
  /// **'Khung'**
  String get adminTariffFieldBand;

  /// No description provided for @adminTariffFieldPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá (đ/kWh)'**
  String get adminTariffFieldPrice;

  /// No description provided for @adminTariffRemoveTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Xóa khung'**
  String get adminTariffRemoveTooltip;

  /// No description provided for @adminTariffCurrentHeading.
  ///
  /// In vi, this message translates to:
  /// **'Khung giá đang có hiệu lực hôm nay'**
  String get adminTariffCurrentHeading;

  /// No description provided for @adminTariffCurrentEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có biểu giá cho cụm này.'**
  String get adminTariffCurrentEmpty;

  /// No description provided for @adminSolverEyebrow.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị · optimization_job & optimization_run'**
  String get adminSolverEyebrow;

  /// No description provided for @adminSolverTitle.
  ///
  /// In vi, this message translates to:
  /// **'Giám sát solver & hàng đợi'**
  String get adminSolverTitle;

  /// No description provided for @adminSolverReload.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại'**
  String get adminSolverReload;

  /// No description provided for @adminSolverClusterFallback.
  ///
  /// In vi, this message translates to:
  /// **'Cụm #{id}'**
  String adminSolverClusterFallback(Object id);

  /// No description provided for @adminSolverStaleItem.
  ///
  /// In vi, this message translates to:
  /// **'{cluster} (từ {time})'**
  String adminSolverStaleItem(Object cluster, Object time);

  /// No description provided for @adminSolverStaleBanner.
  ///
  /// In vi, this message translates to:
  /// **'Có event chờ hơn 1 giờ chưa được xử lý: {items}. Kiểm tra worker và hàng đợi tối ưu.'**
  String adminSolverStaleBanner(Object items);

  /// No description provided for @adminSolverFallbackThreshold.
  ///
  /// In vi, this message translates to:
  /// **'số request vượt ngưỡng của bộ giải chính'**
  String get adminSolverFallbackThreshold;

  /// No description provided for @adminSolverFallbackTime.
  ///
  /// In vi, this message translates to:
  /// **'bộ giải chính hết thời gian cho phép'**
  String get adminSolverFallbackTime;

  /// No description provided for @adminSolverFallbackSeed.
  ///
  /// In vi, this message translates to:
  /// **'bộ giải chính không cải thiện được nghiệm ban đầu'**
  String get adminSolverFallbackSeed;

  /// No description provided for @adminSolverFallbackError.
  ///
  /// In vi, this message translates to:
  /// **'bộ giải chính gặp lỗi'**
  String get adminSolverFallbackError;

  /// No description provided for @adminSolverAckFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không đánh dấu được: {message}'**
  String adminSolverAckFailed(Object message);

  /// No description provided for @adminSolverDeadUrgent.
  ///
  /// In vi, this message translates to:
  /// **'{count} event hết lượt thử (DEAD) chưa có lượt tối ưu nào chạy sau đó{clusters}. Kiểm tra AI Engine và worker rồi tối ưu lại cụm.{covered}'**
  String adminSolverDeadUrgent(Object count, Object clusters, Object covered);

  /// No description provided for @adminSolverDeadCoveredExtra.
  ///
  /// In vi, this message translates to:
  /// **' {count} event DEAD khác đã được lượt tối ưu sau phản ánh.'**
  String adminSolverDeadCoveredExtra(Object count);

  /// No description provided for @adminSolverDeadCoveredOnly.
  ///
  /// In vi, this message translates to:
  /// **'{count} event hết lượt thử (DEAD) đã được lượt tối ưu chạy sau đó phản ánh vào lịch; lịch hiện tại không bị ảnh hưởng.'**
  String adminSolverDeadCoveredOnly(Object count);

  /// No description provided for @adminSolverAckButton.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý'**
  String get adminSolverAckButton;

  /// No description provided for @adminSolverKpiQueueDepth.
  ///
  /// In vi, this message translates to:
  /// **'Độ sâu hàng đợi'**
  String get adminSolverKpiQueueDepth;

  /// No description provided for @adminSolverKpiQueueNote.
  ///
  /// In vi, this message translates to:
  /// **'{pending} chờ · {retrying} thử lại · {dead} event hết lượt thử'**
  String adminSolverKpiQueueNote(Object pending, Object retrying, Object dead);

  /// No description provided for @adminSolverKpiJobs.
  ///
  /// In vi, this message translates to:
  /// **'Job chờ / đang chạy'**
  String get adminSolverKpiJobs;

  /// No description provided for @adminSolverKpiJobsNote.
  ///
  /// In vi, this message translates to:
  /// **'Job lỗi chưa xếp lại: {failed}'**
  String adminSolverKpiJobsNote(Object failed);

  /// No description provided for @adminSolverKpiFallback.
  ///
  /// In vi, this message translates to:
  /// **'FALLBACK / tổng run'**
  String get adminSolverKpiFallback;

  /// No description provided for @adminSolverNoRunsYet.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lượt tối ưu'**
  String get adminSolverNoRunsYet;

  /// No description provided for @adminSolverKpiSolveMs.
  ///
  /// In vi, this message translates to:
  /// **'solve_ms trung bình'**
  String get adminSolverKpiSolveMs;

  /// No description provided for @adminSolverKpiSolveMsNote.
  ///
  /// In vi, this message translates to:
  /// **'Cao nhất {max} · do AI báo, không gồm độ trễ API'**
  String adminSolverKpiSolveMsNote(Object max);

  /// No description provided for @adminSolverQueueCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hàng đợi theo cụm'**
  String get adminSolverQueueCardTitle;

  /// No description provided for @adminSolverUpdatedAt.
  ///
  /// In vi, this message translates to:
  /// **'Cập nhật {time}'**
  String adminSolverUpdatedAt(Object time);

  /// No description provided for @adminSolverColDepth.
  ///
  /// In vi, this message translates to:
  /// **'Độ sâu'**
  String get adminSolverColDepth;

  /// No description provided for @adminSolverColQueued.
  ///
  /// In vi, this message translates to:
  /// **'Job chờ'**
  String get adminSolverColQueued;

  /// No description provided for @adminSolverColRunning.
  ///
  /// In vi, this message translates to:
  /// **'Đang chạy'**
  String get adminSolverColRunning;

  /// No description provided for @adminSolverColFailed.
  ///
  /// In vi, this message translates to:
  /// **'Job lỗi'**
  String get adminSolverColFailed;

  /// No description provided for @adminSolverColPendingEvents.
  ///
  /// In vi, this message translates to:
  /// **'Event chờ'**
  String get adminSolverColPendingEvents;

  /// No description provided for @adminSolverColRetrying.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get adminSolverColRetrying;

  /// No description provided for @adminSolverColDead.
  ///
  /// In vi, this message translates to:
  /// **'Hết lượt'**
  String get adminSolverColDead;

  /// No description provided for @adminSolverColOldest.
  ///
  /// In vi, this message translates to:
  /// **'Event cũ nhất'**
  String get adminSolverColOldest;

  /// No description provided for @adminSolverQueueFootnote.
  ///
  /// In vi, this message translates to:
  /// **'Độ sâu = event chờ + event chờ thử lại. Nhiều event cùng cụm được gom (coalesce) thành một job; event hết lượt thử không tính vào độ sâu.'**
  String get adminSolverQueueFootnote;

  /// No description provided for @adminSolverJobsCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Job tối ưu gần đây'**
  String get adminSolverJobsCardTitle;

  /// No description provided for @adminSolverJobsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có job tối ưu nào.'**
  String get adminSolverJobsEmpty;

  /// No description provided for @adminSolverColTrigger.
  ///
  /// In vi, this message translates to:
  /// **'Kích hoạt'**
  String get adminSolverColTrigger;

  /// No description provided for @adminSolverColAttempts.
  ///
  /// In vi, this message translates to:
  /// **'Thử'**
  String get adminSolverColAttempts;

  /// No description provided for @adminSolverColQueuedAt.
  ///
  /// In vi, this message translates to:
  /// **'Xếp hàng'**
  String get adminSolverColQueuedAt;

  /// No description provided for @adminSolverColStatus.
  ///
  /// In vi, this message translates to:
  /// **'Trạng thái'**
  String get adminSolverColStatus;

  /// No description provided for @adminSolverRunsCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Các lần chạy gần đây'**
  String get adminSolverRunsCardTitle;

  /// No description provided for @adminSolverRunsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Lượt vận hành, không gồm benchmark'**
  String get adminSolverRunsSubtitle;

  /// No description provided for @adminSolverRunsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có lượt tối ưu vận hành nào.'**
  String get adminSolverRunsEmpty;

  /// No description provided for @adminSolverColAlgorithm.
  ///
  /// In vi, this message translates to:
  /// **'Thuật toán'**
  String get adminSolverColAlgorithm;

  /// No description provided for @adminSolverColShortfall.
  ///
  /// In vi, this message translates to:
  /// **'Thiếu kWh'**
  String get adminSolverColShortfall;

  /// No description provided for @adminSolverColStartedAt.
  ///
  /// In vi, this message translates to:
  /// **'Lúc'**
  String get adminSolverColStartedAt;

  /// No description provided for @adminSolverRunsFootnote.
  ///
  /// In vi, this message translates to:
  /// **'FEASIBLE: lịch hợp lệ nhưng chưa chứng minh tối ưu · FALLBACK: dùng LLF, kèm lý do AI trả · INFEASIBLE/ERROR: không phát lịch.'**
  String get adminSolverRunsFootnote;

  /// No description provided for @adminSolverLeaseExpired.
  ///
  /// In vi, this message translates to:
  /// **'lease hết hạn – worker có thể đã dừng'**
  String get adminSolverLeaseExpired;

  /// No description provided for @adminSolverErrorFallbackCode.
  ///
  /// In vi, this message translates to:
  /// **'LỖI'**
  String get adminSolverErrorFallbackCode;

  /// No description provided for @adminSolverRetryAt.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại lúc {time}'**
  String adminSolverRetryAt(Object time);

  /// No description provided for @adminBenchMilpLimitNote.
  ///
  /// In vi, this message translates to:
  /// **'MILP_MPC giải cả cụm bằng SCIP (chọn cả cổng), chỉ dùng để đối chiếu và kiểm chứng bài nhỏ; hệ thống xếp lịch bằng MASTER_LP. Số đo 14/12/2026 (seed 42, giá TOU, 10 s mỗi cụm, Intel i5-13420H): bài 8 request giải tối ưu; trên 22 kịch bản benchmark (47–344 request mỗi cụm) MILP_MPC tự xếp được 1/34 cụm (59 request), 30 cụm trả lịch LLF (FALLBACK), 3 cụm trên 250 request chuyển sang MASTER_LP.'**
  String get adminBenchMilpLimitNote;

  /// No description provided for @adminBenchErrScenariosTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không trả danh sách kịch bản trong 10 giây.'**
  String get adminBenchErrScenariosTimeout;

  /// No description provided for @adminBenchErrScenariosLoad.
  ///
  /// In vi, this message translates to:
  /// **'Không tải được danh sách kịch bản benchmark.'**
  String get adminBenchErrScenariosLoad;

  /// No description provided for @adminBenchRunningProgress.
  ///
  /// In vi, this message translates to:
  /// **'Đang chạy {algorithm} ({index}/{total}) · {requests} request'**
  String adminBenchRunningProgress(
    Object algorithm,
    Object index,
    Object total,
    Object requests,
  );

  /// No description provided for @adminBenchErrRunTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ chưa trả kết quả sau 125 giây.'**
  String get adminBenchErrRunTimeout;

  /// No description provided for @adminBenchErrRunFailed.
  ///
  /// In vi, this message translates to:
  /// **'Không thể chạy benchmark cho kịch bản đã chọn.'**
  String get adminBenchErrRunFailed;

  /// No description provided for @adminBenchErrReportFormat.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo benchmark bị thiếu hoặc sai định dạng. {message}'**
  String adminBenchErrReportFormat(Object message);

  /// No description provided for @adminBenchErrReportTimeout.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ benchmark không phản hồi trong 10 giây. Hãy thử tải lại.'**
  String get adminBenchErrReportTimeout;

  /// No description provided for @adminBenchErrUnauthorized.
  ///
  /// In vi, this message translates to:
  /// **'Hãy đăng nhập bằng tài khoản quản trị để xem benchmark.'**
  String get adminBenchErrUnauthorized;

  /// No description provided for @adminBenchErrForbidden.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản hiện tại không có quyền xem benchmark.'**
  String get adminBenchErrForbidden;

  /// No description provided for @adminBenchErrNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không cung cấp dữ liệu benchmark.'**
  String get adminBenchErrNotFound;

  /// No description provided for @adminBenchErrServer.
  ///
  /// In vi, this message translates to:
  /// **'Máy chủ không tải được benchmark. {message}'**
  String adminBenchErrServer(Object message);

  /// No description provided for @adminBenchErrConnect.
  ///
  /// In vi, this message translates to:
  /// **'Không kết nối được máy chủ benchmark. Kiểm tra backend và địa chỉ API, rồi thử tải lại.'**
  String get adminBenchErrConnect;

  /// No description provided for @adminBenchTariffTouEvnExact.
  ///
  /// In vi, this message translates to:
  /// **'TOU EVN hạ áp 1.620 / 2.700 / 4.212 đ/kWh'**
  String get adminBenchTariffTouEvnExact;

  /// No description provided for @adminBenchTariffFlatExact.
  ///
  /// In vi, this message translates to:
  /// **'Giá phẳng 2.700 đ/kWh (giả định)'**
  String get adminBenchTariffFlatExact;

  /// No description provided for @adminBenchTariffFixed.
  ///
  /// In vi, this message translates to:
  /// **'Cố định {prices} đ/kWh'**
  String adminBenchTariffFixed(Object prices);

  /// No description provided for @adminBenchTariffTouEvn.
  ///
  /// In vi, this message translates to:
  /// **'TOU EVN hạ áp {prices} đ/kWh'**
  String adminBenchTariffTouEvn(Object prices);

  /// No description provided for @adminBenchTariffTouAssumed.
  ///
  /// In vi, this message translates to:
  /// **'TOU giả định {prices} đ/kWh'**
  String adminBenchTariffTouAssumed(Object prices);

  /// No description provided for @adminBenchSourceDb.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn: DB (bảng benchmark_result)'**
  String get adminBenchSourceDb;

  /// No description provided for @adminBenchSourceFile.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn: file benchmark_real.json'**
  String get adminBenchSourceFile;

  /// No description provided for @adminBenchSourceOther.
  ///
  /// In vi, this message translates to:
  /// **'Nguồn: {source}'**
  String adminBenchSourceOther(Object source);

  /// No description provided for @adminBenchMeasuredReal.
  ///
  /// In vi, this message translates to:
  /// **'Đo thật'**
  String get adminBenchMeasuredReal;

  /// No description provided for @adminBenchCodeVersionMissing.
  ///
  /// In vi, this message translates to:
  /// **'code_version chưa ghi'**
  String get adminBenchCodeVersionMissing;

  /// No description provided for @adminBenchClusterItem.
  ///
  /// In vi, this message translates to:
  /// **'Cụm {id} · {algo} · {status}'**
  String adminBenchClusterItem(Object id, Object algo, Object status);

  /// No description provided for @adminBenchRunnableBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chạy được'**
  String get adminBenchRunnableBadge;

  /// No description provided for @adminBenchNotRunnableBadge.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ có mô tả · không chạy được'**
  String get adminBenchNotRunnableBadge;

  /// No description provided for @adminBenchRealDataTag.
  ///
  /// In vi, this message translates to:
  /// **'Dữ liệu thật'**
  String get adminBenchRealDataTag;

  /// No description provided for @adminBenchScenarioId.
  ///
  /// In vi, this message translates to:
  /// **'Mã {id}'**
  String adminBenchScenarioId(Object id);

  /// No description provided for @adminBenchNotInDb.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đăng ký trong DB'**
  String get adminBenchNotInDb;

  /// No description provided for @adminBenchSavedRuns.
  ///
  /// In vi, this message translates to:
  /// **'{count} lượt đã lưu'**
  String adminBenchSavedRuns(Object count);

  /// No description provided for @adminBenchScenarioCardTitle.
  ///
  /// In vi, this message translates to:
  /// **'Kịch bản'**
  String get adminBenchScenarioCardTitle;

  /// No description provided for @adminBenchPage20Title.
  ///
  /// In vi, this message translates to:
  /// **'Ca kiểm chuẩn Trang 20 (snapshot gửi kèm)'**
  String get adminBenchPage20Title;

  /// No description provided for @adminBenchPage20Details.
  ///
  /// In vi, this message translates to:
  /// **'Mô phỏng · 4 request, báo cáo mục 16.5 · đăng ký vào DB sau lần chạy đầu tiên'**
  String get adminBenchPage20Details;

  /// No description provided for @adminBenchNotRunnableNote.
  ///
  /// In vi, this message translates to:
  /// **'Kịch bản này chỉ có mô tả (chưa có dữ liệu đầu vào cho AI Engine) nên không chạy được. Chọn kịch bản có nhãn \"Chạy được\".'**
  String get adminBenchNotRunnableNote;

  /// No description provided for @adminBenchRepeatsLabel.
  ///
  /// In vi, this message translates to:
  /// **'Số lần lặp'**
  String get adminBenchRepeatsLabel;

  /// No description provided for @adminBenchAlgosFallbackNote.
  ///
  /// In vi, this message translates to:
  /// **'Chưa đọc được danh sách thuật toán từ AI Engine; đang hiện các thuật toán theo hợp đồng API.'**
  String get adminBenchAlgosFallbackNote;

  /// No description provided for @adminBenchLargeScenarioNote.
  ///
  /// In vi, this message translates to:
  /// **'Kịch bản lớn chạy lần lượt từng thuật toán, mỗi cụm một lượt giải; có thể mất vài phút.'**
  String get adminBenchLargeScenarioNote;

  /// No description provided for @adminBenchPickAtLeastOne.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ít nhất một thuật toán.'**
  String get adminBenchPickAtLeastOne;

  /// No description provided for @adminBenchRunningBtn.
  ///
  /// In vi, this message translates to:
  /// **'Đang chạy benchmark…'**
  String get adminBenchRunningBtn;

  /// No description provided for @adminBenchRunBtn.
  ///
  /// In vi, this message translates to:
  /// **'Chạy benchmark'**
  String get adminBenchRunBtn;

  /// No description provided for @adminBenchLatestRunTitle.
  ///
  /// In vi, this message translates to:
  /// **'Lượt chạy vừa lưu · {name}'**
  String adminBenchLatestRunTitle(Object name);

  /// No description provided for @adminBenchLatestRunMeta.
  ///
  /// In vi, this message translates to:
  /// **'code_version {version} · seed {seed} · {repeats} lần lặp · chờ API {wait} (gồm mạng, khác solve_ms)'**
  String adminBenchLatestRunMeta(
    Object version,
    Object seed,
    Object repeats,
    Object wait,
  );

  /// No description provided for @adminBenchNotImplemented.
  ///
  /// In vi, this message translates to:
  /// **'AI Engine chưa hỗ trợ: {list} (không lưu).'**
  String adminBenchNotImplemented(Object list);

  /// No description provided for @adminBenchLatestItemSub.
  ///
  /// In vi, this message translates to:
  /// **'Thực chạy {actual} · thời gian giải TB {avg}'**
  String adminBenchLatestItemSub(Object actual, Object avg);

  /// No description provided for @adminBenchHistoryTitleAll.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả đo · {count} lượt'**
  String adminBenchHistoryTitleAll(Object count);

  /// No description provided for @adminBenchHistoryTitleScenario.
  ///
  /// In vi, this message translates to:
  /// **'Kết quả đo · {count} lượt · kịch bản {id}'**
  String adminBenchHistoryTitleScenario(Object count, Object id);

  /// No description provided for @adminBenchEyebrow.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị · số đo từ máy chủ'**
  String get adminBenchEyebrow;

  /// No description provided for @adminBenchTitle.
  ///
  /// In vi, this message translates to:
  /// **'Benchmark thuật toán'**
  String get adminBenchTitle;

  /// No description provided for @adminBenchSimLabel.
  ///
  /// In vi, this message translates to:
  /// **'Kịch bản mô phỏng'**
  String get adminBenchSimLabel;

  /// No description provided for @adminBenchLoadingBtn.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải…'**
  String get adminBenchLoadingBtn;

  /// No description provided for @adminBenchRetryLoad.
  ///
  /// In vi, this message translates to:
  /// **'Thử tải lại'**
  String get adminBenchRetryLoad;

  /// No description provided for @adminBenchEmptyData.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có dữ liệu benchmark thật. Máy chủ chưa cung cấp báo cáo có kết quả.'**
  String get adminBenchEmptyData;

  /// No description provided for @adminBenchFileSourceNote.
  ///
  /// In vi, this message translates to:
  /// **'Bảng benchmark_result còn rỗng: đang hiển thị báo cáo đo sẵn từ file benchmark_real.json. Chạy một kịch bản để lưu kết quả vào DB.'**
  String get adminBenchFileSourceNote;

  /// No description provided for @adminBenchShowAllScenarios.
  ///
  /// In vi, this message translates to:
  /// **'Xem mọi kịch bản'**
  String get adminBenchShowAllScenarios;

  /// No description provided for @adminBenchColScenario.
  ///
  /// In vi, this message translates to:
  /// **'Kịch bản / request'**
  String get adminBenchColScenario;

  /// No description provided for @adminBenchColTariff.
  ///
  /// In vi, this message translates to:
  /// **'Biểu giá'**
  String get adminBenchColTariff;

  /// No description provided for @adminBenchColReqAlgo.
  ///
  /// In vi, this message translates to:
  /// **'Thuật toán yêu cầu'**
  String get adminBenchColReqAlgo;

  /// No description provided for @adminBenchColActualAlgo.
  ///
  /// In vi, this message translates to:
  /// **'Thuật toán thực chạy'**
  String get adminBenchColActualAlgo;

  /// No description provided for @adminBenchColOnTime.
  ///
  /// In vi, this message translates to:
  /// **'Đúng hạn'**
  String get adminBenchColOnTime;

  /// No description provided for @adminBenchColCost.
  ///
  /// In vi, this message translates to:
  /// **'Chi phí VND'**
  String get adminBenchColCost;

  /// No description provided for @adminBenchColPeak.
  ///
  /// In vi, this message translates to:
  /// **'Đỉnh kW'**
  String get adminBenchColPeak;

  /// No description provided for @adminBenchColCapViol.
  ///
  /// In vi, this message translates to:
  /// **'Vượt trần'**
  String get adminBenchColCapViol;

  /// No description provided for @adminBenchColStatusReason.
  ///
  /// In vi, this message translates to:
  /// **'Trạng thái / lý do'**
  String get adminBenchColStatusReason;

  /// No description provided for @adminBenchColProvenance.
  ///
  /// In vi, this message translates to:
  /// **'Nhãn · code_version'**
  String get adminBenchColProvenance;

  /// No description provided for @adminBenchLlfThroughput.
  ///
  /// In vi, this message translates to:
  /// **'{milestone}\nbài test thông lượng LLF'**
  String adminBenchLlfThroughput(Object milestone);

  /// No description provided for @bookingAltTitle.
  ///
  /// In vi, this message translates to:
  /// **'Gợi ý giờ khác rẻ hơn'**
  String get bookingAltTitle;

  /// No description provided for @bookingAltSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Cùng trạm, giữ nguyên thời lượng đỗ. Tiết kiệm so với AI đề xuất trong khoảng đỗ hiện tại.'**
  String get bookingAltSubtitle;

  /// No description provided for @bookingAltWindow.
  ///
  /// In vi, this message translates to:
  /// **'Đến {start}–{end}'**
  String bookingAltWindow(Object start, Object end);

  /// No description provided for @bookingAltTariffPrice.
  ///
  /// In vi, this message translates to:
  /// **'Giá {tier} {price}'**
  String bookingAltTariffPrice(Object tier, Object price);

  /// No description provided for @bookingAltSaving.
  ///
  /// In vi, this message translates to:
  /// **'Tiết kiệm khoảng {amount}'**
  String bookingAltSaving(Object amount);

  /// No description provided for @bookingAltSavingWithPct.
  ///
  /// In vi, this message translates to:
  /// **'Tiết kiệm khoảng {amount} ({percent}%)'**
  String bookingAltSavingWithPct(Object amount, Object percent);

  /// No description provided for @bookingAltQuoteAction.
  ///
  /// In vi, this message translates to:
  /// **'Xem báo giá khung này'**
  String get bookingAltQuoteAction;

  /// No description provided for @bookingAltHint.
  ///
  /// In vi, this message translates to:
  /// **'Bấm một khung để xem báo giá mới; giờ đỗ hiện tại chỉ đổi khi báo giá thành công.'**
  String get bookingAltHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
