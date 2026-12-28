import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizzie/core/widgets/quizzie_bg.dart';

void main() {
  testWidgets('custom color and doodles work on small circular surfaces', (
    tester,
  ) async {
    const key = ValueKey('surface');
    Future<void> render(bool doodle) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Center(
            child: SizedBox.square(
              dimension: 32,
              child: QuizzieBg(
                key: key,
                color: Colors.teal,
                shape: BoxShape.circle,
                variant: true,
                mode: doodle ? QuizzieBgMode.fullpack : QuizzieBgMode.nodoodle,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );

    final doodles = find.descendant(
      of: find.byKey(key),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter != null,
      ),
    );
    await render(true);
    expect(doodles, findsOneWidget);
    expect(tester.takeException(), isNull);
    await render(false);
    expect(doodles, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
