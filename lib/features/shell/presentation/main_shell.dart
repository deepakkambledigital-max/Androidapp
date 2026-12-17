import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive.dart';

/// Five-tevha shell: Home, Search, List Property, Redevelopment, Profile.
/// Uses GoRouter's StatefulShellRoute so each tevha keeps its own navigation state.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  static const _items = [
    (label: 'Home', icon: Icons.home_rounded),
    (label: 'Search', icon: Icons.search_rounded),
    (label: 'List Property', icon: Icons.add_rounded),
    (label: 'Redevelopment', icon: Icons.autorenew_rounded),
    (label: 'Profile', icon: Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final current = navigationShell.currentIndex;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: AppColors.navy.withValues(alpha: 0.07), blurRadius: 22, offset: const Offset(0, -6))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: context.sp(68),
            child: Row(
              children: List.generate(_items.length, (i) {
                final item = _items[i];
                final active = current == i;
                final center = i == 2;
                return Expanded(
                  child: Semantics(
                    button: true,
                    selected: active,
                    label: item.label,
                    child: InkWell(
                      onTap: () => navigationShell.goBranch(i, initialLocation: i == current),
                      splashColor: AppColors.gold.withValues(alpha: 0.12),
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (center)
                            Transform.translate(
                              offset: const Offset(0, -11),
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: AppColors.goldGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
                                ),
                                child: const Icon(Icons.add_rounded, color: AppColors.navy, size: 24),
                              ),
                            )
                          else
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 42,
                              height: 28,
                              decoration: BoxDecoration(
                                color: active ? const Color(0xFFFFF4D1) : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(item.icon, size: 21, color: active ? AppColors.navy : const Color(0xFF8B94A5)),
                            ),
                          SizedBox(height: center ? 0 : 3),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: active || center ? FontWeight.w600 : FontWeight.w500,
                                fontSize: context.fs(9.2),
                                color: active || center ? AppColors.navy : const Color(0xFF8B94A5),
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
