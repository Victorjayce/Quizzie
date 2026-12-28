import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';
import 'quizzie_bg.dart';

class QuizzieAvatar extends StatelessWidget {
  const QuizzieAvatar({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.radius,
  });

  final String name;
  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .where((part) => part.isNotEmpty)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return GlassBorder(
        shape: BoxShape.circle,
        child: CircleAvatar(
          radius: radius,
          backgroundImage: NetworkImage(imageUrl!),
        ),
      );
    }
    return SizedBox.square(
      dimension: radius * 2,
      child: QuizzieBg(
        variation: QuizzieBgVariation.soft,
        shape: BoxShape.circle,
        mode: QuizzieBgMode.nodoodle,
        borderRadius: BorderRadius.circular(radius),
        child: Center(
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: TextStyle(
              fontSize: radius * 0.68,
              fontWeight: FontWeight.w700,
              color: AppColor.foreground(context),
            ),
          ),
        ),
      ),
    );
  }
}
