import 'dart:convert';

import 'package:ev_sharegrid/data/api.dart';
import 'package:ev_sharegrid/data/charging_time.dart';
import 'package:ev_sharegrid/data/labels.dart';
import 'package:ev_sharegrid/main.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

Future<void> _pumpApp(
  WidgetTester tester,
  ApiClient client,
  String location, {
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await client.login(email: 'u@example.test', password: 'fixture');
  await tester.pumpWidget(
    EvShareGridApp(initialLocation: location, api: client),
  );
  await tester.pumpAndSettle();
}

ApiClient _client(
  String role,
  http.Response? Function(http.Request request) reply,
) => ApiClient(
  client: MockClient((request) async {
    final path = request.url.path;
    if (path == '/api/v1/auth/login') {
      return _json({'access_token': 'fixture'});
    }
    if (path == '/api/v1/auth/me') {
      return _json({'user_id': 3, 'role': role});
    }
    return reply(request) ?? _json({'data': <Object>[]});
  }),
);

void main() {
  setUpAll(() => AppFonts.enabled = false);

  group('định dạng số vi-VN', () {
    test('vnDec nhóm hàng nghìn và dùng dấu phẩy thập phân', () {
      expect(vnDec(2871, 1), '2.871,0');
      expect(vnDec(1234567.891, 2), '1.234.567,89');
      expect(vnDec(-1620.5, 1), '-1.620,5');
      expect(vnDec(-0.01, 1), '0,0');
    });

    test('vnNum bỏ số 0 thừa và nhận chuỗi số của backend', () {
      expect(vnNum(2871.0), '2.871');
      expect(vnNum(18.64), '18,64');
      expect(vnNum('0.50'), '0,5');
      expect(vnNum(8558696.163600001), '8.558.696,16');
      expect(vnNum(null), '—');
      expect(vnNum('abc'), '—');
      expect(formatVnd('55845.4'), '55.845 đ');
    });
  });

  group('nhãn tiếng Việt dùng chung', () {
    test('mã trạng thái, kiểu cổng, loại ngày, khung giá, mô hình', () {
      expect(requestStatusLabel('NO_SHOW'), 'Không đến');
      expect(requestStatusLabel('scheduled'), 'Đã xếp lịch');
      expect(requestStatusLabel(null), '—');
      expect(portStatusLabel('ACTIVE'), 'Hoạt động');
      expect(stationStatusLabel('LOCKED'), 'Bị khóa');
      expect(controlTypeLabel('CONTINUOUS'), 'Điều chỉnh liên tục');
      expect(controlTypeLabel('ON_OFF_SWITCH'), 'Bật/tắt');
      expect(dayTypeLabel('MON_SAT'), 'Thứ 2 – Thứ 7');
      expect(tariffBandLabel('OFF_PEAK'), 'Thấp điểm');
      expect(forecastModelLabel('BEST'), 'Tốt nhất đã huấn luyện');
      expect(clusterStatusLabel('ACTIVE'), 'Đang hoạt động');
      expect(requestRef(11), 'Yêu cầu #11');
      expect(sessionRef(1), 'Phiên sạc #1');
    });
  });

  group('câu lỗi cho người dùng', () {
    test('không lộ mã HTTP; giữ message tiếng Việt của hợp đồng lỗi', () {
      const contract = ApiException(
        422,
        'Trần công suất cụm phải lớn hơn 0.',
        code: 'VALIDATION_ERROR',
      );
      expect(contract.userMessage, 'Trần công suất cụm phải lớn hơn 0.');
      for (final status in [401, 403, 404, 409, 422, 429, 500, 503]) {
        final message = ApiException(status, 'Not Found').userMessage;
        expect(message, isNot(contains('HTTP')));
        expect(message, isNot(contains('Not Found')));
      }
      expect(
        const ApiException(
          503,
          'AI Engine is unavailable',
          code: 'AI_UNAVAILABLE',
        ).userMessage,
        'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.',
      );
      expect(
        describeError(const FormatException('bad json')),
        'Không thể kết nối máy chủ. Vui lòng thử lại.',
      );
    });

    testWidgets('lỗi 422 của backend hiện câu Việt, không có "(HTTP 422)"', (
      tester,
    ) async {
      final client = _client(
        'ADMIN',
        (request) => request.url.path == '/api/v1/admin/clusters'
            ? _json({
                'data': [
                  {
                    'cluster_id': 1,
                    'name': 'Hải Châu',
                    'status': 'ACTIVE',
                    'grid_limit_kw': 500,
                  },
                ],
              })
            : null,
      );
      await _pumpApp(
        tester,
        client,
        '/admin/clusters',
        size: const Size(1280, 900),
      );
      expect(find.textContaining('Đang hoạt động · Trần cụm 500 kW'), findsOne);
      expect(find.textContaining('ACTIVE'), findsNothing);
    });
  });

  group('T11: hộp thoại quản trị tự kiểm tra ô số', () {
    for (final size in const [Size(1280, 900), Size(600, 900)]) {
      testWidgets('trần cụm âm bị chặn ngay trong hộp thoại (${size.width})', (
        tester,
      ) async {
        final writes = <String>[];
        final client = _client('ADMIN', (request) {
          if (request.method != 'GET') writes.add(request.url.path);
          return request.url.path == '/api/v1/admin/clusters'
              ? _json({
                  'data': [
                    {
                      'cluster_id': 1,
                      'name': 'Hải Châu',
                      'status': 'ACTIVE',
                      'grid_limit_kw': 500,
                    },
                  ],
                })
              : null;
        });
        await _pumpApp(tester, client, '/admin/clusters', size: size);
        await tester.tap(find.text('Chỉnh công suất'));
        await tester.pumpAndSettle();
        final field = find.widgetWithText(
          TextFormField,
          'Trần công suất cụm (kW)',
        );
        await tester.enterText(field, '-5');
        await tester.tap(find.text('Gửi'));
        await tester.pumpAndSettle();

        expect(find.text('Trần công suất cụm phải lớn hơn 0.'), findsOne);
        expect(find.byType(AlertDialog), findsOne);
        expect(writes, isEmpty);

        await tester.enterText(field, 'abc');
        await tester.pumpAndSettle();
        expect(find.text('Trần công suất cụm phải là số.'), findsOne);
      });
    }

    testWidgets('kiểu điều khiển cổng hiện nhãn Việt, gửi mã gốc', (
      tester,
    ) async {
      Map<String, dynamic>? sent;
      final client = _client('HOST', (request) {
        final path = request.url.path;
        if (request.method == 'POST' && path.endsWith('/ports')) {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({
            'port_id': 1004061,
            'port_code': 'P1',
            'status': 'ACTIVE',
          });
        }
        if (path == '/api/v1/host/stations') {
          return _json({
            'data': [
              {
                'station_id': 7,
                'name': 'Trạm A',
                'status': 'ACTIVE',
                'ports': <Object>[],
              },
            ],
          });
        }
        return null;
      });
      await _pumpApp(
        tester,
        client,
        '/host/ports',
        size: const Size(1280, 900),
      );
      await tester.tap(find.text('Thêm cổng'));
      await tester.pumpAndSettle();
      expect(find.text('Điều chỉnh liên tục'), findsOne);
      expect(find.text('CONTINUOUS'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mã cổng'),
        'P1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Công suất lớn nhất (kW)'),
        '7,4',
      );
      await tester.tap(find.text('Gửi'));
      await tester.pumpAndSettle();

      expect(sent?['control_type'], 'CONTINUOUS');
      expect(sent?['max_power_kw'], '7.4');
      expect(find.text('Đã thêm cổng P1 · Hoạt động'), findsOne);
      expect(find.textContaining('ms'), findsNothing);
      expect(find.textContaining('#1004061'), findsNothing);
    });
  });

  group('T1: lỗi trùng giờ khi đặt lịch', () {
    testWidgets('cuộn tới lỗi và có liên kết tới yêu cầu đang trùng', (
      tester,
    ) async {
      final client = ApiClient(
        client: MockClient((request) async {
          final path = request.url.path;
          return switch ((request.method, path)) {
            (_, '/api/v1/auth/login') => _json({'access_token': 'fixture'}),
            (_, '/api/v1/auth/me') => _json({
              'user_id': 3,
              'role': 'USER',
              'vehicles': [
                {
                  'vehicle_id': 9,
                  'is_default': true,
                  'plate_number': '43A-123.45',
                  'brand': 'VinFast',
                  'model_name': 'VF 5 Plus',
                  'connector_type': 'CCS2',
                  'battery_kwh': 37.23,
                  'max_kw': 50.0,
                  'default_soc_target': 80,
                },
              ],
            }),
            ('GET', '/api/v1/stations') => _json({
              'data': [
                {
                  'station_id': 10,
                  'cluster_id': 1,
                  'name': 'ShareGrid Bạch Đằng',
                  'status': 'ACTIVE',
                  'station_power_kw': 2871.0,
                },
              ],
            }),
            ('GET', '/api/v1/stations/10') => _json({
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
            }),
            ('POST', '/api/v1/requests/quote') ||
            ('POST', '/api/v1/requests') => _json({
              'detail': {
                'code': 'VEHICLE_REQUEST_OVERLAP',
                'message':
                    'Xe này đã có yêu cầu sạc trùng khung giờ. Hãy sửa hoặc hủy yêu cầu cũ.',
                'details': {'vehicle_id': 9, 'conflicting_request_id': 11},
                'suggestions': <Object>[],
              },
            }, 409),
            _ => _json({'data': <Object>[]}),
          };
        }),
      );
      await _pumpApp(tester, client, '/booking?stationId=10');
      expect(find.textContaining('(arrival)'), findsNothing);
      expect(find.textContaining('(departure)'), findsNothing);
      expect(find.textContaining('trần trạm 2.871,0 kW'), findsOne);

      await tester.tap(find.text('Xem lịch sạc phù hợp'));
      await tester.pumpAndSettle();

      final link = find.byKey(const Key('open-conflicting-request'));
      expect(link, findsOne);
      expect(find.text('Xem yêu cầu #11 đang trùng'), findsOne);
      final banner = tester.getRect(
        find.textContaining('Xe này đã có yêu cầu sạc trùng khung giờ'),
      );
      expect(banner.top, greaterThanOrEqualTo(0));
      expect(banner.bottom, lessThanOrEqualTo(780));
      expect(find.textContaining('HTTP'), findsNothing);

      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.textContaining('Yêu cầu #11'), findsWidgets);
    });
  });

  group('T2 + T6: thẻ lịch đặt', () {
    testWidgets('Check-in tắt trước giờ đến và ghi giờ được check-in', (
      tester,
    ) async {
      final arrival = DateTime.now().add(const Duration(hours: 3));
      final client = _client('USER', (request) {
        if (request.url.path == '/api/v1/requests/me') {
          return _json({
            'data': [
              {
                'request_id': 11,
                'station_name': 'Trạm Bạch Đằng',
                'status': 'CONFIRMED',
                'arrival_time': arrival.toUtc().toIso8601String(),
                'departure_time': arrival
                    .add(const Duration(hours: 2))
                    .toUtc()
                    .toIso8601String(),
                'energy_needed_kwh': '18.6400',
                'estimated_cost_vnd': 55845.4,
              },
            ],
          });
        }
        return null;
      });
      await _pumpApp(tester, client, '/sessions');

      final label = 'Check-in từ ${formatVietnamTime(arrival)}';
      expect(find.text(label), findsOne);
      final button = tester.widget<InkWell>(
        find
            .ancestor(of: find.text(label), matching: find.byType(InkWell))
            .first,
      );
      expect(button.onTap, isNull);
      expect(find.textContaining('Yêu cầu #11 · Trạm Bạch Đằng'), findsOne);
      expect(find.textContaining('Nhu cầu: 18,64 kWh'), findsOne);
      expect(find.textContaining('Chi phí: 55.845 đ'), findsOne);
    });
  });

  group('V2-28: trang lạ', () {
    testWidgets('đường dẫn không có hiện trang 404 tiếng Việt', (tester) async {
      final client = _client('USER', (_) => null);
      await _pumpApp(tester, client, '/requests');
      expect(find.text('Không tìm thấy trang'), findsOne);
      expect(find.textContaining('GoException'), findsNothing);
      await tester.tap(find.text('Về trang chính'));
      await tester.pumpAndSettle();
      expect(find.text('Không tìm thấy trang'), findsNothing);
    });
  });
}
