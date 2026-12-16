import 'dart:convert';
import 'dart:io';

import 'package:ev_sharegrid/data/api.dart';
import 'package:ev_sharegrid/data/charging_time.dart';
import 'package:ev_sharegrid/data/locale_controller.dart';
import 'package:ev_sharegrid/main.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ApiClient> _signedInApi([String role = 'USER']) async {
  final api = ApiClient(
    client: MockClient((request) async {
      final body = switch (request.url.path) {
        '/api/v1/auth/login' => {'access_token': 'locale-test-token'},
        '/api/v1/auth/me' => {
          'user_id': 7,
          'role': role,
          'full_name': 'Nguyen Van A',
          'email': 'tester@example.test',
          'phone': '0901234567',
          'vehicles': [
            {
              'vehicle_id': 1,
              'model_id': 1,
              'plate_number': '43A-000.01',
              'nickname': 'Xe 1',
              'is_default': true,
              'brand': 'VinFast',
              'model_name': 'VF 5 Plus',
              'connector_type': 'CCS2',
              'battery_kwh': 37.23,
              'max_kw': 50,
            },
          ],
        },
        _ => {'data': []},
      };
      return http.Response(jsonEncode(body), 200);
    }),
  );
  await api.login(email: 'tester@example.test', password: 'test-fixture');
  return api;
}

void main() {
  setUpAll(() => AppFonts.enabled = false);

  tearDown(() {
    appLocaleController.setLocaleSync(LocaleController.defaultLocale);
  });

  testWidgets('đổi sang English ở màn Hồ sơ cập nhật ngay và lưu lựa chọn', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 960);
    addTearDown(tester.view.reset);

    final api = await _signedInApi('USER');
    await tester.pumpWidget(
      EvShareGridApp(initialLocation: '/profile', api: api),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tài khoản'), findsOneWidget);
    expect(find.text('Quản lý xe'), findsOneWidget);
    expect(find.text('Đăng xuất'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lang-option-en')));
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Manage vehicles'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(LocaleController.storageKey), 'en');
  });

  testWidgets('mở lại app giữ nguyên ngôn ngữ đã lưu trong SharedPreferences', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 960);
    addTearDown(tester.view.reset);

    final api = await _signedInApi('USER');
    await tester.pumpWidget(
      EvShareGridApp(initialLocation: '/profile', api: api),
    );
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Manage vehicles'), findsOneWidget);
    expect(find.text('Tài khoản'), findsNothing);
  });

  testWidgets('mặc định dùng tiếng Việt khi chưa có khóa app_locale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    appLocaleController.setLocaleSync(const Locale('en'));
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 960);
    addTearDown(tester.view.reset);

    final api = await _signedInApi('USER');
    await tester.pumpWidget(
      EvShareGridApp(initialLocation: '/profile', api: api),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tài khoản'), findsOneWidget);
    expect(find.text('Quản lý xe'), findsOneWidget);
  });

  testWidgets('nút VI | EN hoạt động trên màn Đăng nhập và Onboarding', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 900);
    addTearDown(tester.view.reset);

    final guest = ApiClient(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    await tester.pumpWidget(
      EvShareGridApp(initialLocation: '/login', api: guest),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Đăng ký'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lang-pill-en')));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Sign up'), findsOneWidget);

    final onboardingGuest = ApiClient(
      client: MockClient((_) async => http.Response('{}', 401)),
    );
    await tester.pumpWidget(
      EvShareGridApp(
        key: const ValueKey('onboarding-app'),
        initialLocation: '/',
        api: onboardingGuest,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('nút VI | EN trên WebShell đổi ngôn ngữ cổng HOST và ADMIN', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 900);
    addTearDown(tester.view.reset);

    final hostApi = await _signedInApi('HOST');
    await tester.pumpWidget(
      EvShareGridApp(
        key: const ValueKey('host-app'),
        initialLocation: '/host/stations',
        api: hostApi,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trạm của tôi'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('lang-pill-en')));
    await tester.pumpAndSettle();

    expect(find.text('My stations'), findsWidgets);
    expect(find.text('Register new station'), findsOneWidget);

    final adminApi = await _signedInApi('ADMIN');
    await tester.pumpWidget(
      EvShareGridApp(
        key: const ValueKey('admin-app'),
        initialLocation: '/admin/clusters',
        api: adminApi,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clusters'), findsWidgets);
    expect(find.text('Create cluster'), findsOneWidget);
  });

  test(
    'app_en.arb đủ mọi khóa của app_vi.arb và không còn chuỗi chưa dịch',
    () {
      final viMap =
          jsonDecode(File('lib/l10n/app_vi.arb').readAsStringSync())
              as Map<String, dynamic>;
      final enMap =
          jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
              as Map<String, dynamic>;

      final viKeys = viMap.keys.where((k) => !k.startsWith('@')).toSet();
      final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();

      expect(viKeys, isNotEmpty);
      expect(viKeys.difference(enKeys), isEmpty);
      expect(enKeys.difference(viKeys), isEmpty);
      for (final key in enKeys) {
        expect(enMap[key].toString().trim(), isNotEmpty);
      }

      final untranslatedFile = File('build/l10n_chua_dich.txt');
      if (untranslatedFile.existsSync()) {
        final raw = untranslatedFile.readAsStringSync().trim();
        if (raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          final nonEmpty = {
            for (final entry in decoded.entries)
              if (entry.value is List && (entry.value as List).isNotEmpty)
                entry.key: entry.value,
          };
          expect(nonEmpty, isEmpty);
        }
      }
    },
  );

  test('định dạng tiền tệ, số thập phân, ngày và giờ theo locale vi và en', () {
    const vi = Locale('vi');
    const en = Locale('en');

    expect(formatVnd(140677, locale: vi), '140.677 đ');
    expect(formatVnd(140677, locale: en), '140,677 VND');
    expect(formatVndPerKwh(4212, locale: vi), '4.212 đ/kWh');
    expect(formatVndPerKwh(4212, locale: en), '4,212 VND/kWh');
    expect(vnNum(31.02, locale: vi), '31,02');
    expect(vnNum(31.02, locale: en), '31.02');

    final morningIso = DateTime.parse('2026-12-16T02:00:00Z');
    final morningVn = DateTime.parse('2026-12-16T09:00:00+07:00');
    expect(formatVietnamTime(morningIso), '09:00');
    expect(formatVietnamTime(morningVn), '09:00');

    final wednesday = DateTime.parse('2026-12-16T18:00:00+07:00');
    expect(formatVietnamWeekdayDate(wednesday, locale: vi), 'Thứ Tư 16/12');
    expect(formatVietnamWeekdayDate(wednesday, locale: en), 'Wed 16 Dec');
  });
}
