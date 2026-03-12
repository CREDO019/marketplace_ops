import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:marketplace_ops/core/theme/design_system.dart';
import 'package:marketplace_ops/features/auth/domain/app_role.dart';
import 'package:marketplace_ops/features/channels/presentation/channels_list_screen.dart';
import 'package:marketplace_ops/features/dashboard/presentation/dashboard_screen.dart';
import 'package:marketplace_ops/features/orders/presentation/orders_menu_screen.dart';
import 'package:marketplace_ops/features/products/presentation/products_list_screen.dart';
import 'package:marketplace_ops/features/settings/presentation/settings_screen.dart';
import 'package:marketplace_ops/features/shipping/presentation/shipping_center_screen.dart';
import 'package:marketplace_ops/shared/widgets/permission_guard.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late final PageController _pageController;
  int _index = 0;

  static const _items = [
    _ShellNavItem(
      label: 'Panel',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      color: Color(0xFF2563EB),
    ),
    _ShellNavItem(
      label: 'Siparişler',
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
      color: Color(0xFFFF6B00),
    ),
    _ShellNavItem(
      label: 'Ürünler',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      color: Color(0xFF10B981),
    ),
    _ShellNavItem(
      label: 'Kargo',
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      color: Color(0xFF14B8A6),
    ),
    _ShellNavItem(
      label: 'Kanallar',
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront_rounded,
      color: Color(0xFF8B5CF6),
    ),
    _ShellNavItem(
      label: 'Ayarlar',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      color: Color(0xFF475569),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (_index == index) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onSeeNewOrders: () => _goToPage(1),
        onOpenProducts: () => _goToPage(2),
        onOpenChannels: () => _goToPage(4),
        onOpenSettings: () => _goToPage(5),
      ),
      const OrdersMenuScreen(),
      const ProductsListScreen(),
      const ShippingCenterScreen(),
      const PermissionGate(
        permission: AppPermission.viewChannels,
        child: ChannelsListScreen(),
      ),
      const SettingsScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (i) => setState(() => _index = i),
        children: pages,
      ),
      bottomNavigationBar: _ShellNavigationBar(
        currentIndex: _index,
        items: _items,
        onTap: _goToPage,
      ),
    );
  }
}

class _ShellNavigationBar extends StatelessWidget {
  const _ShellNavigationBar({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  final int currentIndex;
  final List<_ShellNavItem> items;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final contentBottomPadding = bottomInset > 0
        ? (bottomInset - 10).clamp(10.0, 24.0).toDouble()
        : 8.0;
    final barHeight = 84.0 + contentBottomPadding;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SizedBox(
        height: barHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.92),
                    const Color(0xFFF8FAFC).withValues(alpha: 0.84),
                  ],
                ),
                border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 26,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(8, 8, 8, contentBottomPadding),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / items.length;
                    final activeItem = items[currentIndex];
                    final indicatorWidth = itemWidth - 16;
                    final indicatorLeft = (currentIndex * itemWidth) + 8;
                    final indicatorHeight = constraints.maxHeight - 8;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: 0,
                          left: 20,
                          right: 20,
                          child: IgnorePointer(
                            child: Container(
                              height: 1.2,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.0),
                                    Colors.white.withValues(alpha: 0.82),
                                    Colors.white.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 460),
                          curve: Curves.easeOutCubic,
                          left: indicatorLeft,
                          top: 4,
                          width: indicatorWidth,
                          height: indicatorHeight,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    activeItem.color.withValues(alpha: 0.2),
                                    activeItem.color.withValues(alpha: 0.09),
                                  ],
                                ),
                                border: Border.all(
                                  color: activeItem.color.withValues(
                                    alpha: 0.18,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: activeItem.color.withValues(
                                      alpha: 0.12,
                                    ),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 520),
                          curve: Curves.easeOutCubic,
                          left: indicatorLeft + (indicatorWidth / 2) - 24,
                          top: -8,
                          width: 48,
                          height: 18,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: RadialGradient(
                                  colors: [
                                    activeItem.color.withValues(alpha: 0.34),
                                    activeItem.color.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Expanded(
                                child: _ShellNavButton(
                                  item: items[i],
                                  isSelected: i == currentIndex,
                                  onTap: () => onTap(i),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellNavButton extends StatelessWidget {
  const _ShellNavButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final _ShellNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = isSelected ? item.color : const Color(0xFF94A3B8);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: isSelected ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        final iconLift = lerpDouble(0, -5, value) ?? 0;
        final iconScale = lerpDouble(1, 1.1, value) ?? 1;
        final labelSpacing = lerpDouble(0, 0.12, value) ?? 0;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            splashColor: item.color.withValues(alpha: 0.08),
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.translate(
                      offset: Offset(0, iconLift),
                      child: Transform.scale(
                        scale: iconScale,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 320),
                              opacity: isSelected ? 1 : 0,
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      item.color.withValues(alpha: 0.24),
                                      item.color.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutBack,
                              switchOutCurve: Curves.easeIn,
                              transitionBuilder: (child, animation) {
                                return ScaleTransition(
                                  scale: animation,
                                  child: child,
                                );
                              },
                              child: Icon(
                                isSelected ? item.activeIcon : item.icon,
                                key: ValueKey('${item.label}-$isSelected'),
                                color: foreground,
                                size: isSelected ? 26 : 24,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 14,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeOutCubic,
                        style: AppTextStyles.caption.copyWith(
                          color: foreground,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          letterSpacing: labelSpacing,
                          fontSize: 11.5,
                          height: 1,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(AppStrings.t(item.label), maxLines: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ShellNavItem {
  const _ShellNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Color color;
}
