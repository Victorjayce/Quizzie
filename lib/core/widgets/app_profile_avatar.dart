import 'package:material_ui/material_ui.dart';

import 'quizzie_avatar.dart';

class AppProfileAvatar extends StatelessWidget {
  const AppProfileAvatar({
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
    return Hero(
      tag: 'profile_avatar_$name',
      child: QuizzieAvatar(radius: radius, name: name, imageUrl: imageUrl),
    );
  }
}
