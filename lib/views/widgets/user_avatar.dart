import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.displayName,
    required this.avatarPath,
    required this.radius,
    this.showEditBadge = false,
  });

  final String displayName;
  final String? avatarPath;
  final double radius;
  final bool showEditBadge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final diameter = radius * 2;
    final name = displayName.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    final fallbackColor = theme.brightness == Brightness.dark
        ? colorScheme.primaryContainer
        : Color.lerp(colorScheme.primaryContainer, colorScheme.surface, 0.08)!;
    final fallback = Container(
      width: diameter,
      height: diameter,
      color: fallbackColor,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: colorScheme.onPrimaryContainer,
          fontSize: radius * 0.9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget image = fallback;
    if (!kIsWeb && avatarPath != null && avatarPath!.isNotEmpty) {
      try {
        final file = File(avatarPath!);
        if (file.existsSync()) {
          image = Image.file(
            file,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          );
        }
      } on FileSystemException {
        image = fallback;
      } on ArgumentError {
        image = fallback;
      }
    }

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipOval(child: image),
          if (showEditBadge)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: (radius * 0.62).clamp(20.0, 30.0),
                height: (radius * 0.62).clamp(20.0, 30.0),
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.surface, width: 2),
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: radius * 0.34,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
