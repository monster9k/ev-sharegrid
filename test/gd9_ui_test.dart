import 'dart:convert';

import 'package:ev_sharegrid/data/api.dart';
import 'package:ev_sharegrid/main.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:ev_sharegrid/widgets/common.dart';
import 'package:ev_sharegrid/widgets/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _phone = Size(360, 760);
const _portalWide = Size(1280, 800);
const _portalNarrow = Size(600, 800);

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

const _car = {
  'vehicle_id': 9,
  'model_id': 1,
  'is_default': true,
  'nickname': 'Xe đi làm',
  'plate_number': '43A-123.45',
  'brand': 'VinFast',
  'model_name': 'VF 5 Plus',
  'connector_type': 'CCS2',
  'battery_kwh': 37.23,
  'max_kw': 50.0,
  'default_soc_target': 80,
};

ApiClient _client(
  String role, {
  http.Response? Function(http.Request request)? reply,
  List<Object> vehicles = const [_car],
}) => ApiClient(
  client: MockClient((request) async {
    final path = request.url.path;
    if (path == '/api/v1/auth/login') {
      return _json({'access_token': 'fixture'});
    }
    if (path == '/api/v1/auth/me') {
      return _json({
        'user_id': 3,
        'role': role,
        'full_name': 'Nguyễn Văn Một Cái Tên Rất Dài Để Thử Xuống Dòng',
        'email': 'mot.cai.ten.rat.dai@sharegrid.vn',
        'vehicles': vehicles,
      });
    }
    if (path == '/api/v1/vehicles') return _json({'data': vehicles});
    return reply?.call(request) ?? _json({'data': <Object>[]});
  }),
);

