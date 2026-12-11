import 'package:material_ui/material_ui.dart';

import '../../app/app_colors.dart';

class CustomTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabController tabController;
  final Color backgroundColor;
  final List<({IconData icon, String label})> tabs;
  final int? showBadgeOnIndex;

  CustomTabBarDelegate({
    required this.tabController,
    required this.backgroundColor,
    required this.tabs,
    this.showBadgeOnIndex,
  });

  @override
  double get minExtent => 64.0;
  @override
  double get maxExtent => 64.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: backgroundColor,
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(tabs.length, (index) {
          final isSelected = tabController.index == index;
          final tab = tabs[index];
          final hasBadge = showBadgeOnIndex == index;

          return GestureDetector(
            onTap: () => tabController.animateTo(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 16 : 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColor.primaryLight(context)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        tab.icon,
                        size: 20,
                        color: isSelected
                            ? AppColor.primary(context)
                            : AppColor.textSecondary(context),
                      ),
                      if (hasBadge)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    child: isSelected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              tab.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColor.primary(context),
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  bool shouldRebuild(CustomTabBarDelegate oldDelegate) =>
      oldDelegate.tabController.index != tabController.index ||
      oldDelegate.showBadgeOnIndex != showBadgeOnIndex;
}
