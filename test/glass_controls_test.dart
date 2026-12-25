import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizzie/core/widgets/app_button.dart';
import 'package:quizzie/core/widgets/floating_icon_button.dart';
import 'package:quizzie/core/widgets/glass_border.dart';
import 'package:quizzie/core/widgets/quizzie_bg.dart';

void main() {
  testWidgets('floating icon stays square in a wider app bar slot', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 72,
              height: 48,
              child: FloatingIconButton(
                icon: Icons.settings,
                tooltip: 'Settings',
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(QuizzieBg)), const Size(48, 48));
    await tester.tap(find.byTooltip('Settings'));
    expect(tapped, isTrue);
  });

  testWidgets('filled and outlined actions use the appropriate surfaces', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppButton.filled(onPressed: () {}, child: const Text('Post')),
              AppButton.outlined(onPressed: () {}, child: const Text('Attach')),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(QuizzieBg), findsOneWidget);
    expect(find.byType(GlassBorder), findsNWidgets(2));
  });
}
