import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';
import 'glass_border.dart';

class GlassDropdown<T> extends StatelessWidget {
  const GlassDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.decoration,
  });

  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration decoration;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final rect = Rect.fromPoints(
      box.localToGlobal(Offset.zero, ancestor: overlay),
      box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
    );
    final selected = await showMenu<T>(
      context: context,
      position: RelativeRect.fromRect(rect, Offset.zero & overlay.size),
      shape: GlassMenuBorder(
        dark: Theme.of(context).brightness == Brightness.dark,
      ),
      color: AppColor.cardBackground(context),
      elevation: 0,
      constraints: BoxConstraints(
        minWidth: box.size.width,
        maxWidth: box.size.width,
      ),
      items: [
        for (final item in items)
          PopupMenuItem<T>(
            value: item.value,
            enabled: item.enabled,
            child: item.child,
          ),
      ],
    );
    if (selected != null && context.mounted) onChanged?.call(selected);
  }

  @override
  Widget build(BuildContext context) {
    final selected = items.where((item) => item.value == value).firstOrNull;
    return Builder(
      builder: (context) => InkWell(
        onTap: onChanged == null || items.isEmpty ? null : () => _open(context),
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: decoration.copyWith(
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          isEmpty: selected == null,
          child: selected?.child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
