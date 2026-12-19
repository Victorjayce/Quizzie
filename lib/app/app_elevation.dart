import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

class AppElevation {
  static List<BoxShadow> soft(BuildContext context) => [
    BoxShadow(
      color: AppColor.elevationSoft_1(context),
      blurRadius: 1,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: AppColor.elevationSoft_2(context),
      blurRadius: 8,
      offset: const Offset(0, 1),
    ),
  ];

  /// Slightly stronger variant for larger surfaces (cards, sheets).
  static List<BoxShadow> medium(BuildContext context) => [
    BoxShadow(
      color: AppColor.elevatedMedium_1(context),
      blurRadius: 1,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: AppColor.elevatedMedium_2(context),
      blurRadius: 10,
      offset: const Offset(0, 5),
    ),
  ];
}
