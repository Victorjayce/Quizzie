import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';

class AppField extends StatelessWidget {
  const AppField({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GlassBorder(
    borderRadius: BorderRadius.circular(12),
    color: AppColor.glassSurface(context),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppColor.cardBackground(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    ),
  );

  static InputDecoration decoration(
    BuildContext context, {
    String? labelText,
    String? hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) => InputDecoration(
    labelText: labelText,
    hintText: hintText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: false,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColor.primary(context), width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Theme.of(context).colorScheme.error),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
        color: Theme.of(context).colorScheme.error,
        width: 2,
      ),
    ),
  );
}
