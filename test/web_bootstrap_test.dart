import 'dart:io';

import 'package:ev_sharegrid/screens/admin/admin_common.dart';
import 'package:ev_sharegrid/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  test('CanvasKit tải từ thư mục canvaskit/ của bản build, không từ CDN', () {
    final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();
    expect(bootstrap, contains('canvasKitBaseUrl: "canvaskit/"'));
    expect(bootstrap, isNot(contains('gstatic')));
  });

  test('splash hiện ngay trong index.html và được gỡ sau khi app chạy', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('<div id="splash" role="status"'));
    expect(RegExp(r'''(src|href)="https?://''').hasMatch(html), isFalse);
    final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();
    expect(
      bootstrap.indexOf('appRunner.runApp()'),
      lessThan(bootstrap.indexOf('splash.remove()')),
    );
  });

  test('phông đóng gói nạp xong trước runApp, không cần tải từ mạng', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    await AppFonts.preload();
    expect(await GoogleFonts.pendingFonts(), isEmpty);
    final main = File('lib/main.dart').readAsStringSync();
    expect(
      main.indexOf('AppFonts.preload()'),
      lessThan(main.indexOf('runApp(')),
    );
  });

  testWidgets('dòng kiểm tra dùng icon đóng gói, có nhãn đọc màn hình', (
    tester,
  ) async {
    AppFonts.enabled = false;
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              CheckLine(CheckState.ok, 'Biểu giá', 'Phủ kín 24 giờ'),
              CheckLine(CheckState.warn, 'Công suất', 'Gần trần cụm'),
              CheckLine(CheckState.fail, 'Cổng', 'Trùng mã P1'),
            ],
          ),
        ),
      ),
    );
    for (final (icon, label) in [
      (Icons.check_rounded, 'Đạt'),
      (Icons.priority_high_rounded, 'Cảnh báo'),
      (Icons.close_rounded, 'Lỗi'),
    ]) {
      expect(find.byIcon(icon), findsOne);
      expect(find.bySemanticsLabel(label), findsOne);
    }
    expect(find.text('✓'), findsNothing);
    expect(find.text('✗'), findsNothing);
    semantics.dispose();
  });
}
