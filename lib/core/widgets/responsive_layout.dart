import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme.dart';

class ResponsiveLayout extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTabSelected;
  final Widget body;
  final List<NavigationItem> items;

  const ResponsiveLayout({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.body,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 800;

        if (isWide) {
          // Desktop / Web Wide Layout with Side Navigation Rail
          return Scaffold(
            body: Row(
              children: [
                // Custom Sidebar Navigation
                Container(
                  width: 250,
                  decoration: const BoxDecoration(
                    color: EsportsTheme.surfaceDark,
                    border: Border(right: BorderSide(color: EsportsTheme.border, width: 1.5)),
                  ),
                  child: Column(
                    children: [
                      // Header Logo Area
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                        alignment: Alignment.center,
                        child: Image.asset(
                          'assets/rushup_logo.png',
                          height: 40,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: EsportsTheme.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: EsportsTheme.primary),
                                ),
                                child: const Icon(Icons.flash_on_rounded, color: EsportsTheme.secondary, size: 24),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'RUSHUP',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: EsportsTheme.textPrimary,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      const SizedBox(height: 16),

                      // Navigation list
                      Expanded(
                        child: ListView.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final isSelected = index == currentIndex;

                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: isSelected ? EsportsTheme.primary.withValues(alpha: 0.15) : Colors.transparent,
                                border: Border.all(
                                  color: isSelected ? EsportsTheme.primary.withValues(alpha: 0.3) : Colors.transparent,
                                ),
                              ),
                              child: ListTile(
                                leading: Icon(
                                  item.icon,
                                  color: isSelected ? EsportsTheme.secondary : EsportsTheme.textSecondary,
                                ),
                                title: Text(
                                  item.label.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    color: isSelected ? EsportsTheme.textPrimary : EsportsTheme.textSecondary,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                onTap: () => onTabSelected(index),
                              ),
                            );
                          },
                        ),
                      ),

                      // Footer version Info
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'v2.0.0 Web First',
                          style: TextStyle(color: EsportsTheme.textMuted, fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main Content constrained to 1200px max width
                Expanded(
                  child: Container(
                    color: EsportsTheme.background,
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Mobile Floating Bottom Navigation Layout
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 90),
                  child: body,
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        color: const Color(0xFF151518).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: const Color(0xFF8B5CF6).withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(items.length, (index) {
                          final item = items[index];
                          final isSelected = index == currentIndex;

                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              onTabSelected(index);
                            },
                            behavior: HitTestBehavior.opaque,
                            child: SizedBox(
                              height: 60,
                              width: 65,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      color: isSelected
                                          ? const Color(0xFF8B5CF6).withValues(alpha: 0.15)
                                          : Colors.transparent,
                                    ),
                                    child: Icon(
                                      item.icon,
                                      color: isSelected
                                          ? const Color(0xFFFFB800)
                                          : EsportsTheme.textMuted,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                      color: isSelected ? Colors.white : EsportsTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class NavigationItem {
  final IconData icon;
  final String label;

  const NavigationItem({
    required this.icon,
    required this.label,
  });
}
