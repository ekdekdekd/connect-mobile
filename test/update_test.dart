import 'dart:io';

import 'package:ekd_connect_mobile/app_update.dart';
import 'package:ekd_connect_mobile/update_banner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

MobileUpdateOffer offer({int size = 4}) => MobileUpdateOffer(
  version: '9.9.9',
  apkUrl: 'https://example.com/app.apk',
  apkSize: size,
);

void main() {
  tearDown(() {
    updateOffer.value = null;
    inMeeting.value = false;
  });

  test('the app knows its own version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('version: $kAppVersionName+'));
  });

  test('keeps a whole download and refuses a short one', () async {
    final dir = await Directory.systemTemp.createTemp('ekd');
    addTearDown(() => dir.delete(recursive: true));
    final client = MockClient(
      (_) async => http.Response.bytes([1, 2, 3, 4], 200),
    );
    final seen = <double>[];
    final file = await downloadApk(
      offer(),
      dir,
      client: client,
      onProgress: seen.add,
    );
    expect(await file.length(), 4);
    expect(seen.last, 1);
    await expectLater(
      downloadApk(offer(size: 9), dir, client: client, onProgress: (_) {}),
      throwsA(isA<HttpException>()),
    );
  });

  testWidgets('the banner moves, hides in a meeting and can be closed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const UpdateBannerHost(child: Scaffold(body: Text('page'))),
      ),
    );
    expect(find.byType(Marquee), findsNothing);
    updateOffer.value = offer();
    await tester.pump();
    final text = find.textContaining('9.9.9');
    final start = tester.getTopLeft(text).dx;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(text).dx, lessThan(start));

    inMeeting.value = true;
    await tester.pump();
    expect(find.byType(Marquee), findsNothing);
    inMeeting.value = false;
    await tester.pump();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.byType(Marquee), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
