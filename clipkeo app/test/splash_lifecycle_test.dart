import 'package:clipkeo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('video splash animations replay when app resumes', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 1800));

    var fadeValues = tester
        .widgetList<FadeTransition>(find.byType(FadeTransition))
        .map((transition) => transition.opacity.value)
        .toList();

    expect(fadeValues, hasLength(2));
    expect(fadeValues.every((value) => value > 0.99), isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();

    fadeValues = tester
        .widgetList<FadeTransition>(find.byType(FadeTransition))
        .map((transition) => transition.opacity.value)
        .toList();

    expect(fadeValues, hasLength(2));
    expect(fadeValues.every((value) => value < 0.01), isTrue);
  });
}