Future<void> _open(
  WidgetTester tester,
  ApiClient? client,
  String location, {
  Size size = _phone,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  if (client != null) {
    await client.login(email: 'u@example.test', password: 'fixture');
  }
  await tester.pumpWidget(
    EvShareGridApp(
      initialLocation: location,
      api:
          client ??
          ApiClient(client: MockClient((_) async => http.Response('{}', 401))),
    ),
  );
  await tester.pumpAndSettle();
}

String _path(WidgetTester tester) => GoRouter.of(
  tester.element(find.byType(Scaffold).first),
).routerDelegate.currentConfiguration.uri.path;

void main() {
  setUpAll(() => AppFonts.enabled = false);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('T3: màn giới thiệu', () {
    testWidgets('đã đăng nhập thì "/" vào thẳng trang chủ', (tester) async {
      await _open(tester, _client('USER'), '/');
      expect(_path(tester), '/home');
      expect(find.byKey(const ValueKey('onboarding-skip')), findsNothing);
    });

    testWidgets('đã xem giới thiệu thì lần sau "/" mở đăng nhập', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'intro_seen': true});
      final client = ApiClient(
        client: MockClient((_) async => http.Response('{}', 401)),
      );
      await client.restoreSession();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = _phone;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        EvShareGridApp(initialLocation: '/', api: client),
      );
      await tester.pumpAndSettle();
      expect(_path(tester), '/login');
    });

    testWidgets('lần đầu vẫn xem giới thiệu, tới đăng nhập thì lưu cờ', (
      tester,
    ) async {
      final client = ApiClient(
        client: MockClient((_) async => http.Response('{}', 401)),
      );
      await _open(tester, null, '/');
      await tester.pumpWidget(
        EvShareGridApp(initialLocation: '/', api: client),
      );
      await tester.pumpAndSettle();
      expect(_path(tester), '/');
      await tester.tap(find.byKey(const ValueKey('onboarding-skip')));
      await tester.pumpAndSettle();
      expect(_path(tester), '/login');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('intro_seen'), isTrue);
    });
  });

  testWidgets('G4: vòng tròn trang trí không đè nút Bỏ qua (360 dp)', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 24);
    await _open(tester, null, '/onboarding/2', size: const Size(360, 640));
    final skip = tester.getRect(find.byKey(const ValueKey('onboarding-skip')));
    final dot = tester.getRect(
      find.byKey(const ValueKey('onboarding-price-dot')),
    );
    expect(skip.overlaps(dot), isFalse);
  });

  testWidgets('G6: câu khôi phục phiên đúng cho ứng dụng', (tester) async {
    await _open(tester, null, '/login');
    expect(
      find.text('Phiên đăng nhập được giữ khi mở lại ứng dụng.'),
      findsOne,
    );
    expect(find.textContaining('tải lại trang'), findsNothing);
  });

  group('V2-24: trợ năng đăng nhập', () {
    testWidgets('ô nhập có nhãn trong cây semantics và Tab chuyển ô', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(tester, null, '/login');
      for (final label in ['Email', 'Mật khẩu']) {
        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('^$label')).first,
        );
        expect(node.flagsCollection.isTextField, isTrue, reason: label);
      }
      await tester.tap(find.byKey(const ValueKey('auth-email')));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final password = tester.widget<TextField>(
        find.byKey(const ValueKey('auth-password')),
      );
      expect(password.focusNode?.hasFocus ?? _focused(tester), isTrue);
      semantics.dispose();
    });

    testWidgets('hộp thoại Đăng ký xe mới có tiêu đề và ô có nhãn', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _open(
        tester,
        _client(
          'USER',
          reply: (request) => request.url.path == '/api/v1/vehicle-models'
              ? _json({
                  'data': [
                    {
                      'model_id': 1,
                      'brand': 'VinFast',
                      'model_name': 'VF 5 Plus',
                      'vehicle_type': 'CAR',
                      'connector_type': 'CCS2',
                      'battery_kwh': 37.23,
                      'max_kw': 50,
                    },
                  ],
                })
              : null,
        ),
        '/garage',
      );
      await tester.tap(find.text('+ Thêm xe').first);
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Đăng ký xe mới'), findsAny);
      for (final label in ['Biển số xe', 'Tên gợi nhớ (tùy chọn)']) {
        expect(find.semantics.byLabel(label), findsAny);
      }
      semantics.dispose();
    });
  });

  testWidgets('T5: back ở Sạc không đặt trước quay về chi tiết trạm', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, _client('USER'), '/walk-in?stationId=10');
    tester.semantics.tap(find.semantics.byLabel('Quay lại').first);
    await tester.pumpAndSettle();
    semantics.dispose();
    expect(_path(tester), '/station/10');
  });

  testWidgets('T7: thông báo chưa đọc nổi bật hơn đã đọc', (tester) async {
    await _open(
      tester,
      _client(
        'USER',
        reply: (request) => request.url.path == '/api/v1/notifications'
            ? _json({
                'notifications': [
                  {
                    'notif_id': 1,
                    'title': 'Lịch đã đổi',
                    'body': 'Yêu cầu #11 chuyển sang cổng P2.',
                    'created_at': '2026-12-13T20:00:00+07:00',
                    'read_at': null,
                  },
                  {
                    'notif_id': 2,
                    'title': 'Đã xếp lịch',
                    'body': 'Yêu cầu #10 đã có lịch.',
                    'created_at': '2026-12-13T19:00:00+07:00',
                    'read_at': '2026-12-13T19:30:00+07:00',
                  },
                ],
                'unread_count': 1,
              })
            : null,
      ),
      '/notifications',
    );
    final unread = find.byKey(const ValueKey('notification-1'));
    final read = find.byKey(const ValueKey('notification-2'));
    expect(
      find.descendant(
        of: unread,
        matching: find.byKey(const ValueKey('unread-dot')),
      ),
      findsOne,
    );
    expect(
      find.descendant(
        of: read,
        matching: find.byKey(const ValueKey('unread-dot')),
      ),
      findsNothing,
    );
    expect(tester.widget<AppCard>(unread).color, AppColors.sky100);
    expect(tester.widget<AppCard>(read).color, Colors.white);
  });

  testWidgets('G1: chip bộ lọc và Xem thêm cùng một hàng (360 dp)', (
    tester,
  ) async {
    await _open(tester, _client('USER'), '/map');
    final toggle = tester.getRect(find.byKey(const ValueKey('filter-toggle')));
    final chip = tester.getRect(
      find.byKey(const ValueKey('filter-summary-vehicle')),
    );
    expect((toggle.center.dy - chip.center.dy).abs(), lessThan(8));
    expect(toggle.right, lessThanOrEqualTo(360));
  });

  testWidgets('G3: ô giờ tách giờ/ngày, ô đổi trạm hiện tên trạm (360 dp)', (
    tester,
  ) async {
    await _open(
      tester,
      _client(
        'USER',
        reply: (request) => switch (request.url.path) {
          '/api/v1/stations' => _json({
            'data': [
              {
                'station_id': 10,
                'cluster_id': 1,
                'name': 'ShareGrid Bạch Đằng',
                'status': 'ACTIVE',
              },
              {
                'station_id': 11,
                'cluster_id': 1,
                'name': 'ShareGrid Nguyễn Văn Linh',
                'status': 'ACTIVE',
              },
            ],
          }),
          '/api/v1/stations/10' => _json({
            'data': {'station_id': 10, 'is_24h': true, 'ports': <Object>[]},
          }),
          _ => null,
        },
      ),
      '/booking?stationId=10',
    );
    expect(tester.takeException(), isNull);
    final picker = find.byKey(const Key('booking-station-picker'));
    expect(
      find.descendant(
        of: picker,
        matching: find.textContaining('ShareGrid Bạch Đằng'),
      ),
      findsOne,
    );
    final arrival = find.byKey(const Key('time-arrival'));
    final time = find.descendant(
      of: arrival,
      matching: find.textContaining(RegExp(r'^\d{2}:\d{2}$')),
    );
    expect(time, findsOne);
    final date = find.descendant(
      of: arrival,
      matching: find.textContaining(RegExp(r'^\d{2}/\d{2}/\d{4}$')),
    );
    expect(date, findsOne);
  });

  testWidgets('G5 + G7: nút Xóa xe cùng kiểu chữ với Sửa, hàng có mũi tên', (
    tester,
  ) async {
    await _open(tester, _client('USER'), '/garage');
    expect(find.textContaining('Danh mục mẫu xe'), findsNothing);
    final delete = tester.widget<Material>(
      find
          .ancestor(of: find.text('Xóa'), matching: find.byType(Material))
          .first,
    );
    final edit = tester.widget<Material>(
      find
          .ancestor(of: find.text('Sửa'), matching: find.byType(Material))
          .first,
    );
    expect(delete.color, edit.color);

    await tester.pumpWidget(const SizedBox.shrink());
    await _open(tester, _client('USER'), '/profile');
    for (final label in ['Quản lý xe', 'Thông báo']) {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(AppCard),
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byIcon(Icons.chevron_right_rounded),
        ),
        findsOne,
        reason: label,
      );
    }
  });

  group('cổng quản lý hẹp/rộng', () {
    for (final size in const [_portalWide, _portalNarrow]) {
      testWidgets('G9: thẻ trạm cùng độ rộng (${size.width})', (tester) async {
        await _open(
          tester,
          _client(
            'HOST',
            reply: (request) => request.url.path == '/api/v1/host/stations'
                ? _json({
                    'data': [
                      {
                        'station_id': 1,
                        'name': 'A',
                        'address': 'Ngắn',
                        'status': 'ACTIVE',
                        'ports': <Object>[],
                      },
                      {
                        'station_id': 2,
                        'name': 'Trạm có tên rất dài để thử bề rộng thẻ',
                        'address': '123 Đường Bạch Đằng, Hải Châu, Đà Nẵng',
                        'status': 'PENDING',
                        'ports': <Object>[],
                      },
                    ],
                  })
                : null,
          ),
          '/host/stations',
          size: size,
        );
        final first = tester.getRect(
          find.ancestor(
            of: find.text('#1 · A'),
            matching: find.byType(AppCard),
          ),
        );
        final second = tester.getRect(
          find.ancestor(
            of: find.textContaining('#2 · Trạm có tên'),
            matching: find.byType(AppCard),
          ),
        );
        expect(first.width, second.width);
        expect(first.left, second.left);
      });
    }

    testWidgets('G8: sidebar thấp vẫn cuộn tới mục cuối, nhãn không bị cắt', (
      tester,
    ) async {
      await _open(
        tester,
        _client('ADMIN'),
        '/admin/clusters',
        size: const Size(1280, 520),
      );
      final scroll = find.byKey(const ValueKey('portal-sidebar-scroll'));
      await tester.scrollUntilVisible(
        find.text('Audit log'),
        80,
        scrollable: find.descendant(
          of: scroll,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Audit log').hitTestable(), findsOne);
      final label = tester.renderObject<RenderParagraph>(
        find.text('Mô phỏng & Benchmark'),
      );
      expect(label.didExceedMaxLines, isFalse);
    });

    testWidgets('G8: đổi trang không kéo sidebar về đầu', (tester) async {
      await _open(
        tester,
        _client('ADMIN'),
        '/admin/clusters',
        size: const Size(1280, 520),
      );
      final scrollable = find.descendant(
        of: find.byKey(const ValueKey('portal-sidebar-scroll')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Audit log'),
        80,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      final before = tester.state<ScrollableState>(scrollable).position.pixels;
      expect(before, greaterThan(0));
      await tester.tap(find.text('Audit log'));
      await tester.pumpAndSettle();
      expect(_path(tester), '/admin/audit');
      expect(tester.state<ScrollableState>(scrollable).position.pixels, before);
      expect(
        find
            .descendant(of: scrollable, matching: find.text('Audit log'))
            .hitTestable(),
        findsOne,
      );
    });

    testWidgets('G13: bảng nhiều cột có gợi ý kéo ngang khi hẹp', (
      tester,
    ) async {
      await _open(
        tester,
        _client(
          'ADMIN',
          reply: (request) => switch (request.url.path) {
            '/api/v1/admin/jobs' => _json({'jobs': <Object>[]}),
            '/api/v1/admin/runs' => _json({
              'runs': [
                {
                  'run_id': 1,
                  'cluster_id': 1,
                  'algorithm': 'LLF',
                  'status': 'FALLBACK',
                  'solve_ms': 12,
                  'n_requests': 3,
                },
              ],
            }),
            _ => null,
          },
        ),
        '/admin/solver',
        size: _portalNarrow,
      );
      expect(find.text('Kéo ngang để xem đủ các cột →'), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(
        tester,
        _client(
          'ADMIN',
          reply: (request) => switch (request.url.path) {
            '/api/v1/admin/jobs' => _json({'jobs': <Object>[]}),
            '/api/v1/admin/runs' => _json({
              'runs': [
                {
                  'run_id': 1,
                  'cluster_id': 1,
                  'algorithm': 'LLF',
                  'status': 'FALLBACK',
                  'solve_ms': 12,
                  'n_requests': 3,
                },
              ],
            }),
            _ => null,
          },
        ),
        '/admin/solver',
        size: const Size(1920, 900),
      );
      expect(find.text('Kéo ngang để xem đủ các cột →'), findsNothing);
      expect(find.text('FALLBACK'), findsWidgets);
    });
  });

  testWidgets('V2-28: SnackBar không che nút hành động cuối trang', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = _phone;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => UserScaffold(
            showNav: false,
            actionBar: GlassActionBar(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Gửi',
                    onPressed: () => ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Đã lưu'))),
                  ),
                ),
              ],
            ),
            children: const [Text('Nội dung')],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Gửi'));
    await tester.pumpAndSettle();
    final snack = tester.getRect(find.byType(SnackBar));
    final bar = tester.getRect(find.byType(GlassActionBar));
    expect(snack.bottom, lessThanOrEqualTo(bar.top));
  });

  testWidgets('V2-27: hộp thoại có nền đục', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AlertDialog(title: Text('Hỏi')),
            ),
            child: const Text('Mở'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, Colors.white);
    expect(material.color!.a, 1.0);
  });
}

bool _focused(WidgetTester tester) {
  final focus = FocusManager.instance.primaryFocus;
  final password = find.byKey(const ValueKey('auth-password'));
  return focus?.context != null &&
      find
          .ancestor(
            of: find.byElementPredicate((e) => e == focus!.context),
            matching: password,
          )
          .evaluate()
          .isNotEmpty;
}
