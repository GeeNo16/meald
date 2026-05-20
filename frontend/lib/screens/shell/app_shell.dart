import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../utils/theme.dart';

class AppShell extends ConsumerWidget {
  final Widget child;
  const AppShell({super.key, required this.child});

  List<_NavItem> _items(bool isTrainer) => isTrainer
      ? [
          const _NavItem('/trainees', Icons.group_outlined, Icons.group, 'Ученики'),
          const _NavItem('/profile', Icons.person_outline, Icons.person, 'Профиль'),
        ]
      : [
          const _NavItem('/posts', Icons.restaurant_menu_outlined, Icons.restaurant_menu, 'Посты'),
          const _NavItem('/profile', Icons.person_outline, Icons.person, 'Профиль'),
        ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState is AuthAuthenticated ? authState.user : null;
    if (user == null) return child;

    final location = GoRouterState.of(context).matchedLocation;
    final items = _items(user.isTrainer);

    int currentIndex = items.indexWhere((i) => location.startsWith(i.path));
    if (currentIndex < 0) currentIndex = 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: _TopNavBar(
        items: items,
        currentIndex: currentIndex,
        onTap: (i) {
          if (i == currentIndex) return;
          context.go(items[i].path);
        },
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: KeyedSubtree(key: ValueKey(location), child: child),
      ),
    );
  }
}

class _TopNavBar extends StatelessWidget implements PreferredSizeWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _TopNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(bottom: BorderSide(color: AppTheme.grey200, width: 1)),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.restaurant_menu, color: Colors.white, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  'meald',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.grey900,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          ...List.generate(items.length, (i) {
            final item = items[i];
            final isActive = i == currentIndex;
            return _TopNavItem(
              item: item,
              isActive: isActive,
              onTap: () => onTap(i),
            );
          }),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _TopNavItem extends StatefulWidget {
  final _NavItem item;
  final bool isActive;
  final VoidCallback onTap;

  const _TopNavItem({
    required this.item,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_TopNavItem> createState() => _TopNavItemState();
}

class _TopNavItemState extends State<_TopNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isActive;
    final isHovered = _hovered && !isActive;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFFFFEDE6)
                : isHovered
                    ? AppTheme.grey100
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? widget.item.activeIcon : widget.item.icon,
                size: 18,
                color: isActive ? AppTheme.primary : AppTheme.grey600,
              ),
              const SizedBox(width: 6),
              Text(
                widget.item.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: isActive ? AppTheme.primary : AppTheme.grey600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.path, this.icon, this.activeIcon, this.label);
}
