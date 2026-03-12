import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_ops/main.dart';

void main() {
  testWidgets('App renders the splash flow', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump();

    expect(find.text('Oturum durumu kontrol ediliyor'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
