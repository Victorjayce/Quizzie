import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'quizzie_bg.dart';

class QuizzieLogo extends StatelessWidget {
  const QuizzieLogo({
    super.key,
    this.size = 40,
    this.variation = QuizzieBgVariation.vivid,
  });

  final double size;
  final QuizzieBgVariation variation;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: QuizzieBg(
      variation: variation,
      borderRadius: BorderRadius.circular(size * 0.27),
      child: Icon(
        Icons.school_rounded,
        size: size * 0.55,
        color: variation == QuizzieBgVariation.vivid
            ? Colors.white
            : AppColor.primary(context),
      ),
    ),
  );
}
