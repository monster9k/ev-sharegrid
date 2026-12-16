import 'dart:async';
import 'dart:convert';

import 'package:ev_sharegrid/data/api.dart';
import 'package:ev_sharegrid/data/locale_controller.dart';
import 'package:ev_sharegrid/data/models.dart';
import 'package:ev_sharegrid/main.dart';
import 'package:ev_sharegrid/screens/user/booking_screen.dart';
import 'package:ev_sharegrid/screens/user/schedule_result_screen.dart';
import 'package:ev_sharegrid/screens/user/sessions_screen.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:ev_sharegrid/widgets/charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => AppFonts.enabled = false);

  group('thẻ phương án đặt lịch', () {
    testWidgets(
      'AI đề xuất đứng đầu, thẻ không khả dụng mờ và không chọn được',
      (tester) async {
        final expires = DateTime.now()
            .toUtc()
            .add(const Duration(seconds: 105))
            .toIso8601String();
        final quoteBodies = <Map<String, dynamic>>[];
        final api = ApiClient(
          client: MockClient((request) async {
            final path = request.url.path;
            if (path == '/api/v1/requests/quote') {
              quoteBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            }
            final body = switch (path) {
              '/api/v1/auth/login' => {'access_token': 'fixture'},
              '/api/v1/auth/me' => {
                'user_id': 3,
                'role': 'USER',
                'vehicles': [
                  {
                    'vehicle_id': 9,
                    'is_default': true,
                    'nickname': 'VF 5',
                    'plate_number': '43A-567.89',
                    'brand': 'VinFast',
                    'model_name': 'VF 5 Plus',
                    'connector_type': 'CCS2',
                    'battery_kwh': 37.23,
                    'max_kw': 50.0,
                    'default_soc_target': 75,
                  },
                ],
              },
              '/api/v1/stations' => {
                'data': [
                  {
                    'station_id': 10,
                    'cluster_id': 1,
                    'name': 'ShareGrid Bạch Đằng',
                    'status': 'ACTIVE',
                    'is_24h': true,
                  },
                ],
              },
              '/api/v1/stations/10' => {
                'data': {
                  'station_id': 10,
                  'is_24h': true,
                  'ports': [
                    {
                      'port_id': 1,
                      'port_code': 'P1',
                      'connector_type': 'CCS2',
                      'status': 'ACTIVE',
                    },
                  ],
                },
              },
              '/api/v1/requests/quote' => {
                'quote_id': 'q1.options-test',
                'expires_at': expires,
                'reference_cost_vnd': 53708.0,
                'options': [
                  {
                    'option_kind': 'CHARGE_NOW',
                    'available': true,
                    'charge_window_start': '2026-12-16T01:30:00+07:00',
                    'charge_window_end': '2026-12-16T02:00:00+07:00',
                    'port_code': 'P2',
                    'energy_kwh': 24.82,
                    'expected_soc': 75.0,
                    'shortfall_kwh': 0.0,
                    'energy_cost_vnd': 53708.0,
                    'service_fee_vnd': 0.0,
                    'total_vnd': 53708.0,
                    'idle_policy': {
                      'grace_minutes': 15,
                      'rate': 0.30,
                      'fee_per_block_vnd': 16112.0,
                    },
                    'slots': <Object>[],
                  },
                  {
                    'option_kind': 'AI_RECOMMENDED',
                    'available': true,
                    'charge_window_start': '2026-12-16T00:00:00+07:00',
                    'charge_window_end': '2026-12-16T00:30:00+07:00',
                    'port_code': 'P1',
                    'energy_kwh': 24.82,
                    'expected_soc': 75.0,
                    'shortfall_kwh': 0.0,
                    'energy_cost_vnd': 40208.0,
                    'service_fee_vnd': 0.0,
                    'total_vnd': 40208.0,
                    'idle_policy': {
                      'grace_minutes': 15,
                      'rate': 0.30,
                      'fee_per_block_vnd': 12062.0,
                    },
                    'slots': <Object>[],
                  },
                  {
                    'option_kind': 'EARLIEST_FINISH',
                    'available': false,
                    'unavailable_reason':
                        'Khung 17:30–18:00 đã kín trần cụm 500 kW',
                    'slots': <Object>[],
                  },
                ],
              },
              _ => {'data': <Object>[]},
            };
            return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
          }),
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 1400);
        addTearDown(tester.view.reset);
        await api.login(email: 'user@example.test', password: 'fixture');
        await tester.pumpWidget(
          EvShareGridApp(initialLocation: '/booking?stationId=10', api: api),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('view-options-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        final aiTop = tester.getTopLeft(
          find.byKey(const ValueKey('option-AI_RECOMMENDED')),
        );
        final nowTop = tester.getTopLeft(
          find.byKey(const ValueKey('option-CHARGE_NOW')),
        );
        expect(aiTop.dy, lessThan(nowTop.dy));
        expect(find.text('AI đề xuất · Rẻ nhất'), findsOneWidget);
        expect(find.text('+13.500 đ so với AI đề xuất'), findsOneWidget);
        expect(
          find.text('Khung 17:30–18:00 đã kín trần cụm 500 kW'),
          findsOneWidget,
        );
        expect(find.text('Đặt lịch này · 40.208 đ'), findsOneWidget);
        expect(find.textContaining('12.062 đ'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('option-EARLIEST_FINISH')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Đặt lịch này · 40.208 đ'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('option-CHARGE_NOW')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Đặt lịch này · 53.708 đ'), findsOneWidget);
        expect(quoteBodies, hasLength(1));

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'gộp phương án trùng thành một thẻ nhiều nhãn kèm câu giải thích cùng giá',
      (tester) async {
        final expires = DateTime.now()
            .toUtc()
            .add(const Duration(seconds: 105))
            .toIso8601String();
        const samePriceNote =
            'Khung 18:00–22:00 cùng giá Cao điểm 4.212 đ/kWh nên giờ bắt đầu không làm đổi chi phí; lịch bắt đầu ngay để xong sớm.';
        final api = ApiClient(
          client: MockClient((request) async {
            final body = switch (request.url.path) {
              '/api/v1/auth/login' => {'access_token': 'fixture'},
              '/api/v1/auth/me' => {
                'user_id': 3,
                'role': 'USER',
                'vehicles': [
                  {
                    'vehicle_id': 9,
                    'is_default': true,
                    'nickname': 'VF 5',
                    'plate_number': '43A-567.89',
                    'brand': 'VinFast',
                    'model_name': 'VF 5 Plus',
                    'connector_type': 'CCS2',
                    'battery_kwh': 37.23,
                    'max_kw': 50.0,
                    'default_soc_target': 95,
                  },
                ],
              },
              '/api/v1/stations' => {
                'data': [
                  {
                    'station_id': 10,
                    'cluster_id': 1,
                    'name': 'BĐX TN Văn Lê Ngọc Nhi',
                    'status': 'ACTIVE',
                    'is_24h': true,
                  },
                ],
              },
              '/api/v1/stations/10' => {
                'data': {
                  'station_id': 10,
                  'is_24h': true,
                  'ports': [
                    {
                      'port_id': 1,
                      'port_code': 'P1',
                      'connector_type': 'CCS2',
                      'status': 'ACTIVE',
                    },
                  ],
                },
              },
              '/api/v1/requests/quote' => {
                'quote_id': 'q1.merged-test',
                'expires_at': expires,
                'reference_cost_vnd': 130677.0,
                'same_price_note': samePriceNote,
                'options': [
                  {
                    'option_kind': 'AI_RECOMMENDED',
                    'available': true,
                    'charge_window_start': '2026-12-16T18:00:00+07:00',
                    'charge_window_end': '2026-12-16T18:45:00+07:00',
                    'port_code': 'P1',
                    'energy_kwh': 31.02,
                    'expected_soc': 95.0,
                    'shortfall_kwh': 0.0,
                    'energy_cost_vnd': 130677.0,
                    'service_fee_vnd': 10000.0,
                    'total_vnd': 140677.0,
                    'also_matches': ['CHARGE_NOW', 'EARLIEST_FINISH'],
                    'duplicate_of': null,
                    'idle_policy': {
                      'grace_minutes': 15,
                      'rate': 0.30,
                      'fee_per_block_vnd': 42203.0,
                    },
                    'slots': <Object>[],
                  },
                  {
                    'option_kind': 'CHARGE_NOW',
                    'available': true,
                    'charge_window_start': '2026-12-16T18:00:00+07:00',
                    'charge_window_end': '2026-12-16T18:45:00+07:00',
                    'port_code': 'P1',
                    'energy_kwh': 31.02,
                    'expected_soc': 95.0,
                    'shortfall_kwh': 0.0,
                    'energy_cost_vnd': 130677.0,
                    'service_fee_vnd': 10000.0,
                    'total_vnd': 140677.0,
                    'also_matches': <String>[],
                    'duplicate_of': 'AI_RECOMMENDED',
                    'slots': <Object>[],
                  },
                  {
                    'option_kind': 'EARLIEST_FINISH',
                    'available': true,
                    'charge_window_start': '2026-12-16T18:00:00+07:00',
                    'charge_window_end': '2026-12-16T18:45:00+07:00',
                    'port_code': 'P1',
                    'energy_kwh': 31.02,
                    'expected_soc': 95.0,
                    'shortfall_kwh': 0.0,
                    'energy_cost_vnd': 130677.0,
                    'service_fee_vnd': 10000.0,
                    'total_vnd': 140677.0,
                    'also_matches': <String>[],
                    'duplicate_of': 'AI_RECOMMENDED',
                    'slots': <Object>[],
                  },
                ],
              },
              _ => {'data': <Object>[]},
            };
            return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
          }),
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 1400);
        addTearDown(tester.view.reset);
        await api.login(email: 'user@example.test', password: 'fixture');
        await tester.pumpWidget(
          EvShareGridApp(initialLocation: '/booking?stationId=10', api: api),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('view-options-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.byType(ScheduleOptionCard), findsOneWidget);
        expect(
          find.byKey(const ValueKey('option-AI_RECOMMENDED')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('option-CHARGE_NOW')), findsNothing);
        expect(
          find.byKey(const ValueKey('option-EARLIEST_FINISH')),
          findsNothing,
        );
        expect(
          find.text('AI đề xuất · Sạc ngay · Xong sớm nhất'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('same-price-note')), findsOneWidget);
        expect(find.text(samePriceNote), findsOneWidget);
        expect(
          find.byKey(const ValueKey('cheaper-alternatives-card')),
          findsNothing,
        );
        expect(find.text('Đặt lịch này · 140.677 đ'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'hiện thẻ gợi ý giờ khác rẻ hơn, bấm vào báo giá lại với giờ mới và đặt được lịch',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final expires = DateTime.now()
            .toUtc()
            .add(const Duration(seconds: 105))
            .toIso8601String();
        final quoteBodies = <Map<String, dynamic>>[];
        final submitBodies = <Map<String, dynamic>>[];
        var quoteCalls = 0;

        final api = ApiClient(
          client: MockClient((request) async {
            final path = request.url.path;
            if (path == '/api/v1/requests/quote') {
              quoteCalls += 1;
              quoteBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
              if (quoteCalls == 1) {
                return http.Response.bytes(
                  utf8.encode(
                    jsonEncode({
                      'quote_id': 'q1.peak-test',
                      'expires_at': expires,
                      'reference_cost_vnd': 130677.0,
                      'same_price_note':
                          'Khung 18:00–22:00 cùng giá Cao điểm 4.212 đ/kWh nên giờ bắt đầu không làm đổi chi phí; lịch bắt đầu ngay để xong sớm.',
                      'alternatives': [
                        {
                          'arrival_time': '2026-12-16T22:30:00+07:00',
                          'departure_time': '2026-12-17T02:30:00+07:00',
                          'charge_window_start': '2026-12-17T00:00:00+07:00',
                          'charge_window_end': '2026-12-17T00:45:00+07:00',
                          'port_id': 1,
                          'port_code': 'P1',
                          'energy_kwh': 31.02,
                          'energy_cost_vnd': 50252.0,
                          'service_fee_vnd': 10000.0,
                          'total_vnd': 60252.0,
                          'saving_vnd': 80425.0,
                          'saving_ratio': 0.6154,
                          'tariff_tier': 'OFF_PEAK',
                          'unit_price_vnd': 1620.0,
                          'tariff_summary': 'Thấp điểm 1.620 đ/kWh',
                        },
                        {
                          'arrival_time': '2026-12-17T06:00:00+07:00',
                          'departure_time': '2026-12-17T10:00:00+07:00',
                          'charge_window_start': '2026-12-17T06:00:00+07:00',
                          'charge_window_end': '2026-12-17T06:45:00+07:00',
                          'port_id': 1,
                          'port_code': 'P1',
                          'energy_kwh': 31.02,
                          'energy_cost_vnd': 83754.0,
                          'service_fee_vnd': 10000.0,
                          'total_vnd': 93754.0,
                          'saving_vnd': 46923.0,
                          'saving_ratio': 0.3591,
                          'tariff_tier': 'NORMAL',
                          'unit_price_vnd': 2700.0,
                          'tariff_summary': 'Bình thường 2.700 đ/kWh',
                        },
                      ],
                      'options': [
                        {
                          'option_kind': 'AI_RECOMMENDED',
                          'available': true,
                          'charge_window_start': '2026-12-16T18:00:00+07:00',
                          'charge_window_end': '2026-12-16T18:45:00+07:00',
                          'port_code': 'P1',
                          'energy_kwh': 31.02,
                          'expected_soc': 95.0,
                          'shortfall_kwh': 0.0,
                          'energy_cost_vnd': 130677.0,
                          'service_fee_vnd': 10000.0,
                          'total_vnd': 140677.0,
                          'also_matches': ['CHARGE_NOW', 'EARLIEST_FINISH'],
                          'duplicate_of': null,
                          'idle_policy': {
                            'grace_minutes': 15,
                            'rate': 0.30,
                            'fee_per_block_vnd': 42203.0,
                          },
                          'slots': <Object>[],
                        },
                      ],
                    }),
                  ),
                  200,
                );
              }
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode({
                    'quote_id': 'q2.offpeak-test',
                    'expires_at': expires,
                    'reference_cost_vnd': 83754.0,
                    'same_price_note': null,
                    'alternatives': <Object>[],
                    'options': [
                      {
                        'option_kind': 'AI_RECOMMENDED',
                        'available': true,
                        'charge_window_start': '2026-12-17T00:00:00+07:00',
                        'charge_window_end': '2026-12-17T00:45:00+07:00',
                        'port_code': 'P1',
                        'energy_kwh': 31.02,
                        'expected_soc': 95.0,
                        'shortfall_kwh': 0.0,
                        'energy_cost_vnd': 50252.0,
                        'service_fee_vnd': 10000.0,
                        'total_vnd': 60252.0,
                        'also_matches': <String>[],
                        'duplicate_of': null,
                        'idle_policy': {
                          'grace_minutes': 15,
                          'rate': 0.30,
                          'fee_per_block_vnd': 18076.0,
                        },
                        'slots': <Object>[],
                      },
                    ],
                  }),
                ),
                200,
              );
            }
            if (path == '/api/v1/requests' && request.method == 'POST') {
              submitBodies.add(
                jsonDecode(request.body) as Map<String, dynamic>,
              );
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode({
                    'request_id': 77,
                    'job_id': 88,
                    'status': 'QUEUED',
                  }),
                ),
                202,
              );
            }
            if (path == '/api/v1/optimization/jobs/88') {
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode({
                    'job_id': 88,
                    'status': 'RUNNING',
                    'request_id': 77,
                  }),
                ),
                200,
              );
            }
            final body = switch (path) {
              '/api/v1/auth/login' => {'access_token': 'fixture'},
              '/api/v1/auth/me' => {
                'user_id': 3,
                'role': 'USER',
                'vehicles': [
                  {
                    'vehicle_id': 9,
                    'is_default': true,
                    'nickname': 'VF 5',
                    'plate_number': '43A-567.89',
                    'brand': 'VinFast',
                    'model_name': 'VF 5 Plus',
                    'connector_type': 'CCS2',
                    'battery_kwh': 37.23,
                    'max_kw': 50.0,
                    'default_soc_target': 95,
                  },
                ],
              },
              '/api/v1/stations' => {
                'data': [
                  {
                    'station_id': 10,
                    'cluster_id': 1,
                    'name': 'BĐX TN Văn Lê Ngọc Nhi',
                    'status': 'ACTIVE',
                    'is_24h': true,
                  },
                ],
              },
              '/api/v1/stations/10' => {
                'data': {
                  'station_id': 10,
                  'is_24h': true,
                  'ports': [
                    {
                      'port_id': 1,
                      'port_code': 'P1',
                      'connector_type': 'CCS2',
                      'status': 'ACTIVE',
                    },
                  ],
                },
              },
              _ => {'data': <Object>[]},
            };
            return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
          }),
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 1600);
        addTearDown(tester.view.reset);
        await api.login(email: 'user@example.test', password: 'fixture');
        await tester.pumpWidget(
          EvShareGridApp(initialLocation: '/booking?stationId=10', api: api),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('view-options-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(
          find.byKey(const ValueKey('cheaper-alternatives-card')),
          findsOneWidget,
        );
        expect(find.text('Gợi ý giờ khác rẻ hơn'), findsOneWidget);
        expect(
          find.textContaining('so với AI đề xuất trong khoảng đỗ hiện tại'),
          findsOneWidget,
        );
        expect(find.text('Đến 22:30–02:30'), findsOneWidget);
        expect(find.text('Tiết kiệm khoảng 80.425 đ (62%)'), findsOneWidget);
        expect(find.text('Đặt lịch này · 140.677 đ'), findsOneWidget);
        expect(quoteBodies, hasLength(1));

        final alt0 = find.byKey(const ValueKey('cheaper-alt-0'));
        await tester.ensureVisible(alt0);
        await tester.tap(alt0);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(quoteBodies, hasLength(2));
        expect(quoteBodies[1]['arrival_time'], '2026-12-16T22:30:00+07:00');
        expect(quoteBodies[1]['departure_time'], '2026-12-17T02:30:00+07:00');
        expect(
          find.byKey(const ValueKey('cheaper-alternatives-card')),
          findsNothing,
        );
        expect(find.textContaining('Đỗ 22:30–02:30'), findsOneWidget);
        expect(find.text('Đặt lịch này · 60.252 đ'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('book-selected-option-btn')),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(submitBodies, hasLength(1));
        expect(submitBodies[0]['quote_id'], 'q2.offpeak-test');
        expect(submitBodies[0]['arrival_time'], '2026-12-16T22:30:00+07:00');
        expect(submitBodies[0]['departure_time'], '2026-12-17T02:30:00+07:00');
        expect(submitBodies[0]['option_kind'], 'AI_RECOMMENDED');

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'báo giá lại theo gợi ý bị lỗi giữ nguyên giờ cũ và hỗ trợ tiếng Anh',
      (tester) async {
        SharedPreferences.setMockInitialValues({'app_locale': 'en'});
        addTearDown(
          () =>
              appLocaleController.setLocaleSync(LocaleController.defaultLocale),
        );
        final expires = DateTime.now()
            .toUtc()
            .add(const Duration(seconds: 105))
            .toIso8601String();
        var quoteCalls = 0;

        final api = ApiClient(
          client: MockClient((request) async {
            final path = request.url.path;
            if (path == '/api/v1/requests/quote') {
              quoteCalls += 1;
              if (quoteCalls == 2) {
                return http.Response.bytes(
                  utf8.encode(
                    jsonEncode({
                      'detail': {
                        'code': 'VEHICLE_REQUEST_OVERLAP',
                        'message':
                            'Xe này đã có yêu cầu sạc trùng khung giờ. Hãy sửa hoặc hủy yêu cầu cũ.',
                        'details': {'conflicting_request_id': 42},
                      },
                    }),
                  ),
                  409,
                );
              }
              return http.Response.bytes(
                utf8.encode(
                  jsonEncode({
                    'quote_id': 'q1.en-test',
                    'expires_at': expires,
                    'reference_cost_vnd': 130677.0,
                    'alternatives': [
                      {
                        'arrival_time': '2026-12-16T22:30:00+07:00',
                        'departure_time': '2026-12-17T02:30:00+07:00',
                        'charge_window_start': '2026-12-17T00:00:00+07:00',
                        'charge_window_end': '2026-12-17T00:45:00+07:00',
                        'port_id': 1,
                        'port_code': 'P1',
                        'energy_kwh': 31.02,
                        'energy_cost_vnd': 50252.0,
                        'service_fee_vnd': 10000.0,
                        'total_vnd': 60252.0,
                        'saving_vnd': 80425.0,
                        'saving_ratio': 0.6154,
                        'tariff_tier': 'OFF_PEAK',
                        'unit_price_vnd': 1620.0,
                        'tariff_summary': 'Thấp điểm 1.620 đ/kWh',
                      },
                    ],
                    'options': [
                      {
                        'option_kind': 'AI_RECOMMENDED',
                        'available': true,
                        'charge_window_start': '2026-12-16T18:00:00+07:00',
                        'charge_window_end': '2026-12-16T18:45:00+07:00',
                        'port_code': 'P1',
                        'energy_kwh': 31.02,
                        'expected_soc': 95.0,
                        'shortfall_kwh': 0.0,
                        'energy_cost_vnd': 130677.0,
                        'service_fee_vnd': 10000.0,
                        'total_vnd': 140677.0,
                        'also_matches': <String>[],
                        'duplicate_of': null,
                        'idle_policy': {
                          'grace_minutes': 15,
                          'rate': 0.30,
                          'fee_per_block_vnd': 42203.0,
                        },
                        'slots': <Object>[],
                      },
                    ],
                  }),
                ),
                200,
              );
            }
            final body = switch (path) {
              '/api/v1/auth/login' => {'access_token': 'fixture'},
              '/api/v1/auth/me' => {
                'user_id': 3,
                'role': 'USER',
                'vehicles': [
                  {
                    'vehicle_id': 9,
                    'is_default': true,
                    'nickname': 'VF 5',
                    'plate_number': '43A-567.89',
                    'brand': 'VinFast',
                    'model_name': 'VF 5 Plus',
                    'connector_type': 'CCS2',
                    'battery_kwh': 37.23,
                    'max_kw': 50.0,
                    'default_soc_target': 95,
                  },
                ],
              },
              '/api/v1/stations' => {
                'data': [
                  {
                    'station_id': 10,
                    'cluster_id': 1,
                    'name': 'ShareGrid Bach Dang',
                    'status': 'ACTIVE',
                    'is_24h': true,
                  },
                ],
              },
              '/api/v1/stations/10' => {
                'data': {
                  'station_id': 10,
                  'is_24h': true,
                  'ports': [
                    {
                      'port_id': 1,
                      'port_code': 'P1',
                      'connector_type': 'CCS2',
                      'status': 'ACTIVE',
                    },
                  ],
                },
              },
              _ => {'data': <Object>[]},
            };
            return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
          }),
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 1600);
        addTearDown(tester.view.reset);
        await api.login(email: 'user@example.test', password: 'fixture');
        await tester.pumpWidget(
          EvShareGridApp(initialLocation: '/booking?stationId=10', api: api),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('view-options-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Cheaper arrival times'), findsOneWidget);
        expect(
          find.textContaining('vs. AI recommended in your current window'),
          findsOneWidget,
        );
        expect(find.text('Arrive 22:30–02:30'), findsOneWidget);
        expect(find.textContaining('Off-peak 1,620 VND/kWh'), findsOneWidget);
        expect(find.text('Save ~80,425 VND (62%)'), findsOneWidget);
        expect(find.text('Quote this window'), findsOneWidget);

        final alt0 = find.byKey(const ValueKey('cheaper-alt-0'));
        await tester.ensureVisible(alt0);
        await tester.tap(alt0);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.textContaining('trùng khung giờ'), findsOneWidget);
        expect(
          find.byKey(const Key('open-conflicting-request')),
          findsOneWidget,
        );
        expect(find.text('Book this schedule · 140,677 VND'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  });

  group('bảng chi phí & tổng thanh toán', () {
    testWidgets('tổng bằng tổng khung giá + phí dịch vụ + phí chiếm cổng', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ScheduleCostCard(
                priceBreakdown: const [
                  {
                    'from': '00:00',
                    'to': '00:30',
                    'tariff_tier': 'OFF_PEAK',
                    'unit_price_vnd': 1620,
                    'energy_kwh': 20.0,
                    'cost_vnd': 32400,
                  },
                  {
                    'from': '06:00',
                    'to': '06:15',
                    'tariff_tier': 'NORMAL',
                    'unit_price_vnd': 2700,
                    'energy_kwh': 2.89,
                    'cost_vnd': 7808,
                  },
                ],
                slots: const [],
                serviceFeeVnd: 5000,
                idleFeeVnd: 24125,
                totalVnd: 69333,
                savingsVnd: 13500,
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('00:00–00:30 · Thấp điểm'), findsOneWidget);
      expect(find.textContaining('06:00–06:15 · Bình thường'), findsOneWidget);
      expect(find.text('Phí dịch vụ'), findsOneWidget);
      expect(find.text('5.000 đ'), findsOneWidget);
      expect(find.text('Phí chiếm cổng'), findsOneWidget);
      expect(find.text('24.125 đ'), findsOneWidget);
      expect(find.text('Tổng thanh toán'), findsOneWidget);
      expect(find.text('69.333 đ'), findsOneWidget);
      expect(find.text('Tiết kiệm 13.500 đ so với Sạc ngay'), findsOneWidget);
    });
  });

  group('biểu đồ SlotScheduleChart', () {
    testWidgets('mốc giờ đầy đủ, không lặp lỗi 0h và có chú thích vùng đệm', (
      tester,
    ) async {
      final ticks = SlotScheduleChart.computeHourTicks(0.0, 3.75);
      expect(ticks.map(formatAxisHour).toList(), [
        '00:00',
        '01:00',
        '02:00',
        '03:00',
      ]);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: SlotScheduleChart(
                slots: [ScheduleSlot(0.0, 49.64), ScheduleSlot(0.25, 49.64)],
                from: 0.0,
                to: 3.75,
                maxKw: 50.0,
                tariffBands: [TariffWindow(0.0, 0.5, TariffBand.offPeak, 1620)],
                graceStartHour: 0.5,
                graceEndHour: 0.75,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Thấp điểm'), findsOneWidget);
      expect(find.text('Thời gian rời cổng miễn phí'), findsOneWidget);
      expect(find.byType(SlotScheduleChart), findsOneWidget);
    });
  });

  group('thẻ chính ScheduleHeroCard', () {
    testWidgets('hiện thứ ngày, 3 mốc giờ và nhãn cố định khi đã xác nhận', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: ScheduleHeroCard(
              status: 'CONFIRMED',
              windowLocked: true,
              optionKind: 'AI_RECOMMENDED',
              chargeStart: DateTime.parse('2026-12-16T00:00:00+07:00'),
              chargeEnd: DateTime.parse('2026-12-16T00:30:00+07:00'),
              arrivalTime: DateTime.parse('2026-12-16T00:00:00+07:00'),
              departureTime: DateTime.parse('2026-12-16T03:45:00+07:00'),
              stationName: 'ShareGrid Bạch Đằng',
              portCode: 'P1',
            ),
          ),
        ),
      );

      expect(find.text('Đã xác nhận · Giờ đã cố định'), findsOneWidget);
      expect(find.text('AI đề xuất'), findsOneWidget);
      expect(find.text('00:00 → 00:30'), findsOneWidget);
      expect(
        find.text('Thứ Tư 16/12 · ShareGrid Bạch Đằng · Cổng P1'),
        findsOneWidget,
      );
      expect(find.text('Cắm xe 00:00'), findsOneWidget);
      expect(find.text('Sạc xong 00:30'), findsOneWidget);
      expect(find.text('Rời trạm 03:45'), findsOneWidget);
    });
  });

  group('đồng hồ rời cổng & thông báo khẩn', () {
    testWidgets('đếm ngược miễn phí rồi chuyển đỏ khi tính phí chiếm cổng', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: IdleExitBanner(
              graceRemainingSeconds: 750,
              isChargingIdleFee: false,
              feePerBlockVnd: 12062,
              idleFeeVnd: 0,
            ),
          ),
        ),
      );

      expect(find.text('Còn 12:30 để rời cổng miễn phí'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Còn 12:28 để rời cổng miễn phí'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: IdleExitBanner(
              graceRemainingSeconds: 0,
              isChargingIdleFee: true,
              feePerBlockVnd: 12062,
              idleFeeVnd: 24125,
            ),
          ),
        ),
      );

      expect(
        find.text(
          'Đang tính phí chiếm cổng: 12.062 đ / 15 phút · đã tính 24.125 đ',
        ),
        findsOneWidget,
      );
    });

    testWidgets('thông báo khẩn có nút Chọn phương án mới mở bước 2', (
      tester,
    ) async {
      final expires = DateTime.now()
          .toUtc()
          .add(const Duration(minutes: 2))
          .toIso8601String();
      final api = ApiClient(
        baseUrl: 'https://api.example.test',
        client: MockClient.streaming((request, _) async {
          final path = request.url.path;
          if (path == '/api/v1/notifications/stream') {
            return http.StreamedResponse(
              StreamController<List<int>>().stream,
              200,
            );
          }
          final body = switch (path) {
            '/api/v1/auth/login' => {'access_token': 'fixture'},
            '/api/v1/auth/me' => {
              'user_id': 3,
              'role': 'USER',
              'vehicles': [
                {
                  'vehicle_id': 9,
                  'is_default': true,
                  'connector_type': 'CCS2',
                  'battery_kwh': 37.23,
                  'max_kw': 50.0,
                },
              ],
            },
            '/api/v1/stations' => {
              'data': [
                {
                  'station_id': 10,
                  'cluster_id': 1,
                  'name': 'ShareGrid Bạch Đằng',
                  'status': 'ACTIVE',
                },
              ],
            },
            '/api/v1/stations/10' => {
              'data': {'station_id': 10, 'is_24h': true, 'ports': <Object>[]},
            },
            '/api/v1/notifications' => {
              'count': 1,
              'notifications': [
                {
                  'notif_id': 91,
                  'request_id': 41,
                  'type': 'PORT_OCCUPIED_OPTIONS',
                  'title': 'Khẩn: cổng đang bị chiếm, chọn phương án mới',
                  'body':
                      'Cổng P1 chưa trống. Giờ cũ không tự dời, vui lòng chọn phương án khác.',
                  'created_at': '2026-12-16T00:50:00+07:00',
                  'read_at': null,
                  'payload': {
                    'kind': 'PORT_OCCUPIED_OPTIONS',
                    'station_id': 10,
                    'arrival_time': '2026-12-16T01:00:00+07:00',
                    'departure_time': '2026-12-16T04:00:00+07:00',
                    'quote_id': 'q1.urgent',
                    'expires_at': expires,
                    'options': [
                      {
                        'option_kind': 'AI_RECOMMENDED',
                        'available': true,
                        'charge_window_start': '2026-12-16T01:30:00+07:00',
                        'charge_window_end': '2026-12-16T02:00:00+07:00',
                        'port_code': 'P2',
                        'energy_kwh': 20.0,
                        'expected_soc': 75.0,
                        'shortfall_kwh': 0.0,
                        'total_vnd': 32400.0,
                        'slots': <Object>[],
                      },
                    ],
                  },
                },
              ],
            },
            _ => {'data': <Object>[]},
          };
          return http.StreamedResponse(
            Stream.value(utf8.encode(jsonEncode(body))),
            200,
          );
        }),
      );

      await tester.runAsync(
        () => api.login(email: 'user@example.test', password: 'fixture'),
      );
      await tester.pumpWidget(
        EvShareGridApp(initialLocation: '/notifications', api: api),
      );
      await tester.pumpAndSettle();

      expect(find.text('Khẩn · Cần chọn lịch mới'), findsOneWidget);
      expect(find.text('Chọn phương án mới'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('choose-new-option-41')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(BookingScreen), findsOneWidget);
      expect(find.text('Chọn lịch sạc'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
