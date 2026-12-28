import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizzie/app/splash_screen.dart';

void main() {
  testWidgets(
    'splash staggers the entrance even with reduced animation scaling',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      var completed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: SplashScreen(onEntranceComplete: () => completed = true),
          ),
        ),
      );
      await tester.pump();
      final start = tester.getCenter(find.text('Quizzie'));
      await tester.pump(const Duration(milliseconds: 300));
      final moving = tester.getCenter(find.text('Quizzie'));
      expect(moving.dy, greaterThan(start.dy));
      expect(completed, isFalse);
      await tester.pump(const Duration(milliseconds: 801));
      await tester.pump();
      expect(completed, isTrue);
    },
  );
}
