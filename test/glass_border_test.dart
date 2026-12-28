import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quizzie/app/app_colors.dart';
import 'package:quizzie/core/widgets/app_field.dart';
import 'package:quizzie/core/widgets/quizzie_bg.dart';

void main() {
  testWidgets('glass edge tones leave the field and background fills intact', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const Scaffold(
          body: Column(
            children: [
              AppField(child: SizedBox(width: 100, height: 40)),
              QuizzieBg(
                color: Colors.white,
                mode: QuizzieBgMode.nodoodle,
                child: SizedBox(width: 100, height: 40),
              ),
            ],
          ),
        ),
      ),
    );
    final fieldBox = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(AppField),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((fieldBox.decoration as BoxDecoration).color, Colors.black);
    final background = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(QuizzieBg),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(
      (background.decoration as BoxDecoration).gradient!.colors.first,
      Colors.white,
    );
  });

  test('neutral glass tones separate black and white from the scaffold', () {
    expect(AppColor.glassTone(Colors.black).computeLuminance(), greaterThan(0));
    expect(AppColor.glassTone(Colors.white).computeLuminance(), lessThan(1));
    expect(AppColor.glassTone(Colors.blue).toARGB32(), Colors.blue.toARGB32());
  });

  testWidgets('glass shades the straight edges without painting outside', (
    tester,
  ) async {
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: boundary,
              child: const ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: QuizzieBg(
                    mode: QuizzieBgMode.glint,
                    color: Colors.blue,
                    child: SizedBox(width: 100, height: 60),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final glass = tester.widget<QuizzieBg>(find.byType(QuizzieBg));
    expect(glass.mode, QuizzieBgMode.glint);
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final result = (await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 1);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return (image, bytes);
    }))!;
    final (image, bytes) = result;
    int redAt(int x, int y) => bytes.getUint8((y * image.width + x) * 4);
    expect(redAt(58, 8), lessThan(255));
    expect(redAt(58, 6), 255);
    expect(redAt(58, 38), 255);
    image.dispose();
  });
}
