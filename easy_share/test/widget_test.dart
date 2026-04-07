import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:easy_share/main.dart';
import 'package:easy_share/core/app_state.dart';

void main() {
  testWidgets('EasyShare home screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: EasyShareApp()),
      ),
    );
    expect(find.byType(EasyShareApp), findsOneWidget);
  });
}
