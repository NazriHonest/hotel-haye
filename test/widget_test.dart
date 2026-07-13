import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hotel_haye/main.dart';

void main() {
  testWidgets('starts inside the production app shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HotelManagerApp()));

    expect(find.byType(HotelManagerApp), findsOneWidget);
  });
}
