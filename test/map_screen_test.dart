import 'dart:convert';

import 'package:ev_sharegrid/data/api.dart';
import 'package:ev_sharegrid/main.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _station(String name, String status) => {
  'station_id': name.hashCode,
  'name': name,
  'address': 'Đà Nẵng',
  'status': status,
  'lat': 16.06,
  'lng': 108.22,
};

void main() {
  setUpAll(() => AppFonts.enabled = false);

  testWidgets('bản đồ mặc định chỉ hiện trạm ACTIVE', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 1400);
    addTearDown(tester.view.reset);
    final api = ApiClient(
      client: MockClient((request) async {
        final body = switch (request.url.path) {
          '/api/v1/auth/login' => {'access_token': 'fixture-token'},
          '/api/v1/auth/me' => {'user_id': 5, 'role': 'USER', 'vehicles': []},
          '/api/v1/stations' => {
            'data': [
              _station('Trạm Hoạt Động', 'ACTIVE'),
              _station('Trạm Chờ Duyệt', 'PENDING'),
            ],
          },
          _ => {'data': []},
        };
        return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
      }),
    );
    await api.login(email: 'user@example.test', password: 'fixture');
    await tester.pumpWidget(EvShareGridApp(initialLocation: '/map', api: api));
    await tester.pumpAndSettle();

    expect(find.textContaining('Trạm Hoạt Động'), findsWidgets);
    expect(find.textContaining('Trạm Chờ Duyệt'), findsNothing);

    await tester.tap(find.text('Đang hoạt động'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Trạm Chờ Duyệt'), findsWidgets);
  });
}
