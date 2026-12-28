import 'package:material_ui/material_ui.dart';

class AppColor {
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// The main background color (off-white for light, deep dark for dark).
  static Color background(BuildContext context) =>
      _isDark(context) ? Colors.black : const Color(0xFFF6F7FB);

  /// The main text color (black for light, white for dark).
  static Color foreground(BuildContext context) =>
      _isDark(context) ? Colors.white : Colors.black;

  /// The card background color.
  static Color cardBackground(BuildContext context) =>
      _isDark(context) ? Colors.black : Colors.white;

  /// Neutral tone for glass edges on the scaffold.
  static Color glassSurface(BuildContext context) =>
      _isDark(context) ? const Color(0xFF242428) : const Color(0xFFE4E6EE);

  static Color glassTone(Color color) {
    final opaque = color.withValues(alpha: 1);
    final tone = opaque == Colors.black
        ? const Color(0xFF242428)
        : opaque == Colors.white || opaque == const Color(0xFFF6F7FB)
        ? const Color(0xFFE4E6EE)
        : opaque;
    return tone.withValues(alpha: color.a);
  }

  /// The border color for cards and inputs.
  static Color border(BuildContext context) => _isDark(context)
      ? const Color.fromARGB(255, 27, 27, 27)
      : const Color(0xFFE0E3F1);

  /// Secondary text color (grey).
  static Color textSecondary(BuildContext context) =>
      _isDark(context) ? const Color(0xFFAAAAAA) : const Color(0xFF666666);

  /// Primary brand color.
  static Color primary(BuildContext context) => const Color(0xFF3B36D9);

  /// Primary light background (used for icons).
  static Color primaryLight(BuildContext context) => _isDark(context)
      ? const Color(0xFF3B36D9).withValues(alpha: 0.2)
      : const Color(0xFFEBE9FE);

  static Color error(BuildContext context) => Colors.red;

  static Color errorBackground(BuildContext context) =>
      const Color(0xFFE53935).withValues(alpha: 0.15);

  static Color errorBorder(BuildContext context) => _isDark(context)
      ? const Color(0xFFFF5252).withValues(alpha: 0.3)
      : const Color(0xFFFFCDD2);

  static Color paleSurface(BuildContext context) => _isDark(context)
      ? Colors.white.withValues(alpha: 0.06)
      : Colors.black.withValues(alpha: 0.04);

  static Color elevationSoft_1(BuildContext context) => _isDark(context)
      ? Colors.white.withValues(alpha: 0.06)
      : Colors.black.withValues(alpha: 0.06);
  static Color elevationSoft_2(BuildContext context) => _isDark(context)
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.10);

  static Color elevatedMedium_1(BuildContext context) => _isDark(context)
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.08);
  static Color elevatedMedium_2(BuildContext context) => _isDark(context)
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.black.withValues(alpha: 0.14);
}
