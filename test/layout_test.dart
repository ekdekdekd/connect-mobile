import 'dart:io';

import 'package:ekd_connect_mobile/api_client.dart';
import 'package:ekd_connect_mobile/l10n.dart';
import 'package:ekd_connect_mobile/main.dart';
import 'package:ekd_connect_mobile/room/gallery.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// With SHOTS=1 the pages are also saved as pictures in test/shots.
final bool shots = Platform.environment['SHOTS'] == '1';

const screens = {
  'small-phone': Size(320, 568),
  'phone': Size(390, 844),
  'phone-landscape': Size(844, 390),
  'tablet': Size(820, 1180),
  'tablet-landscape': Size(1366, 1024),
};

const routes = [
  '/',
  '/auth',
  '/join',
  '/schedule',
  '/prejoin',
  '/lobby',
  '/room',
  '/after',
  '/settings',
];

void useScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (!shots || root == null) return;
  final folder = '$root/bin/cache/artifacts/material_fonts';
  for (final (family, file) in const [
    ('Roboto', 'Roboto-Regular.ttf'),
    ('MaterialIcons', 'MaterialIcons-Regular.otf'),
  ]) {
    final bytes = await File('$folder/$file').readAsBytes();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

void main() {
  setUpAll(loadFonts);
  tearDown(() {
    activeJoin = null;
    localeController.setLocale(AppLocale.en);
  });

  for (final MapEntry(key: name, value: size) in screens.entries) {
    for (final locale in AppLocale.values) {
      testWidgets('pages fit on $name in ${locale.name}', (tester) async {
        useScreen(tester, size);
        await localeController.setLocale(locale);
        await tester.pumpWidget(const EkdConnectApp());
        final navigator = tester.state<NavigatorState>(
          find.byType(Navigator).first,
        );
        for (final route in routes) {
          activeJoin = JoinContext(
            meetingId: '123456789',
            displayName: 'Test Person',
          );
          if (route != '/') navigator.pushNamed(route);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull, reason: route);
          if (shots && locale == AppLocale.en) {
            final file = route == '/' ? 'home' : route.substring(1);
            await expectLater(
              find.byType(EkdConnectApp),
              matchesGoldenFile('shots/$file-$name.png'),
            );
          }
          if (route != '/') {
            navigator.pop();
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          }
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('choosing a start time shows it on the page', (tester) async {
    useScreen(tester, const Size(390, 844));
    await tester.pumpWidget(const EkdConnectApp());
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed('/schedule');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a start time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a start time'), findsNothing);
    expect(find.textContaining('${DateTime.now().year}'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the room menu opens', (tester) async {
    useScreen(tester, const Size(320, 568));
    await tester.pumpWidget(const EkdConnectApp());
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .pushNamed('/room');
    await tester.pumpAndSettle();
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Raise hand'), findsOneWidget);
    await tester.tap(find.text('Raise hand'));
    await tester.pumpAndSettle();
    expect(find.text(' ✋'), findsOneWidget);
    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  group('gallery', () {
    test('uses the shape of the screen', () {
      final upright = galleryLayout(2, const Size(374, 700));
      expect((upright.columns, upright.rows), (1, 2));
      final wide = galleryLayout(2, const Size(820, 300));
      expect((wide.columns, wide.rows), (2, 1));
    });

    test('never shows more than 25 on a page', () {
      expect(galleryLayout(100, const Size(4000, 3000)).pageSize, 25);
    });

    for (final MapEntry(key: name, value: size) in screens.entries) {
      testWidgets('reaches everyone on $name', (tester) async {
        useScreen(tester, size);
        for (final count in [1, 2, 3, 5, 9, 30]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Gallery(
                  key: ValueKey(count),
                  color: const Color(0xFFFFFFFF),
                  tiles: [
                    for (var i = 0; i < count; i++)
                      ColoredBox(
                        key: ValueKey('tile-$i'),
                        color: const Color(0xFF336699),
                        child: const SizedBox.expand(),
                      ),
                  ],
                ),
              ),
            ),
          );
          final seen = <int>{};
          for (var page = 0; page < count; page++) {
            for (var i = 0; i < count; i++) {
              final tile = find.byKey(ValueKey('tile-$i'));
              if (tile.evaluate().isEmpty) continue;
              seen.add(i);
              final box = tester.getRect(tile);
              expect((Offset.zero & size).contains(box.topLeft), isTrue);
              expect(box.bottom, lessThanOrEqualTo(size.height));
              expect(box.right, lessThanOrEqualTo(size.width));
            }
            if (seen.length == count) break;
            await tester.drag(find.byType(PageView), Offset(-size.width, 0));
            await tester.pumpAndSettle();
          }
          expect(seen.length, count, reason: '$count people on $name');
        }
      });
    }
  });
}
