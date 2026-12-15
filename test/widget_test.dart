import 'package:flutter_test/flutter_test.dart';
import 'package:ekd_connect_mobile/main.dart';

void main() {
  testWidgets('EKD Connect home shows brand', (tester) async {
    await tester.pumpWidget(const EkdConnectApp());
    expect(find.textContaining('EKD Connect'), findsWidgets);
  });
}

