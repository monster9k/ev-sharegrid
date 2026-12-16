// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'EV ShareGrid';

  @override
  String get languageSectionTitle => 'Language / Ngôn ngữ';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get languageEnglish => 'English';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaveChanges => 'Save changes';

  @override
  String get commonSaving => 'Saving…';

  @override
  String get commonSubmit => 'Submit';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonClose => 'Close';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonSignIn => 'Sign in';

  @override
  String get commonSignOut => 'Sign out';

  @override
  String get commonBack => 'Back';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonAll => 'All';

  @override
  String get commonSimTag => 'Simulated';

  @override
  String get commonSimulatedData => 'Simulated data';

  @override
  String get commonIllustration => 'Illustration';

  @override
  String get commonScrollHorizontalHint =>
      'Scroll horizontally to view all columns →';

  @override
  String get commonNone => '—';

  @override
  String get apiErrUnauthorized =>
      'Your session has expired. Please sign in again.';

  @override
  String get apiErrForbidden =>
      'Your account does not have permission for this action.';

  @override
  String get apiErrNotFound => 'Requested data was not found.';

  @override
  String get apiErrTimeout =>
      'The server took too long to respond. Please try again.';

  @override
  String get apiErrConflict =>
      'Data just changed. Please reload and try again.';

  @override
  String get apiErrTooLarge => 'The submitted payload is too large.';

  @override
  String get apiErrInvalid => 'Invalid data. Please check and try again.';

  @override
  String get apiErrRateLimit =>
      'Too many requests. Please try again in a few minutes.';

  @override
  String get apiErrServer =>
      'The server encountered an issue. Please try again later.';

  @override
  String get apiErrGeneric =>
      'Request could not be completed. Please try again.';

  @override
  String get apiErrConnectFallback =>
      'Unable to reach the server. Please try again.';

  @override
  String get apiErrLoadFallback => 'Unable to load data from the server.';

  @override
  String get apiErrSessionChanged => 'Session has changed.';

  @override
  String get apiErrInvalidAccessToken =>
      'API did not return a valid access_token.';

  @override
  String get apiErrSaveSessionFailed => 'Unable to save sign-in session.';

  @override
  String apiErrInvalidList(Object key) {
    return 'Server did not return a valid $key list.';
  }

  @override
  String get apiErrInvalidStationData =>
      'Station detail API did not return a valid data object.';

  @override
  String get apiErrRequestFailed => 'API request failed.';

  @override
  String get apiErrInvalidJsonObject =>
      'API response is not a valid JSON object.';

  @override
  String get benchmarkErrRequestCount =>
      'request_count must be a positive integer.';

  @override
  String benchmarkRepeatLabel(Object repeat) {
    return 'Run $repeat';
  }

  @override
  String benchmarkErrJsonObject(Object field) {
    return '$field must be a JSON object.';
  }

  @override
  String benchmarkErrJsonList(Object field) {
    return '$field must be a JSON list.';
  }

  @override
  String get benchmarkErrAlgorithmList => 'actual_algorithms must be a list.';

  @override
  String benchmarkErrMissingField(Object field) {
    return 'Missing or invalid $field.';
  }

  @override
  String get jobPollerTempError => 'Scheduler temporarily failed.';

  @override
  String jobPollerRetryAt(Object message, Object time) {
    return '$message Server will retry at $time.';
  }

  @override
  String jobPollerStatusRetry(Object message) {
    return 'Unable to read status, retrying… ($message)';
  }

  @override
  String get jobPollerConnectionLost => 'Connection to server lost, retrying…';

  @override
  String get locationServiceDisabled =>
      'Location services are off. Please turn on location and try again.';

  @override
  String get locationPermissionDenied =>
      'Location permission has not been granted to the app.';

  @override
  String get locationPermissionForever =>
      'Location permission is blocked. Please enable it in device Settings.';

  @override
  String get locationUnavailable =>
      'Unable to determine current location. Please try again.';

  @override
  String get plateCarExamples => 'Car: 43A-123.45 or 43A-1234';

  @override
  String get plateMotorbikeExamples => 'Motorbike: 43-B1 123.45 or 43-B1 1234';

  @override
  String get plateErrRequired => 'Please enter a license plate.';

  @override
  String get plateVehicleCar => 'car';

  @override
  String get plateVehicleMotorbike => 'motorbike';

  @override
  String get plateVehicleGeneric => 'vehicle';

  @override
  String plateErrInvalid(Object vehicleLabel, Object examples) {
    return 'Invalid $vehicleLabel license plate. Valid examples: $examples.';
  }

  @override
  String get statusRequestPending => 'Pending';

  @override
  String get statusRequestScheduled => 'Scheduled';

  @override
  String get statusRequestConfirmed => 'Confirmed';

  @override
  String get statusRequestCharging => 'Charging';

  @override
  String get statusRequestDone => 'Completed';

  @override
  String get statusRequestCancelled => 'Cancelled';

  @override
  String get statusRequestFailed => 'Failed';

  @override
  String get statusRequestNoShow => 'No-show';

  @override
  String get statusStationPending => 'Pending review';

  @override
  String get statusStationActive => 'Active';

  @override
  String get statusStationMaintenance => 'Maintenance';

  @override
  String get statusStationOffline => 'Offline';

  @override
  String get statusStationRejected => 'Rejected';

  @override
  String get statusStationLocked => 'Locked';

  @override
  String get statusPortActive => 'Active';

  @override
  String get statusPortMaintenance => 'Maintenance';

  @override
  String get statusPortOffline => 'Offline';

  @override
  String get statusPortOccupied => 'Occupied';

  @override
  String get statusClusterActive => 'Active';

  @override
  String get statusClusterInactive => 'Inactive';

  @override
  String get statusClusterPlanned => 'Planned';

  @override
  String get statusSessionCharging => 'Charging';

  @override
  String get statusSessionDone => 'Completed';

  @override
  String get statusSessionStopped => 'Stopped';

  @override
  String get statusSessionFailed => 'Failed';

  @override
  String get statusJobQueued => 'Queued';

  @override
  String get statusJobRunning => 'Running';

  @override
  String get statusJobCompleted => 'Completed';

  @override
  String get statusJobFailed => 'Failed';

  @override
  String get statusJobSuperseded => 'Superseded';

  @override
  String get statusJobDead => 'Dead after retries';

  @override
  String get statusJobPending => 'Pending';

  @override
  String get statusJobProcessed => 'Processed';

  @override
  String get solverHintOptimal => 'Optimal within model';

  @override
  String get solverHintFeasible => 'Feasible, optimality not proven';

  @override
  String get solverHintFallback => 'Using LLF fallback schedule';

  @override
  String get solverHintInfeasible => 'Cannot fully schedule under constraints';

  @override
  String get solverHintError => 'Error, no commands issued';

  @override
  String get controlContinuous => 'Continuous control';

  @override
  String get controlOnOff => 'On/Off switch';

  @override
  String get dayTypeMonSat => 'Mon – Sat';

  @override
  String get dayTypeSunday => 'Sunday';

  @override
  String get dayTypeHoliday => 'Holiday';

  @override
  String get dayTypeWeekday => 'Weekday';

  @override
  String get dayTypeWeekend => 'Weekend';

  @override
  String get tariffOffPeak => 'Off-peak';

  @override
  String get tariffNormal => 'Normal';

  @override
  String get tariffPeak => 'Peak';

  @override
  String get forecastBest => 'Best trained model';

  @override
  String get forecastHourlyMean => 'Hourly mean';

  @override
  String get vehicleTypeCar => 'Car';

  @override
  String get vehicleTypeMotorbike => 'Motorbike';

  @override
  String get vehicleTypeBoth => 'Car & Motorbike';

  @override
  String get sourceReal => 'Real';

  @override
  String get sourceSurvey => 'Survey';

  @override
  String get sourceSimulated => 'Simulated';

  @override
  String refRequest(Object id) {
    return 'Request #$id';
  }

  @override
  String refSession(Object id) {
    return 'Session #$id';
  }

  @override
  String get optionKindAi => 'AI recommended';

  @override
  String get optionKindChargeNow => 'Charge now';

  @override
  String get optionKindEarliest => 'Earliest finish';

  @override
  String get optionKindCustom => 'Custom start';

  @override
  String get optionBadgeAi => 'AI recommended · Cheapest';

  @override
  String get optionBadgeChargeNow => 'Charge on plug-in';

  @override
  String get optionBadgeEarliest => 'Earliest finish';

  @override
  String get optionBadgeCustom => 'Custom start';

  @override
  String optionSourceUser(Object label) {
    return 'Selected: $label';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navMap => 'Map';

  @override
  String get navSmart => 'Smart';

  @override
  String get navBookings => 'Bookings';

  @override
  String get navProfile => 'Profile';

  @override
  String get hostNavStations => 'My stations';

  @override
  String get hostNavPorts => 'Ports & maintenance';

  @override
  String get hostNavSchedule => 'Station schedule';

  @override
  String get hostNavReport => 'Monthly report';

  @override
  String get adminNavClusters => 'Clusters';

  @override
  String get adminNavReview => 'Station review';

  @override
  String get adminNavTariff => 'Tariffs';

  @override
  String get adminNavSolver => 'Solver monitor';

  @override
  String get adminNavBenchmark => 'Simulation & Benchmark';

  @override
  String get adminNavForecast => 'Demand forecast (experimental)';

  @override
  String get adminNavAudit => 'Audit log';

  @override
  String get portalHostTitle => 'Host portal';

  @override
  String get portalAdminTitle => 'Admin';

  @override
  String get portalHostSubtitle => 'Host portal (HOST)';

  @override
  String get portalAdminSubtitle => 'Admin dashboard (ADMIN)';

  @override
  String get portalHostAvatar => 'HO';

  @override
  String get portalAdminAvatar => 'AD';

  @override
  String get portalHostFallbackName => 'Station host';

  @override
  String get portalAdminFallbackName => 'Administrator';

  @override
  String get portalOpenUserApp => 'Open user app';

  @override
  String get chartNoTariffSemantics => 'No hourly tariff available';

  @override
  String get chartTariffSemantics => 'Hourly tariff from server';

  @override
  String chartSlotScheduleSemantics(Object ticks) {
    return '15-minute slot charging schedule chart, hours $ticks';
  }

  @override
  String get chartFreeGraceLegend => 'Free departure grace period';

  @override
  String get chartLineDefaultSemantics => 'Line chart';

  @override
  String get locationPickerTitle => 'Pick station location';

  @override
  String get locationPickerHint => 'Tap on the map to place the station.';

  @override
  String get locationPickerEmpty => 'No location selected yet.';

  @override
  String locationPickerCoords(Object lat, Object lng) {
    return 'Lat $lat · Lng $lng';
  }

  @override
  String get locationPickerUseButton => 'Use this location';

  @override
  String portalOptDone(Object detail) {
    return 'Cluster schedule re-optimized ($detail)';
  }

  @override
  String get portalOptQueued => 'Cluster re-optimization queued';

  @override
  String get portalOptNotNeeded => 'No re-optimization needed';

  @override
  String get portalOptWaiting => 'Waiting for server re-optimization';

  @override
  String portalFieldRequired(Object field) {
    return 'Please enter $field.';
  }

  @override
  String portalFieldMinLength(Object field, Object min) {
    return '$field must be at least $min characters.';
  }

  @override
  String portalFieldMustBeNumber(Object field) {
    return '$field must be a number.';
  }

  @override
  String portalFieldMustBeInteger(Object field) {
    return '$field must be an integer.';
  }

  @override
  String portalFieldMinInclusive(Object field, Object min) {
    return '$field must be at least $min.';
  }

  @override
  String portalFieldMinExclusive(Object field, Object min) {
    return '$field must be greater than $min.';
  }

  @override
  String portalFieldMax(Object field, Object max) {
    return '$field must not exceed $max.';
  }

  @override
  String get portalStationPickerLabel => 'Station (type name to search)';

  @override
  String get sourceBadgeVerified => 'Verified';

  @override
  String get sourceBadgeListed => 'Listed';

  @override
  String get sourceBadgeAssumed => 'Assumed';

  @override
  String get sourceBadgeSimulated => 'Simulated';

  @override
  String get sourceBadgeConfig => 'Configured';

  @override
  String get sourceBadgeUnknown => 'Unknown';

  @override
  String get sourceBadgeHostDeclared => 'Host-declared';

  @override
  String stationSourcePowerCap(Object kw) {
    return 'Station cap $kw kW';
  }

  @override
  String get stationSourceOpen24h => 'Open 24h';

  @override
  String stationSourceOpenRange(Object open, Object close) {
    return 'Open $open–$close';
  }

  @override
  String stationSourcePorts(Object count) {
    return 'Ports: $count';
  }

  @override
  String stationSourcePortsWithActive(Object count, Object active) {
    return 'Ports: $count ($active active)';
  }

  @override
  String get stationSourceCoordinates => 'Coordinates';

  @override
  String get stationSourceCoordinatesMissing => 'Coordinates: missing';

  @override
  String get stationSourceApproved => 'Approved';

  @override
  String get slotGridEmpty => 'This station has no allocated schedule yet.';

  @override
  String slotGridTooltip(Object port, Object requestId, Object kw) {
    return 'Port $port · request #$requestId · $kw kW';
  }

  @override
  String get slotGridHint =>
      'Each cell is a 15-minute slot; darker color means higher power. Tap or hover a cell to view the request.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String notFoundBody(Object path) {
    return 'The address \"$path\" does not exist in this app. The link may be outdated or mistyped.';
  }

  @override
  String get notFoundGoHome => 'Go to home';

  @override
  String get onboardingTitle1 => 'Find EV charging across Da Nang';

  @override
  String get onboardingTitle2 => 'Charge on time, pay less';

  @override
  String get onboardingTitle3 => 'Share chargers, ease grid load together';

  @override
  String get onboardingBody1 =>
      'Public stations and host-shared chargers on one map—check available ports, power, and tariff before you go.';

  @override
  String get onboardingBody2 =>
      'Enter your current battery and departure time. The scheduler places charging in lower-tariff windows, respects station caps, and gets your car ready on time.';

  @override
  String get onboardingBody3 =>
      'Have a charger at home or your shop? Open it to the community during idle hours and earn extra income.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingContinue => 'Continue';

  @override
  String get onboardingAlreadyHaveAccount => 'I already have an account';

  @override
  String get onboardingTagAvailable => '60 kW · 2 free';

  @override
  String get onboardingTagFull => 'Full';

  @override
  String get onboardingMapSea => 'MY KHE BEACH';

  @override
  String get onboardingMapRiver => 'HAN RIVER';

  @override
  String get onboardingGoodHoursTitle => 'Good charging hours today';

  @override
  String get onboardingAvoidPeakTitle => 'Avoid peak tariff hours';

  @override
  String get onboardingClusterTariffNote => 'Prices follow cluster tariff';

  @override
  String get onboardingNodeHome => 'Home';

  @override
  String get onboardingNodeShop => 'Shop';

  @override
  String get onboardingNodeApartment => 'Apartment';

  @override
  String get onboardingNodeParking => 'Parking';

  @override
  String get loginDemoDriver => 'Driver';

  @override
  String get loginDemoHost => 'Host';

  @override
  String get loginDemoAdmin => 'Admin';

  @override
  String get loginErrNameLength => 'Full name must be 1 to 100 characters.';

  @override
  String get loginErrEmailInvalid => 'Invalid email address.';

  @override
  String get loginErrPasswordLength => 'Password must be 8 to 128 characters.';

  @override
  String get loginErrPasswordMismatch => 'Passwords do not match.';

  @override
  String get loginErrPasswordRequired => 'Please enter your password.';

  @override
  String get loginErrWrongCredentials => 'Incorrect email or password.';

  @override
  String get loginErrNetwork =>
      'Unable to reach the server. Check your connection and try again.';

  @override
  String get loginErrInvalidData => 'Server returned invalid data.';

  @override
  String get loginErrActionFailed =>
      'Action could not be completed. Please try again.';

  @override
  String get loginActionCreatedAccount => 'Account created';

  @override
  String get loginActionAuthenticated => 'Signed in';

  @override
  String loginProfileLoadFailed(Object action, Object message) {
    return '$action, but failed to load your profile. $message';
  }

  @override
  String get loginWelcome => 'Welcome to\nEV ShareGrid';

  @override
  String get loginSubtitle => 'Smart EV charging network for Da Nang';

  @override
  String get loginTabRegister => 'Sign up';

  @override
  String get loginSessionExpired => 'Session expired';

  @override
  String get loginFieldFullName => 'Full name';

  @override
  String get loginFieldEmail => 'Email';

  @override
  String get loginFieldPassword => 'Password';

  @override
  String get loginFieldConfirmPassword => 'Confirm password';

  @override
  String get loginShowPassword => 'Show password';

  @override
  String get loginHidePassword => 'Hide password';

  @override
  String get loginSubmitting => 'Submitting…';

  @override
  String get loginCreateAccount => 'Create account';

  @override
  String get loginEnterApp => 'Sign in';

  @override
  String get loginSessionHintWeb =>
      'Your session is restored when you reload the page.';

  @override
  String get loginSessionHintApp =>
      'Your session is kept when you reopen the app.';

  @override
  String get loginDemoTitle => 'Quick sign-in (Demo)';

  @override
  String get profileTitle => 'Account';

  @override
  String get profileSignInPrompt => 'Sign in to view your account details.';

  @override
  String get profileEditTitle => 'Edit profile';

  @override
  String get profileFieldFullName => 'Full name';

  @override
  String get profileErrFullNameRequired => 'Please enter your full name';

  @override
  String get profileFieldPhone => 'Phone number';

  @override
  String get profilePhoneHint => 'e.g., 0901234567';

  @override
  String get profileUpdated => 'Profile updated successfully!';

  @override
  String get profileChangePasswordTitle => 'Change password';

  @override
  String get profileFieldCurrentPassword => 'Current password';

  @override
  String get profileErrCurrentPasswordRequired =>
      'Please enter your current password';

  @override
  String get profileFieldNewPassword => 'New password';

  @override
  String get profilePasswordHelper => '8 to 128 characters';

  @override
  String get profileErrNewPasswordLength =>
      'New password must be 8 to 128 characters.';

  @override
  String get profileFieldConfirmNewPassword => 'Confirm new password';

  @override
  String get profileErrConfirmMismatch =>
      'Confirmation password does not match';

  @override
  String get profileChangingPassword => 'Updating…';

  @override
  String get profilePasswordChanged => 'Password changed successfully!';

  @override
  String get profileManageVehicles => 'Manage vehicles';

  @override
  String get profileNotifications => 'Notifications';

  @override
  String get homeCityDaNang => 'Da Nang';

  @override
  String get homeGreetingGeneric => 'Hello';

  @override
  String homeGreetingNamed(Object name) {
    return 'Hello, $name';
  }

  @override
  String homeNotificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications ($count unread)',
      one: 'Notifications (1 unread)',
    );
    return '$_temp0';
  }

  @override
  String get homeTariffTitle => 'Tariff schedule';

  @override
  String homeCurrentHour(Object hour) {
    return 'Now: $hour:00';
  }

  @override
  String get homeTariffLoadFailed => 'Unable to load tariffs from server.';

  @override
  String get homeActionBook => 'Book';

  @override
  String get homeActionSchedule => 'Schedule';

  @override
  String get homeActionMyVehicles => 'My vehicles';

  @override
  String get homeActiveStations => 'Active stations';

  @override
  String get homeViewMap => 'View map';

  @override
  String get homeNoActiveStations => 'No active stations yet.';

  @override
  String get homeStationFallback => 'Charging station';

  @override
  String get homeLatestSchedule => 'Latest schedule';

  @override
  String get homeSignInForSchedules =>
      'Sign in with a Driver account to view schedules.';

  @override
  String get homeNoSchedules => 'No charging schedules yet.';

  @override
  String homeChargeSpan(Object start, Object end) {
    return 'Charge $start–$end';
  }

  @override
  String homePortLabel(Object port) {
    return 'Port $port';
  }

  @override
  String get garageTitle => 'My vehicles';

  @override
  String get garageAddButton => '+ Add vehicle';

  @override
  String get garageSignInPrompt => 'Sign in to view your registered vehicles.';

  @override
  String get garageEmptyTitle => 'No vehicles registered yet.';

  @override
  String get garageEmptyBody =>
      'Add a vehicle to start booking charging sessions.';

  @override
  String get garageAddNow => 'Add vehicle now';

  @override
  String garageDefaultSet(Object vehicle) {
    return 'Set $vehicle as your default vehicle.';
  }

  @override
  String garageDefaultSetError(Object error) {
    return 'Unable to set default: $error';
  }

  @override
  String get garageThisVehicle => 'this vehicle';

  @override
  String garageDeleteTitle(Object plate) {
    return 'Delete vehicle $plate?';
  }

  @override
  String get garageDeleteBody =>
      'This will remove the vehicle from your account. This cannot be undone.';

  @override
  String get garageDeleteConfirm => 'Confirm delete';

  @override
  String garageDeleted(Object plate) {
    return 'Deleted vehicle $plate.';
  }

  @override
  String garageDeleteError(Object error) {
    return 'Failed to delete vehicle: $error';
  }

  @override
  String get garageModelFallback => 'Vehicle model';

  @override
  String get garageDefaultBadge => 'Default';

  @override
  String garageVehicleSpecs(Object connector, Object battery, Object maxKw) {
    return '$connector · Battery $battery kWh · Max $maxKw kW';
  }

  @override
  String garageVehicleSpecsWithTarget(
    Object connector,
    Object battery,
    Object maxKw,
    Object target,
  ) {
    return '$connector · Battery $battery kWh · Max $maxKw kW · Target $target%';
  }

  @override
  String get garageSetDefaultButton => 'Set as default';

  @override
  String get garageEditShort => 'Edit';

  @override
  String get garageDialogEditTitle => 'Edit vehicle';

  @override
  String get garageDialogAddTitle => 'Add new vehicle';

  @override
  String get garageFieldModel => 'Vehicle model';

  @override
  String get garageErrModelRequired => 'Please select a vehicle model';

  @override
  String get garageFieldPlate => 'License plate';

  @override
  String get garagePlateHintMotorbike => 'e.g., 43-B1 123.45';

  @override
  String get garagePlateHintCar => 'e.g., 43A-123.45';

  @override
  String get garageFieldNickname => 'Nickname (optional)';

  @override
  String get garageNicknameHint => 'e.g., Daily VF8, Commuter';

  @override
  String garageDefaultSocLabel(Object soc) {
    return 'Default target SOC: $soc%';
  }

  @override
  String garageDefaultSocSemantics(Object soc) {
    return 'Target SOC $soc percent';
  }

  @override
  String get garageSetDefaultSwitch => 'Set as default vehicle';

  @override
  String get garageAddSubmit => 'Add vehicle';

  @override
  String get mapTitle => 'Charging station map';

  @override
  String get mapSearchLabel => 'Search stations by name or address';

  @override
  String get mapAllVehicles => 'All vehicles';

  @override
  String get mapAllConnectors => 'All connectors';

  @override
  String get mapAllDistances => 'Any distance';

  @override
  String get mapFilterCollapse => 'Less';

  @override
  String mapFilterMoreCount(Object count) {
    return 'More ($count)';
  }

  @override
  String get mapFilterMore => 'More';

  @override
  String get mapFilterOpenNow => 'Open now';

  @override
  String get mapDistanceFromCenter =>
      'Distances from central Da Nang (location off).';

  @override
  String get mapDistanceFromUser => 'Distances from your current location.';

  @override
  String get mapNoMatch => 'No stations match the current filters.';

  @override
  String get mapStatusClosed => 'Not active';

  @override
  String mapDistanceAway(Object km) {
    return '$km km away';
  }

  @override
  String get mapViewDetail => 'View details';

  @override
  String mapStationCountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stations on map · tap a pin for quick view',
      one: '1 station on map · tap a pin for quick view',
    );
    return '$_temp0';
  }

  @override
  String mapFreePortsSummary(Object free, Object total) {
    return '$free/$total free ports';
  }

  @override
  String mapServiceFeeSummary(Object fee) {
    return 'service fee $fee';
  }

  @override
  String get mapMyLocationTooltip => 'My location';

  @override
  String get mapOsmBadge => 'OpenStreetMap';

  @override
  String get stationDetailTitle => 'Station details';

  @override
  String get stationDetailInvalidId => 'Invalid station ID.';

  @override
  String get stationDetailNotActive => 'Inactive';

  @override
  String get stationDetailNoAddress => 'Address unavailable';

  @override
  String get stationDetailOpen247 => 'Open 24/7';

  @override
  String stationDetailPowerCap(Object kw) {
    return 'Station cap $kw kW';
  }

  @override
  String stationDetailFreePortsNow(Object free, Object total) {
    return '$free/$total free ports now';
  }

  @override
  String stationDetailCurrentPrice(Object price) {
    return 'Current tariff $price';
  }

  @override
  String stationDetailServiceFee(Object fee) {
    return 'Service fee $fee';
  }

  @override
  String get stationDetailDirections => 'Directions';

  @override
  String get stationDetailMapsError => 'Unable to open Google Maps.';

  @override
  String get stationDetailWalkInAction => 'At the station? Walk-in charge';

  @override
  String get stationDetailTariffHeader => '24-hour electricity tariff';

  @override
  String get stationDetailTariffFootnote =>
      'Cluster TOU tariff (Vietnam time); station service fee is billed separately.';

  @override
  String get stationDetailPortsHeader => 'Charging ports';

  @override
  String get stationDetailNoPorts => 'No charging ports listed yet.';

  @override
  String stationDetailQuickCharge(Object time, Object soc) {
    return 'Quick charge\nLeave $time · target $soc%';
  }

  @override
  String get stationDetailDetailedBooking => 'Custom booking';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsSignInPrompt => 'Sign in to view notifications.';

  @override
  String get notificationsEmpty => 'No notifications yet.';

  @override
  String notificationsUnreadCount(int count) {
    return '$count unread';
  }

  @override
  String get notificationsLive => 'Live updates';

  @override
  String get notificationsPolling => 'Live stream offline · auto-refreshing';

  @override
  String get notificationsUrgentBadge => 'Urgent · Pick a new schedule';

  @override
  String get notificationsIdleFeeBadge => 'Idle fee';

  @override
  String get notificationsUnreadDot => 'Unread';

  @override
  String get notificationsViewSchedule => 'View schedule';

  @override
  String get notificationsMarkRead => 'Mark as read';

  @override
  String get notificationsPortOnlyChange => 'Port changed · Same window';

  @override
  String notificationsVersionSingle(Object version) {
    return 'Version $version';
  }

  @override
  String notificationsVersionTransition(Object previous, Object version) {
    return 'Version $previous → $version';
  }

  @override
  String notificationsDiffBefore(Object value) {
    return 'Before: $value';
  }

  @override
  String notificationsDiffAfter(Object value) {
    return 'After: $value';
  }

  @override
  String notificationsDiffReason(Object reason) {
    return 'Reason: $reason';
  }

  @override
  String notificationsDiffShortfall(Object oldKwh, Object newKwh) {
    return 'Shortfall: $oldKwh → $newKwh kWh';
  }

  @override
  String get notificationsNoSlots => 'no remaining slots';

  @override
  String notificationsPortLower(Object port) {
    return 'port $port';
  }

  @override
  String get notificationsUrgentOptionsTitle => 'Suggested new options';

  @override
  String get notificationsChooseNewOption => 'Choose new option';

  @override
  String get walkInTitle => 'Walk-in charging';

  @override
  String get walkInIntro =>
      'Already at a station? Enter the station ID printed on the charger (or scan QR). Arrival starts now and places you in the station queue.';

  @override
  String get walkInStationCodeLabel => 'Station ID (on charger/QR)';

  @override
  String get walkInErrStationCode =>
      'Enter the numeric station ID shown on the charger or QR.';

  @override
  String get walkInErrSignInVehicle =>
      'Sign in and register at least one vehicle.';

  @override
  String get walkInErrMissingIds =>
      'Server did not return request_id/job_id for the charging request.';

  @override
  String get walkInNoVehicles =>
      'No vehicles on your account. Add a vehicle in Garage before charging.';

  @override
  String get walkInVehicleLabel => 'Vehicle';

  @override
  String get walkInLeaveAfter => 'Leave station in';

  @override
  String walkInHoursChip(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hrs',
      one: '1 hr',
    );
    return '$_temp0';
  }

  @override
  String walkInLeaveApprox(Object time) {
    return 'Leaving around $time';
  }

  @override
  String walkInCurrentSoc(Object soc) {
    return 'Current battery $soc%';
  }

  @override
  String walkInTargetSoc(Object soc) {
    return 'Target battery $soc%';
  }

  @override
  String get walkInJoinQueue => 'Join queue';

  @override
  String get walkInSchedulerFailed => 'Scheduler could not assign a schedule.';

  @override
  String walkInRequestHeader(Object requestId, Object stationId) {
    return 'Request #$requestId · station #$stationId';
  }

  @override
  String walkInQueuePosition(Object position, Object total) {
    return 'Position $position / $total';
  }

  @override
  String get walkInEtaUnavailable =>
      'Cannot estimate turn time before departure.';

  @override
  String walkInEtaApprox(Object time) {
    return 'Estimated turn around $time';
  }

  @override
  String get walkInEtaDisclaimer =>
      'Turn time is an estimate from the current schedule, not a guarantee.';

  @override
  String walkInPortHeld(Object port, Object time) {
    return 'Holding port $port for you until $time';
  }

  @override
  String walkInHoldWarning(Object minutes) {
    return 'Check in within $minutes min; otherwise the port moves to the next driver.';
  }

  @override
  String walkInPortSeated(Object port) {
    return 'Checked in at port $port';
  }

  @override
  String get walkInHoldExpiredTitle => 'Port hold expired';

  @override
  String get walkInHoldExpiredBody =>
      'Request closed as no-show. You can rejoin the queue.';

  @override
  String walkInQueueState(Object state) {
    return 'Queue status: $state';
  }

  @override
  String get walkInStateUnknown => 'unknown';

  @override
  String get walkInSchedulingCluster => 'Scheduling cluster…';

  @override
  String get walkInCheckIn => 'Check in';

  @override
  String get walkInLeaveQueue => 'Leave queue';

  @override
  String get walkInRejoinQueue => 'Rejoin queue';

  @override
  String get sessionsTitle => 'My bookings';

  @override
  String get sessionsFilterUpcoming => 'Upcoming';

  @override
  String get sessionsSignInPrompt => 'Sign in to view your charging bookings.';

  @override
  String get sessionsEmptyAll =>
      'You have not created any charging requests yet.';

  @override
  String sessionsEmptyFiltered(Object filter) {
    return 'No requests in \"$filter\" status.';
  }

  @override
  String get sessionsNewBooking => 'Book new session';

  @override
  String get sessionsStopTitle => 'Stop charging?';

  @override
  String get sessionsCompleteTitle => 'Complete charging?';

  @override
  String sessionsStopBody(Object ref) {
    return 'Charging for $ref ends now; remaining slots are released for other vehicles and the cluster re-optimizes. This cannot be undone.';
  }

  @override
  String sessionsCompleteBody(Object ref) {
    return 'Charging for $ref will close with the energy delivered so far. This cannot be undone.';
  }

  @override
  String get sessionsStopAction => 'Stop charging';

  @override
  String get sessionsCompleteAction => 'Complete charging';

  @override
  String sessionsEndedNotice(Object ref) {
    return 'Ended charging session for $ref';
  }

  @override
  String sessionsDeliveredSim(Object kwh) {
    return 'delivered $kwh kWh (Simulated)';
  }

  @override
  String get sessionsClusterReoptimizing => 'cluster re-optimizing';

  @override
  String get sessionsReportLateTitle => 'Report late arrival';

  @override
  String get sessionsReportLateBody =>
      'New arrival = booked arrival + delay. The cluster schedule will be re-optimized.';

  @override
  String sessionsLateCommitmentWarning(Object kwh) {
    return 'This schedule has a $kwh kWh commitment. Reporting late releases that commitment and the new schedule may deliver less energy.';
  }

  @override
  String sessionsLateMinutesOption(Object minutes) {
    return 'Late by $minutes min';
  }

  @override
  String sessionsLateReported(Object id) {
    return 'Reported late arrival for #$id';
  }

  @override
  String sessionsNewArrivalTime(Object time) {
    return 'new arrival $time';
  }

  @override
  String sessionsOverstaySimNotice(Object minutes, Object id) {
    return 'Simulated $minutes-min overstay (#$id)';
  }

  @override
  String sessionsIdleFeeCharged(Object fee) {
    return 'idle fee $fee';
  }

  @override
  String get sessionsWithinGrace => 'within free grace period';

  @override
  String get sessionsNextCarReallocated => 'reassigned next vehicle';

  @override
  String sessionsArrivalDeparture(Object arrival, Object departure) {
    return 'Arrive $arrival  —  Leave $departure';
  }

  @override
  String sessionsNeedEnergy(Object kwh) {
    return 'Needed: $kwh kWh';
  }

  @override
  String sessionsCostLabel(Object cost) {
    return 'Cost: $cost';
  }

  @override
  String sessionsIdleFeeLabel(Object fee) {
    return 'Idle fee: $fee';
  }

  @override
  String get sessionsCheckingIn => 'Checking in…';

  @override
  String sessionsCheckInFrom(Object time) {
    return 'Check in from $time';
  }

  @override
  String get sessionsCheckInAtStation => 'Check in at station';

  @override
  String get sessionsOverstayDemoTitle => 'Overstay & idle fee demo';

  @override
  String get sessionsOverstayDemoTag => 'Overstay simulation';

  @override
  String get sessionsOverstay20 => 'Overstay 20 min';

  @override
  String get sessionsOverstay40 => 'Overstay 40 min';

  @override
  String get sessionsProgressTitle => 'Session progress';

  @override
  String sessionsBatteryTarget(Object soc, Object target) {
    return 'Battery ~$soc% / $target%';
  }

  @override
  String sessionsBatteryCurrent(Object soc) {
    return 'Battery ~$soc%';
  }

  @override
  String sessionsDeliveredKwh(Object kwh) {
    return 'Delivered $kwh kWh';
  }

  @override
  String sessionsRemainingMinutes(Object minutes) {
    return '$minutes min left';
  }

  @override
  String sessionsIdleChargingBanner(Object rate, Object accrued) {
    return 'Charging idle fee: $rate / 15 min · accrued $accrued';
  }

  @override
  String sessionsGraceCountdownBanner(Object countdown) {
    return '$countdown left to leave port free';
  }

  @override
  String get bookingTitle => 'Book charging';

  @override
  String get bookingRescheduleTitle => 'Change schedule option';

  @override
  String get bookingErrSignInLoad =>
      'Sign in to load your vehicles and stations.';

  @override
  String get bookingErrNoActiveStations =>
      'No active stations available for booking.';

  @override
  String get bookingErrStationInactive =>
      'Selected station is not active. Please choose another station.';

  @override
  String get bookingErrMissingContext =>
      'Missing account, vehicle, or station data from server.';

  @override
  String get bookingErrQuoteExpired =>
      'Quote has expired. Please refresh quote.';

  @override
  String get bookingRescheduledSuccess =>
      'Switched to the new charging schedule option.';

  @override
  String get bookingErrMissingIds =>
      'Server did not return request_id/job_id for the booking request.';

  @override
  String get bookingErrQuoteExpired2Min =>
      'The 2-minute quote expired. Tap Refresh quote to update.';

  @override
  String get bookingCustomStartTitle => 'Choose custom start time';

  @override
  String bookingCustomStartHint(Object arrival, Object departure) {
    return '15-minute steps within parked window $arrival–$departure. Quote updates automatically.';
  }

  @override
  String bookingJobTimedOut(Object requestId) {
    return 'Server is still scheduling request #$requestId. Tap submit again to continue tracking (no duplicate created) or check Bookings.';
  }

  @override
  String get bookingJobFailedFallback =>
      'Scheduler could not produce a schedule.';

  @override
  String bookingJobStillPending(Object message, Object requestId) {
    return '$message Request #$requestId remains pending.';
  }

  @override
  String get bookingJobRejectedFallback => 'Unable to read optimization job.';

  @override
  String get bookingErrDepartureBeforeArrival =>
      'Departure time must be after arrival time.';

  @override
  String bookingErrExceeds24h(Object end) {
    return 'Pick a time within the 24-hour scheduling horizon, up to $end.';
  }

  @override
  String get bookingPickArrivalDate => 'Select arrival date';

  @override
  String get bookingPickDepartureDate => 'Select departure date';

  @override
  String get bookingToday => 'Today';

  @override
  String get bookingTomorrow => 'Tomorrow';

  @override
  String get bookingPickArrivalTime => 'Select arrival time';

  @override
  String get bookingPickDepartureTime => 'Select departure time';

  @override
  String get bookingPickAction => 'Select';

  @override
  String get bookingHourLabel => 'Hour';

  @override
  String get bookingMinuteLabel => 'Minute';

  @override
  String get bookingStepInfo => 'Details';

  @override
  String get bookingStepOptions => 'Options';

  @override
  String get bookingQuickStep2Title => '2. Departure time and target %?';

  @override
  String bookingQuickPlugInHint(Object arrival) {
    return 'Plug in from $arrival (next 15-minute slot).';
  }

  @override
  String get bookingLeaveAtLabel => 'Leave at';

  @override
  String bookingQuickHourChip(Object time, Object hours) {
    return '$time (+${hours}h)';
  }

  @override
  String get bookingOtherTime => 'Other time';

  @override
  String bookingDepartureSummary(Object time) {
    return 'Departure: $time';
  }

  @override
  String get bookingChargeToLabel => 'Charge to';

  @override
  String get bookingPlugInSocLabel => 'Battery on plug-in (est.)';

  @override
  String bookingQuickEnergyEstimate(
    Object energy,
    Object now,
    Object target,
    Object battery,
  ) {
    return 'Needs ~$energy kWh (estimated from $now% → $target%, $battery kWh battery). Scheduler enforces station/cluster caps and reports any shortfall.';
  }

  @override
  String get bookingErrTargetGreaterThanPlugIn =>
      'Target battery must be higher than plug-in battery.';

  @override
  String get bookingJobRunningHint =>
      'Scheduler is assigning port, 15-minute slots, and power across the cluster.';

  @override
  String get bookingJobRetryingHint =>
      'Optimization job failed; the server will retry automatically.';

  @override
  String get bookingJobQueuedHint =>
      'Request is queued in the cluster, waiting for the scheduler.';

  @override
  String get bookingOptimizingButton => 'Optimizing…';

  @override
  String get bookingOptimizingTitle => 'Optimizing schedule';

  @override
  String bookingOptimizingSub(Object requestId, Object jobId) {
    return 'Request #$requestId · job #$jobId';
  }

  @override
  String get bookingOptimizingFoot =>
      'Your request is scheduled jointly with active requests in the cluster; results open automatically when ready.';

  @override
  String get bookingChooseOptionsTitle => 'Choose charging schedule';

  @override
  String bookingParkedSpan(Object start, Object end) {
    return 'Parked $start–$end';
  }

  @override
  String get bookingQuoteExpiredBar => 'Quote expired';

  @override
  String bookingQuoteValidBar(Object countdown) {
    return 'Quote valid for $countdown';
  }

  @override
  String get bookingRefreshQuote => 'Refresh quote';

  @override
  String get bookingCustomStartCardSub =>
      'Pick a start time in 15-minute steps within your parked window';

  @override
  String bookingPolicyWithFee(Object grace, Object rate, Object fee) {
    return 'Once confirmed, your charging window is locked. You have $grace min after charging to leave; afterwards $rate% of charging cost (≈ $fee) applies per 15 min.';
  }

  @override
  String bookingPolicyNoFee(Object grace, Object rate) {
    return 'Once confirmed, your charging window is locked. You have $grace min after charging to leave; afterwards $rate% of charging cost applies per 15 min.';
  }

  @override
  String get bookingConfirmRescheduleVerb => 'Switch to this schedule';

  @override
  String get bookingConfirmBookVerb => 'Book this schedule';

  @override
  String get bookingFindingOptions => 'Finding schedule options…';

  @override
  String get bookingViewOptionsBtn => 'View schedule options';

  @override
  String get bookingSignInToBook => 'Sign in to book';

  @override
  String get bookingOpen247Lower => 'open 24/7';

  @override
  String get bookingModeQuick => 'Quick 1-step';

  @override
  String get bookingModeDetailed => 'Detailed';

  @override
  String get bookingNoStationSelected => 'No station selected';

  @override
  String get bookingLoadingStations => 'Loading stations from server.';

  @override
  String bookingStationMeta(Object clusterId, Object hours, Object power) {
    return 'Cluster $clusterId · $hours · station cap $power kW';
  }

  @override
  String get bookingChangeStation => 'Change station';

  @override
  String get bookingStationShortFallback => 'Station';

  @override
  String get bookingStep1Vehicle => '1. Choose vehicle';

  @override
  String get bookingNoVehiclesPrompt =>
      'You have no registered vehicles. Add a vehicle to book.';

  @override
  String get bookingDefaultSuffix => ' (default)';

  @override
  String bookingMaxKwPill(Object kw) {
    return 'Max $kw kW';
  }

  @override
  String get bookingVehicleFromServer =>
      'Vehicle specs are loaded from your account. ';

  @override
  String get bookingStep2Time => '2. Parked window at station';

  @override
  String get bookingArrivalLabel => 'Arrival';

  @override
  String get bookingDepartureLabel => 'Departure';

  @override
  String get bookingHourlyRoundingTitle => 'Hourly rounding';

  @override
  String get bookingHourlyRoundingSub =>
      'Charging block starts on the hour (:00) for whole hours. Includes 15-minute free departure grace.';

  @override
  String get bookingStep3Soc => '3. Battery level';

  @override
  String get bookingCurrentSocLabel => 'Current battery';

  @override
  String get bookingTargetSocLabel => 'Target battery';

  @override
  String get bookingEnergyNeededLabel => 'Energy needed';

  @override
  String bookingEnergyFormula(
    Object target,
    Object now,
    Object battery,
    Object eta,
    Object energy,
  ) {
    return 'Est. ($target − $now)% × $battery kWh ÷ $eta = $energy kWh';
  }

  @override
  String get bookingErrSocOrder =>
      'Target battery must be higher than current battery';

  @override
  String get bookingPrecheckLabel => 'Pre-check before quoting';

  @override
  String get bookingPrecheckConnectorTitle => 'Connector match';

  @override
  String bookingPrecheckConnectorOk(
    Object connector,
    Object count,
    Object codes,
  ) {
    return 'Vehicle $connector – station has $count active $connector port(s) ($codes).';
  }

  @override
  String bookingPrecheckConnectorFail(Object connector) {
    return 'Server has not confirmed an active $connector port at this station.';
  }

  @override
  String get bookingPrecheckSocTimeTitle => 'Valid SOC & times';

  @override
  String bookingPrecheckSocTimeOk(Object now, Object target) {
    return '$now% < $target% ≤ 100%, departure after arrival.';
  }

  @override
  String get bookingPrecheckSocTimeFail =>
      'Requires current SOC < target SOC ≤ 100% and departure after arrival.';

  @override
  String bookingViewConflictRequest(Object ref) {
    return 'View conflicting $ref';
  }

  @override
  String get bookingFallbackAutoBook => 'Book with auto-scheduling';

  @override
  String get bookingOptionUnavailable => 'Unavailable';

  @override
  String bookingOptionShortfall(Object kwh) {
    return 'Shortfall $kwh kWh';
  }

  @override
  String bookingOptionChargeArrow(Object start, Object end) {
    return 'Charge $start → $end';
  }

  @override
  String bookingOptionExpectedSoc(Object soc) {
    return 'SOC $soc%';
  }

  @override
  String bookingOptionDeltaVsAi(Object delta) {
    return '+$delta vs. AI recommended';
  }

  @override
  String get bookingEditCustomStart => 'Change start time';

  @override
  String bookingStationNumber(Object id) {
    return 'Station #$id';
  }

  @override
  String bookingSuggestionPorts(Object count, Object connector) {
    return '$count $connector port(s)';
  }

  @override
  String get bookingServerSuggestions => 'Server suggestions';

  @override
  String bookingUseWindow(Object window) {
    return 'Use window $window';
  }

  @override
  String get bookingOtherStationsHint =>
      'Other compatible stations (same time):';

  @override
  String get resultTitle => 'Charging schedule';

  @override
  String get resultLoadErrorFallback => 'Unable to load schedule from server.';

  @override
  String get resultConfirmedSnack =>
      'Schedule confirmed. Your charging window is now locked.';

  @override
  String get resultCancelDialogTitle => 'Cancel schedule?';

  @override
  String resultCancelDialogBody(Object ref) {
    return 'Cancelling $ref releases the port for other vehicles. This cannot be undone.';
  }

  @override
  String get resultKeepSchedule => 'Keep';

  @override
  String get resultCancelAction => 'Cancel schedule';

  @override
  String get resultCancelling => 'Cancelling…';

  @override
  String get resultCancelledSnack => 'Charging schedule cancelled.';

  @override
  String get resultRescheduleAction => 'Change option';

  @override
  String get resultConfirmAction => 'Confirm schedule';

  @override
  String get resultConfirming => 'Confirming…';

  @override
  String resultCommitmentExact(
    Object start,
    Object end,
    Object date,
    Object station,
  ) {
    return 'Window $start–$end on $date at $station is held. Only port reassignment may occur; time will not shift.';
  }

  @override
  String get resultCommitmentGeneric =>
      'After confirmation, your charging window is locked; only port reassignment may occur if needed.';

  @override
  String get resultEmptyPrompt =>
      'No schedule yet. Submit a request from the Booking screen.';

  @override
  String get resultPendingTitle => 'Request is waiting for the scheduler.';

  @override
  String get resultPendingSub =>
      'This view updates automatically when the cluster optimization finishes.';

  @override
  String get resultDoneBanner =>
      'Charging session completed. Figures below reflect the completed session.';

  @override
  String get resultMetricSocUnplug => 'Final SOC';

  @override
  String get resultMetricSocLeave => 'Target SOC';

  @override
  String get resultMetricEnergy => 'Energy';

  @override
  String get resultMetricTotal => 'Total';

  @override
  String resultShortfallAlert(Object kwh) {
    return 'Shortfall of $kwh kWh below target SOC due to station/cluster power cap.';
  }

  @override
  String get resultChartDoneTitle => 'Charged slots';

  @override
  String get resultChartTitle => 'Schedule timeline';

  @override
  String resultChartSlotsSummary(int count, Object duration) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots · $duration',
      one: '1 slot · $duration',
    );
    return '$_temp0';
  }

  @override
  String get resultCommitmentTitle => 'Commitment & rules';

  @override
  String resultIdleRuleBody(Object grace, Object rate, Object fee) {
    return 'Departure rule: $grace min free after charging; afterwards $rate% of charging fee (≈ $fee) per 15 min.';
  }

  @override
  String get resultWhyTitle => 'Why this schedule';

  @override
  String get resultWhyFallback =>
      'Scheduled according to electricity tariffs and available station/cluster power caps.';

  @override
  String get resultFallbackNotice =>
      'Fallback schedule generated when the primary solver hit its time or size limit.';

  @override
  String resultSolveSeconds(Object seconds) {
    return '$seconds s';
  }

  @override
  String get resultConfirmedLockedBadge => 'Confirmed · Window locked';

  @override
  String get resultAwaitingConfirmBadge => 'Awaiting confirmation';

  @override
  String get resultNoWindow => 'No window assigned';

  @override
  String get resultYourSchedule => 'Your charging schedule';

  @override
  String resultPlugInMilestone(Object time) {
    return 'Plug in $time';
  }

  @override
  String resultFinishMilestone(Object time) {
    return 'Done $time';
  }

  @override
  String resultLeaveMilestone(Object time) {
    return 'Leave $time';
  }

  @override
  String get resultConfirmedTicketTitle => 'Confirmed schedule ticket';

  @override
  String get resultTicketWindow => 'Window';

  @override
  String get resultTicketStationPort => 'Station & port';

  @override
  String get resultTotalPayment => 'Total payment';

  @override
  String resultTicketIdleFooter(Object grace, Object rate, Object fee) {
    return 'Leave within $grace min free · overdue $rate% ($fee) / 15 min.';
  }

  @override
  String resultMoreExpensiveThanAi(Object amount) {
    return '$amount more than AI recommended';
  }

  @override
  String resultSavedVsChargeNow(Object amount) {
    return 'Save $amount vs. Charge now';
  }

  @override
  String get resultCostCardTitle => 'Cost breakdown';

  @override
  String get resultUnitPriceMissing => 'Unit price: —';

  @override
  String resultUnitPriceValue(Object price) {
    return 'Unit price: $price';
  }

  @override
  String get resultServiceFee => 'Service fee';

  @override
  String get resultIdleFee => 'Idle fee';

  @override
  String resultViewEachSlot(int count) {
    return 'View 15-minute slots ($count)';
  }

  @override
  String get resultCancelledNotice =>
      'Charging request cancelled. Future slots have been released.';

  @override
  String get resultNoShowNotice =>
      'Request marked no-show because check-in missed the grace period.';

  @override
  String get resultFailedNotice =>
      'Request could not be scheduled and was closed.';

  @override
  String get resultNoActiveSchedule => 'No active schedule remaining.';

  @override
  String get resultFeasibilityFull => 'Fully feasible';

  @override
  String get resultFeasibilityPartial => 'Partial delivery';

  @override
  String get resultFeasibilityInfeasible => 'Infeasible';

  @override
  String get resultFeasibilityTitle => 'Booking feasibility check';

  @override
  String resultFeasibilityExpected(Object expected, Object needed) {
    return 'Est. $expected/$needed kWh';
  }

  @override
  String get resultFeasibilityAlternatives => 'Alternatives';

  @override
  String get resultAltOtherStation => 'Another station in cluster';

  @override
  String get resultAltShiftTime => 'Shift time';

  @override
  String get resultAltGeneric => 'Option';

  @override
  String resultAltExpectedKwh(Object kwh) {
    return '$kwh kWh estimated';
  }

  @override
  String get commonDone => 'Done';

  @override
  String bookingBatteryKwhPill(Object battery) {
    return 'Battery $battery kWh';
  }

  @override
  String get hostBackInUnknown => 'Unknown';

  @override
  String get hostBackIn1h => 'In 1 hour';

  @override
  String get hostBackIn2h => 'In 2 hours';

  @override
  String get hostBackIn4h => 'In 4 hours';

  @override
  String get hostBackIn1d => 'In 1 day';

  @override
  String get hostExpectedBackLabel => 'Expected back online';

  @override
  String hostExpectedBackAt(Object time, Object date) {
    return 'Expected back online $time $date';
  }

  @override
  String get hostNoStationsAccount => 'No stations belong to this account yet.';

  @override
  String get hostStationNotOwned =>
      'This station does not belong to your account.';

  @override
  String get hostStationNotOwnedBack =>
      'Station does not belong to your account · Back to list';

  @override
  String get hostScheduleGridTitle => 'Port usage by 15-minute slot';

  @override
  String hostScheduleActiveSlotsTitle(Object count) {
    return 'Active scheduled slots · $count';
  }

  @override
  String hostScheduleSlotSubtitle(
    Object requestId,
    Object port,
    Object version,
  ) {
    return 'Request #$requestId · Port $port · Schedule v$version';
  }

  @override
  String get hostPortsTitle => 'Ports and maintenance';

  @override
  String get hostPortsAddDialogTitle => 'Add charging port';

  @override
  String get hostPortsFieldCode => 'Port code';

  @override
  String get hostPortsFieldConnector => 'Connector';

  @override
  String get hostPortsFieldControl => 'Control type';

  @override
  String get hostPortsFieldMinPower => 'Min power (kW)';

  @override
  String get hostPortsFieldMaxPower => 'Max power (kW)';

  @override
  String hostPortsAddedMessage(Object code, Object status) {
    return 'Added port $code · $status';
  }

  @override
  String hostPortsEnableTitle(Object code) {
    return 'Re-enable port $code?';
  }

  @override
  String hostPortsMaintTitle(Object code) {
    return 'Put port $code into maintenance?';
  }

  @override
  String hostPortsOfflineTitle(Object code) {
    return 'Take port $code offline?';
  }

  @override
  String get hostPortsEnableBody =>
      'The port will accept vehicles again. This re-optimizes the cluster schedule and may adjust other drivers\' schedules.';

  @override
  String get hostPortsDisableBody =>
      'Future slots on this port will move to another available port; otherwise affected drivers will be notified of any shortfall. This re-optimizes the cluster schedule.';

  @override
  String hostPortsChangedMessage(Object code, Object status, Object opt) {
    return 'Port $code · $status · $opt';
  }

  @override
  String get hostPortsAddButton => 'Add port';

  @override
  String get hostPortsViewScheduleButton => 'View station schedule';

  @override
  String get hostPortsReoptNote =>
      'Changing port status triggers a cluster-wide schedule re-optimization.';

  @override
  String get hostPortsEmpty => 'This station has no ports yet.';

  @override
  String get hostPortsActionEnable => 'Re-enable port';

  @override
  String get hostPortsActionMaint => 'Set maintenance';

  @override
  String get hostPortsActionOffline => 'Take offline';

  @override
  String hostReportCsvDownloaded(Object filename) {
    return 'Downloaded $filename';
  }

  @override
  String hostReportCsvCopied(Object filename) {
    return 'File download unavailable on this device: copied $filename to clipboard';
  }

  @override
  String get hostReportMonthLabel => 'Month';

  @override
  String get hostReportDownloadCsv => 'Download CSV';

  @override
  String get hostReportSimFallbackNote =>
      'Simulated: figures estimated from schedule.';

  @override
  String get hostReportKpiRequests => 'Monthly requests';

  @override
  String hostReportKpiRequestsNote(
    Object done,
    Object noShow,
    Object cancelled,
    Object failed,
    Object open,
  ) {
    return 'Done $done · No-show $noShow · Cancelled $cancelled · Failed $failed · Open $open';
  }

  @override
  String get hostReportKpiEnergy => 'Energy delivered';

  @override
  String hostReportKpiSessions(Object count) {
    return '$count sessions';
  }

  @override
  String hostReportKpiSessionsSim(Object count) {
    return '$count sessions · Simulated';
  }

  @override
  String get hostReportKpiSavings => 'Savings vs. Charge now';

  @override
  String hostReportKpiSavingsNote(Object scheduled, Object chargeNow) {
    return 'Scheduled $scheduled · Charge now $chargeNow';
  }

  @override
  String get hostReportKpiPeak => 'Peak power';

  @override
  String hostReportKpiPeakAt(Object time, Object date) {
    return ' at $time $date';
  }

  @override
  String hostReportKpiPeakNote(
    Object peakKw,
    Object peakAt,
    Object pct,
    Object capKw,
    Object overCap,
  ) {
    return 'Scheduled peak $peakKw kW$peakAt · $pct% of $capKw kW cap · $overCap slots over cap';
  }

  @override
  String get hostReportKpiOnTime => 'On-time rate';

  @override
  String hostReportKpiOnTimeNote(Object onTime, Object done) {
    return '$onTime/$done completed requests';
  }

  @override
  String get hostReportKpiNoShow => 'No-show rate';

  @override
  String hostReportKpiNoShowNote(Object count, Object total) {
    return '$count/$total requests';
  }

  @override
  String hostReportWithoutRefNote(Object count) {
    return '$count request(s) no longer have a schedule and therefore lack a Charge-now baseline; excluded from savings.';
  }

  @override
  String get hostFilterPaused => 'Maintenance / offline';

  @override
  String get hostFilterClosed => 'Rejected / locked';

  @override
  String hostStationCreatedMsg(Object id, Object status) {
    return 'Station #$id · $status';
  }

  @override
  String hostStationUpdatedMsg(Object id, Object status, Object opt) {
    return 'Station #$id · $status · $opt';
  }

  @override
  String hostStationStatusOpenTitle(Object name) {
    return 'Reopen station $name?';
  }

  @override
  String hostStationStatusMaintTitle(Object name) {
    return 'Put entire station $name into maintenance?';
  }

  @override
  String hostStationStatusOfflineTitle(Object name) {
    return 'Take entire station $name offline?';
  }

  @override
  String get hostStationStatusOpenBody =>
      'Station will accept bookings again. This re-optimizes the cluster schedule.';

  @override
  String get hostStationStatusDisableBody =>
      'All booked requests not yet charging at this station will be cancelled and drivers notified; active sessions are not interrupted. This re-optimizes the cluster schedule.';

  @override
  String hostStationAffectedCancelled(Object count) {
    return '$count request(s) cancelled';
  }

  @override
  String get hostStationActionEdit => 'Edit station';

  @override
  String get hostStationActionMaint => 'Station maintenance';

  @override
  String get hostStationActionOffline => 'Take offline';

  @override
  String get hostStationActionReopen => 'Reopen station';

  @override
  String get hostStationActionPorts => 'View ports';

  @override
  String get hostStationActionSchedule => 'Schedule';

  @override
  String get hostStationRegisterNew => 'Register new station';

  @override
  String get hostStationSearchLabel =>
      'Search by name, address, province, or station ID';

  @override
  String hostStationCountSummary(Object visible, Object total) {
    return '$visible/$total stations · newest first';
  }

  @override
  String get hostStationEmptyList => 'No stations registered yet.';

  @override
  String get hostStationEmptyFilter => 'No stations match the filter.';

  @override
  String hostStationCardMeta(Object address, Object status, Object kw) {
    return '$address · $status · cap $kw kW';
  }

  @override
  String get hostStationFormErrRequired => 'Please enter a value.';

  @override
  String get hostStationFormErrNumber => 'Please enter a valid number.';

  @override
  String hostStationFormEditTitle(Object id) {
    return 'Edit station #$id';
  }

  @override
  String get hostStationFormNoClusters =>
      'No active clusters available. Contact ADMIN.';

  @override
  String hostStationFormEditHeader(Object clusterId, Object status) {
    return 'Cluster #$clusterId · $status';
  }

  @override
  String hostStationFormEditHeaderRejected(Object clusterId, Object status) {
    return 'Cluster #$clusterId · $status · saving resubmits for review';
  }

  @override
  String get hostStationFormFieldCluster => 'Cluster';

  @override
  String get hostStationFormFieldName => 'Station name';

  @override
  String get hostStationFormFieldAddress => 'Address';

  @override
  String get hostStationFormFieldProvince => 'Province/City';

  @override
  String get hostStationFormFieldVehicleType => 'Supported vehicles';

  @override
  String get hostStationFormOpen24h => 'Open 24 hours';

  @override
  String get hostStationFormOpenTime => 'Opening time (HH:MM)';

  @override
  String get hostStationFormOpenTimeErr => 'Enter HH:MM format, e.g. 06:00.';

  @override
  String get hostStationFormCloseTime => 'Closing time (HH:MM)';

  @override
  String get hostStationFormCloseTimeErr => 'Enter HH:MM format, e.g. 22:00.';

  @override
  String get hostStationFormCloseSameErr =>
      'Closing time must differ from opening time (or enable Open 24 hours).';

  @override
  String get hostStationFormPowerCap => 'Station power cap (kW)';

  @override
  String get hostStationFormPowerCapErr =>
      'Station cap must be > 0 (not the sum of port powers).';

  @override
  String get hostStationFormServiceFee => 'Service fee (VND/session)';

  @override
  String get hostStationFormServiceFeeErr => 'Service fee cannot be negative.';

  @override
  String get hostStationFormMaxSession => 'Max session duration (min)';

  @override
  String get hostStationFormMaxSessionErr =>
      'Enter a whole number of minutes between 15 and 1440.';

  @override
  String get hostStationFormPickOnMap => 'Pick location on map';

  @override
  String get hostStationFormLat => 'Latitude · required for approval';

  @override
  String get hostStationFormLatNeedLng => 'Also enter longitude.';

  @override
  String get hostStationFormLatRange => 'Latitude must be between -90 and 90.';

  @override
  String get hostStationFormLng => 'Longitude · required for approval';

  @override
  String get hostStationFormLngNeedLat => 'Also enter latitude.';

  @override
  String get hostStationFormLngRange =>
      'Longitude must be between -180 and 180.';

  @override
  String get adminCheckOk => 'Passed';

  @override
  String get adminCheckWarn => 'Warning';

  @override
  String get adminCheckFail => 'Error';

  @override
  String get adminAuditActClusterCreated => 'Cluster created';

  @override
  String get adminAuditActClusterUpdated => 'Cluster updated';

  @override
  String get adminAuditActTariffsReplaced => 'Tariffs replaced';

  @override
  String get adminAuditActStationCreated => 'Station registered';

  @override
  String get adminAuditActStationUpdated => 'Station updated';

  @override
  String get adminAuditActStationStatus => 'Station status changed';

  @override
  String get adminAuditActStationVerified => 'Station approved';

  @override
  String get adminAuditActStationUnverified => 'Station unverified';

  @override
  String get adminAuditActStationRejected => 'Station rejected';

  @override
  String get adminAuditActStationLocked => 'Station locked';

  @override
  String get adminAuditActPortCreated => 'Port added';

  @override
  String get adminAuditActPortStatus => 'Port status changed';

  @override
  String get adminAuditEntityCluster => 'Cluster';

  @override
  String get adminAuditEntityStation => 'Station';

  @override
  String get adminAuditEntityPort => 'Port';

  @override
  String get adminAuditFilterEntity => 'Entity';

  @override
  String get adminAuditFilterAllEntities => 'All entities';

  @override
  String get adminAuditFilterAction => 'Action';

  @override
  String get adminAuditFilterAllActions => 'All actions';

  @override
  String get adminAuditFilterRole => 'Role';

  @override
  String get adminAuditFilterAllRoles => 'All roles';

  @override
  String get adminAuditFilterEntityId => 'Entity ID';

  @override
  String get adminAuditFilterButton => 'Filter';

  @override
  String get adminAuditEmpty => 'No audit records match the filter.';

  @override
  String get adminAuditPrevPage => 'Previous';

  @override
  String get adminAuditNextPage => 'Next';

  @override
  String adminClustersEditTitle(Object id) {
    return 'Cluster #$id power cap';
  }

  @override
  String get adminClustersFieldGridLimit => 'Cluster power cap (kW)';

  @override
  String adminClustersUpdatedMsg(Object id, Object kw, Object opt) {
    return 'Set cluster #$id cap to $kw kW · $opt';
  }

  @override
  String get adminClustersCreateTitle => 'Create cluster';

  @override
  String get adminClustersFieldName => 'Cluster name';

  @override
  String get adminClustersFieldLat => 'Centroid latitude (optional)';

  @override
  String get adminClustersFieldLng => 'Centroid longitude (optional)';

  @override
  String adminClustersCreatedMsg(Object id, Object name, Object kw) {
    return 'Created cluster #$id $name · cap $kw kW';
  }

  @override
  String adminClustersCreatedNoTariff(Object id, Object name, Object kw) {
    return 'Created cluster #$id $name · cap $kw kW · no tariff yet';
  }

  @override
  String get adminClustersCreateButton => 'Create cluster';

  @override
  String get adminClustersNeedsTariffNote =>
      'The new cluster has no tariff yet: stations cannot be approved and bookings cannot be created here.';

  @override
  String get adminClustersConfigureTariff => 'Configure tariff';

  @override
  String get adminClustersEmpty => 'No clusters yet.';

  @override
  String adminClustersRowSubtitle(Object status, Object kw) {
    return '$status · Cluster cap $kw kW';
  }

  @override
  String get adminClustersEditPower => 'Edit cap';

  @override
  String adminReviewApproveTitle(Object id) {
    return 'Approve and activate station #$id?';
  }

  @override
  String adminReviewApproveMeta(
    Object clusterId,
    Object clusterName,
    Object kw,
    Object ports,
  ) {
    return 'Cluster #$clusterId$clusterName · station cap $kw kW · $ports active ports';
  }

  @override
  String get adminReviewApproveBody =>
      'The station will appear on the map and accept bookings immediately; the cluster will re-optimize.';

  @override
  String get adminReviewLater => 'Later';

  @override
  String get adminReviewApproveAction => 'Approve & activate';

  @override
  String get adminReviewFieldReason => 'Reason';

  @override
  String adminReviewRejectTitle(Object id) {
    return 'Reject station #$id';
  }

  @override
  String adminReviewLockTitle(Object id) {
    return 'Lock station #$id · booked requests will be cancelled';
  }

  @override
  String get adminReviewActionReject => 'Reject';

  @override
  String get adminReviewActionUnverify => 'Unverify · move to pending';

  @override
  String get adminReviewActionUnlock => 'Unlock';

  @override
  String get adminReviewActionLock => 'Lock station';

  @override
  String get adminReviewEmpty => 'No stations in this status.';

  @override
  String adminReviewStationMeta(
    Object address,
    Object clusterId,
    Object status,
  ) {
    return '$address · Cluster #$clusterId · $status';
  }

  @override
  String adminReviewRefCoords(Object lat, Object lng) {
    return 'Reference coordinates · $lat, $lng';
  }

  @override
  String get adminReviewNeedCoords =>
      'Latitude and longitude are required to approve.';

  @override
  String get adminForecastTitle => 'Charging demand forecast';

  @override
  String get adminForecastNoHoldout => 'No holdout error metrics';

  @override
  String adminForecastMetrics(Object mae, Object rmse) {
    return 'MAE $mae · RMSE $rmse arrivals/hr';
  }

  @override
  String get adminForecastLabelSim => 'Label: Forecast · Simulated data';

  @override
  String get adminForecastLabelReal => 'Label: Forecast · from real check-ins';

  @override
  String get adminForecastDisclaimer =>
      'Simulated: 24-hour charging arrival forecast from cluster check-in history. Not used for power control.';

  @override
  String get adminForecastClusterLabel => 'Cluster';

  @override
  String get adminForecastModelLabel => 'Requested model';

  @override
  String get adminForecastUseSimTitle => 'Include simulated history';

  @override
  String get adminForecastUseSimSub =>
      'Include simulated check-ins in training data; output is labeled Simulated.';

  @override
  String get adminForecastRunning => 'Running…';

  @override
  String get adminForecastRunBtn => 'Run AI forecast';

  @override
  String get adminForecastRetrainBtn => 'Retrain models';

  @override
  String get adminForecastNoHistoryTitle =>
      'No check-in history for forecasting';

  @override
  String get adminForecastNoHistoryWithSim =>
      'This cluster has no check-ins, including simulated data. Seed simulated history and try again.';

  @override
  String get adminForecastNoHistoryRealOnly =>
      'This cluster has no real check-ins yet. Enable \"Include simulated history\" to test with simulated data.';

  @override
  String get adminForecastEnableSimBtn => 'Enable simulated data';

  @override
  String adminForecastTrainedHeader(Object hours, Object best) {
    return 'Trained on $hours hours of history · Best: $best';
  }

  @override
  String adminForecastResultHeader(
    Object clusterId,
    Object model,
    Object seconds,
  ) {
    return 'Cluster #$clusterId · Model used: $model · ran in $seconds s';
  }

  @override
  String adminForecastArrivalsUnit(Object count) {
    return '$count arrivals';
  }

  @override
  String get adminTariffTitle => 'Cluster electricity tariffs';

  @override
  String adminTariffErrPrice(Object day, Object row) {
    return '$day row $row: tariff price must be a non-negative number';
  }

  @override
  String adminTariffErrClock(Object day, Object row) {
    return '$day row $row: time must be in HH:MM format';
  }

  @override
  String adminTariffErrEndBeforeStart(Object day, Object start) {
    return '$day: end time must be after start time ($start)';
  }

  @override
  String get adminTariffIssueOverlap => 'overlap';

  @override
  String get adminTariffIssueGap => 'gap';

  @override
  String adminTariffErrGapOverlap(Object day, Object issue, Object time) {
    return '$day: tariff has a $issue at $time';
  }

  @override
  String adminTariffErrCover24h(Object day) {
    return '$day: tariff must cover through 24:00';
  }

  @override
  String get adminTariffErrNeedMonSatSun =>
      'Tariff must include both Mon – Sat and Sunday';

  @override
  String get adminTariffErrDateFmt => 'Effective date must be YYYY-MM-DD';

  @override
  String get adminTariffErrDatePast => 'Effective date cannot be in the past';

  @override
  String adminTariffSavedMsg(Object count, Object validFrom, Object opt) {
    return 'Saved $count tariff windows effective from $validFrom · $opt';
  }

  @override
  String get adminTariffIntroNote =>
      'Saving replaces the cluster\'s entire tariff starting on the effective date. Each day type must cover 00:00–24:00 with no gaps or overlaps. Previous rows are archived and the cluster re-optimizes with the new rates.';

  @override
  String get adminTariffConvertedNote =>
      'This cluster uses legacy WEEKDAY/WEEKEND tariffs. Copied to MON_SAT/SUNDAY; verify Saturday rates before saving.';

  @override
  String get adminTariffEditorHeading => 'Edit tariffs';

  @override
  String get adminTariffHolidayNote =>
      'Holiday windows are saved but not yet applied during scheduling (no holiday calendar). Leave empty if unused.';

  @override
  String adminTariffDayEmpty(Object day) {
    return '$day has no tariff windows yet.';
  }

  @override
  String get adminTariffAddWindow => 'Add window';

  @override
  String get adminTariffValidFromLabel => 'Effective date (YYYY-MM-DD)';

  @override
  String adminTariffValidationHeader(Object errors) {
    return 'Not saved — tariff has validation errors:\n$errors';
  }

  @override
  String get adminTariffSaveBtn => 'Save tariffs';

  @override
  String get adminTariffDiscardTitle => 'Discard unsaved tariffs?';

  @override
  String get adminTariffDiscardBody =>
      'Your tariff draft has unsaved changes. Leaving will discard them.';

  @override
  String get adminTariffStayBtn => 'Stay';

  @override
  String get adminTariffDiscardBtn => 'Discard';

  @override
  String get adminTariffFieldStart => 'Start';

  @override
  String get adminTariffFieldEnd => 'End';

  @override
  String get adminTariffFieldBand => 'Tier';

  @override
  String get adminTariffFieldPrice => 'Price (VND/kWh)';

  @override
  String get adminTariffRemoveTooltip => 'Remove window';

  @override
  String get adminTariffCurrentHeading => 'Tariff windows in effect today';

  @override
  String get adminTariffCurrentEmpty =>
      'No tariffs configured for this cluster yet.';

  @override
  String get adminSolverEyebrow =>
      'Admin · optimization_job & optimization_run';

  @override
  String get adminSolverTitle => 'Solver & queue monitor';

  @override
  String get adminSolverReload => 'Reload';

  @override
  String adminSolverClusterFallback(Object id) {
    return 'Cluster #$id';
  }

  @override
  String adminSolverStaleItem(Object cluster, Object time) {
    return '$cluster (since $time)';
  }

  @override
  String adminSolverStaleBanner(Object items) {
    return 'Events pending over 1 hour without processing: $items. Check worker and optimization queue.';
  }

  @override
  String get adminSolverFallbackThreshold =>
      'request count exceeded primary solver threshold';

  @override
  String get adminSolverFallbackTime => 'primary solver time budget exhausted';

  @override
  String get adminSolverFallbackSeed =>
      'primary solver did not improve initial seed';

  @override
  String get adminSolverFallbackError => 'primary solver encountered an error';

  @override
  String adminSolverAckFailed(Object message) {
    return 'Could not acknowledge: $message';
  }

  @override
  String adminSolverDeadUrgent(Object count, Object clusters, Object covered) {
    return '$count DEAD event(s) have no subsequent optimization run$clusters. Check AI Engine and worker, then re-optimize the cluster.$covered';
  }

  @override
  String adminSolverDeadCoveredExtra(Object count) {
    return ' $count other DEAD event(s) were already covered by later runs.';
  }

  @override
  String adminSolverDeadCoveredOnly(Object count) {
    return '$count DEAD event(s) were already absorbed by later optimization runs; current schedules are unaffected.';
  }

  @override
  String get adminSolverAckButton => 'Acknowledge';

  @override
  String get adminSolverKpiQueueDepth => 'Queue depth';

  @override
  String adminSolverKpiQueueNote(Object pending, Object retrying, Object dead) {
    return '$pending pending · $retrying retrying · $dead dead events';
  }

  @override
  String get adminSolverKpiJobs => 'Queued / running jobs';

  @override
  String adminSolverKpiJobsNote(Object failed) {
    return 'Unretried failed jobs: $failed';
  }

  @override
  String get adminSolverKpiFallback => 'FALLBACK / total runs';

  @override
  String get adminSolverNoRunsYet => 'No optimization runs yet';

  @override
  String get adminSolverKpiSolveMs => 'Average solve_ms';

  @override
  String adminSolverKpiSolveMsNote(Object max) {
    return 'Max $max · AI-reported, excludes API latency';
  }

  @override
  String get adminSolverQueueCardTitle => 'Queue by cluster';

  @override
  String adminSolverUpdatedAt(Object time) {
    return 'Updated $time';
  }

  @override
  String get adminSolverColDepth => 'Depth';

  @override
  String get adminSolverColQueued => 'Queued';

  @override
  String get adminSolverColRunning => 'Running';

  @override
  String get adminSolverColFailed => 'Failed';

  @override
  String get adminSolverColPendingEvents => 'Pending';

  @override
  String get adminSolverColRetrying => 'Retrying';

  @override
  String get adminSolverColDead => 'Dead';

  @override
  String get adminSolverColOldest => 'Oldest event';

  @override
  String get adminSolverQueueFootnote =>
      'Depth = pending + retrying events. Multiple events in the same cluster coalesce into one job; dead events are excluded from depth.';

  @override
  String get adminSolverJobsCardTitle => 'Recent optimization jobs';

  @override
  String get adminSolverJobsEmpty => 'No optimization jobs yet.';

  @override
  String get adminSolverColTrigger => 'Trigger';

  @override
  String get adminSolverColAttempts => 'Tries';

  @override
  String get adminSolverColQueuedAt => 'Queued at';

  @override
  String get adminSolverColStatus => 'Status';

  @override
  String get adminSolverRunsCardTitle => 'Recent runs';

  @override
  String get adminSolverRunsSubtitle =>
      'Operational runs, excluding benchmarks';

  @override
  String get adminSolverRunsEmpty => 'No operational optimization runs yet.';

  @override
  String get adminSolverColAlgorithm => 'Algorithm';

  @override
  String get adminSolverColShortfall => 'Shortfall kWh';

  @override
  String get adminSolverColStartedAt => 'At';

  @override
  String get adminSolverRunsFootnote =>
      'FEASIBLE: valid schedule, optimality unproven · FALLBACK: LLF fallback with AI reason · INFEASIBLE/ERROR: no schedule issued.';

  @override
  String get adminSolverLeaseExpired =>
      'lease expired – worker may have stopped';

  @override
  String get adminSolverErrorFallbackCode => 'ERROR';

  @override
  String adminSolverRetryAt(Object time) {
    return 'Retry at $time';
  }

  @override
  String get adminBenchMilpLimitNote =>
      'MILP_MPC solves the full cluster via SCIP (including port selection) and is only for small reference checks; production scheduling uses MASTER_LP. Measured 14/12/2026 (seed 42, TOU tariff, 10 s per cluster, Intel i5-13420H): 8-request case reached OPTIMAL; across 22 benchmark scenarios (47–344 requests/cluster), MILP_MPC solved 1/34 clusters directly (59 requests), 30 fell back to LLF (FALLBACK), and 3 clusters over 250 requests routed to MASTER_LP.';

  @override
  String get adminBenchErrScenariosTimeout =>
      'Server did not return scenario list within 10 seconds.';

  @override
  String get adminBenchErrScenariosLoad =>
      'Unable to load benchmark scenarios.';

  @override
  String adminBenchRunningProgress(
    Object algorithm,
    Object index,
    Object total,
    Object requests,
  ) {
    return 'Running $algorithm ($index/$total) · $requests requests';
  }

  @override
  String get adminBenchErrRunTimeout =>
      'Server did not return results after 125 seconds.';

  @override
  String get adminBenchErrRunFailed =>
      'Unable to run benchmark for the selected scenario.';

  @override
  String adminBenchErrReportFormat(Object message) {
    return 'Benchmark report is missing or malformed. $message';
  }

  @override
  String get adminBenchErrReportTimeout =>
      'Benchmark server did not respond within 10 seconds. Try reloading.';

  @override
  String get adminBenchErrUnauthorized =>
      'Sign in with an Admin account to view benchmarks.';

  @override
  String get adminBenchErrForbidden =>
      'Current account does not have permission to view benchmarks.';

  @override
  String get adminBenchErrNotFound => 'Server does not provide benchmark data.';

  @override
  String adminBenchErrServer(Object message) {
    return 'Server failed to load benchmarks. $message';
  }

  @override
  String get adminBenchErrConnect =>
      'Unable to reach benchmark server. Check backend and API URL, then reload.';

  @override
  String get adminBenchTariffTouEvnExact =>
      'EVN LV TOU 1,620 / 2,700 / 4,212 VND/kWh';

  @override
  String get adminBenchTariffFlatExact => 'Flat 2,700 VND/kWh (assumed)';

  @override
  String adminBenchTariffFixed(Object prices) {
    return 'Fixed $prices VND/kWh';
  }

  @override
  String adminBenchTariffTouEvn(Object prices) {
    return 'EVN LV TOU $prices VND/kWh';
  }

  @override
  String adminBenchTariffTouAssumed(Object prices) {
    return 'Assumed TOU $prices VND/kWh';
  }

  @override
  String get adminBenchSourceDb => 'Source: DB (benchmark_result table)';

  @override
  String get adminBenchSourceFile => 'Source: benchmark_real.json file';

  @override
  String adminBenchSourceOther(Object source) {
    return 'Source: $source';
  }

  @override
  String get adminBenchMeasuredReal => 'Measured';

  @override
  String get adminBenchCodeVersionMissing => 'code_version not recorded';

  @override
  String adminBenchClusterItem(Object id, Object algo, Object status) {
    return 'Cluster $id · $algo · $status';
  }

  @override
  String get adminBenchRunnableBadge => 'Runnable';

  @override
  String get adminBenchNotRunnableBadge => 'Description only · not runnable';

  @override
  String get adminBenchRealDataTag => 'Real data';

  @override
  String adminBenchScenarioId(Object id) {
    return 'ID $id';
  }

  @override
  String get adminBenchNotInDb => 'Not yet in DB';

  @override
  String adminBenchSavedRuns(Object count) {
    return '$count saved runs';
  }

  @override
  String get adminBenchScenarioCardTitle => 'Scenarios';

  @override
  String get adminBenchPage20Title =>
      'Page 20 verification case (bundled snapshot)';

  @override
  String get adminBenchPage20Details =>
      'Simulated · 4 requests, report §16.5 · registers in DB after first run';

  @override
  String get adminBenchNotRunnableNote =>
      'This scenario only has a description (no AI Engine input data) so it cannot be run. Pick a scenario marked \"Runnable\".';

  @override
  String get adminBenchRepeatsLabel => 'Repeats';

  @override
  String get adminBenchAlgosFallbackNote =>
      'Could not read algorithm list from AI Engine; showing API contract defaults.';

  @override
  String get adminBenchLargeScenarioNote =>
      'Large scenarios run one algorithm at a time, one solve per cluster; this may take several minutes.';

  @override
  String get adminBenchPickAtLeastOne => 'Select at least one algorithm.';

  @override
  String get adminBenchRunningBtn => 'Running benchmark…';

  @override
  String get adminBenchRunBtn => 'Run benchmark';

  @override
  String adminBenchLatestRunTitle(Object name) {
    return 'Saved run · $name';
  }

  @override
  String adminBenchLatestRunMeta(
    Object version,
    Object seed,
    Object repeats,
    Object wait,
  ) {
    return 'code_version $version · seed $seed · $repeats repeat(s) · API wait $wait (includes network, differs from solve_ms)';
  }

  @override
  String adminBenchNotImplemented(Object list) {
    return 'Unsupported by AI Engine: $list (not saved).';
  }

  @override
  String adminBenchLatestItemSub(Object actual, Object avg) {
    return 'Actual $actual · avg solve $avg';
  }

  @override
  String adminBenchHistoryTitleAll(Object count) {
    return 'Measurements · $count runs';
  }

  @override
  String adminBenchHistoryTitleScenario(Object count, Object id) {
    return 'Measurements · $count runs · scenario $id';
  }

  @override
  String get adminBenchEyebrow => 'Admin · server measurements';

  @override
  String get adminBenchTitle => 'Algorithm benchmark';

  @override
  String get adminBenchSimLabel => 'Simulated scenarios';

  @override
  String get adminBenchLoadingBtn => 'Loading…';

  @override
  String get adminBenchRetryLoad => 'Retry loading';

  @override
  String get adminBenchEmptyData =>
      'No benchmark data yet. The server has not returned any benchmark results.';

  @override
  String get adminBenchFileSourceNote =>
      'The benchmark_result table is empty: displaying pre-measured results from benchmark_real.json. Run a scenario to save results to DB.';

  @override
  String get adminBenchShowAllScenarios => 'Show all scenarios';

  @override
  String get adminBenchColScenario => 'Scenario / requests';

  @override
  String get adminBenchColTariff => 'Tariff';

  @override
  String get adminBenchColReqAlgo => 'Requested algo';

  @override
  String get adminBenchColActualAlgo => 'Actual algo';

  @override
  String get adminBenchColOnTime => 'On-time';

  @override
  String get adminBenchColCost => 'Cost VND';

  @override
  String get adminBenchColPeak => 'Peak kW';

  @override
  String get adminBenchColCapViol => 'Cap viol.';

  @override
  String get adminBenchColStatusReason => 'Status / reason';

  @override
  String get adminBenchColProvenance => 'Label · code_version';

  @override
  String adminBenchLlfThroughput(Object milestone) {
    return '$milestone\nLLF throughput test';
  }

  @override
  String get bookingAltTitle => 'Cheaper arrival times';

  @override
  String get bookingAltSubtitle =>
      'Same station, same parking duration. Savings vs. AI recommended in your current window.';

  @override
  String bookingAltWindow(Object start, Object end) {
    return 'Arrive $start–$end';
  }

  @override
  String bookingAltTariffPrice(Object tier, Object price) {
    return '$tier $price';
  }

  @override
  String bookingAltSaving(Object amount) {
    return 'Save ~$amount';
  }

  @override
  String bookingAltSavingWithPct(Object amount, Object percent) {
    return 'Save ~$amount ($percent%)';
  }

  @override
  String get bookingAltQuoteAction => 'Quote this window';

  @override
  String get bookingAltHint =>
      'Tap a window to view a new quote; your parking time updates only if the quote succeeds.';
}
