import 'package:flutter/material.dart';
import '../theme/theme.dart';

class AppAvatar extends StatelessWidget {
  final String avatarId;
  final double radius;
  final VoidCallback? onTap;

  const AppAvatar({
    super.key,
    required this.avatarId,
    this.radius = 24,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget avatarChild;

    // Check if the avatarId represents our local avatar webp bundle
    if (avatarId.startsWith('avatar (')) {
      avatarChild = Image.asset(
        'assets/avatar/$avatarId.webp',
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: EsportsTheme.surfaceLight,
            child: Icon(Icons.person, size: radius, color: EsportsTheme.textSecondary),
          );
        },
      );
    } else if (avatarId.isNotEmpty && avatarId.startsWith('http')) {
      avatarChild = Image.network(
        avatarId,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: EsportsTheme.surfaceLight,
            child: Icon(Icons.person, size: radius, color: EsportsTheme.textSecondary),
          );
        },
      );
    } else {
      // Fallback default local avatar: avatar (1)
      avatarChild = Image.asset(
        'assets/avatar/avatar (1).webp',
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: EsportsTheme.surfaceLight,
            child: Icon(Icons.person, size: radius, color: EsportsTheme.textSecondary),
          );
        },
      );
    }

    Widget avatarWidget = CircleAvatar(
      radius: radius,
      backgroundColor: EsportsTheme.primary.withValues(alpha: 0.15),
      child: ClipOval(
        child: avatarChild,
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: avatarWidget,
      );
    }

    return avatarWidget;
  }
}
