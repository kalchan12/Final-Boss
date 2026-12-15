import 'dart:typed_data';

import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared profile avatar displaying a signed private photo when available,
/// falling back cleanly to a tinted initial badge.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.displayName,
    this.avatarPath,
    this.memoryBytes,
    this.accentColor,
    this.borderColor,
    this.borderWidth = 1.25,
    this.size = 44,
    this.circular = true,
    this.showEditBadge = false,
    this.onTap,
    this.tooltip,
  });

  final String displayName;
  final String? avatarPath;
  final Uint8List? memoryBytes;
  final Color? accentColor;
  final Color? borderColor;
  final double borderWidth;
  final double size;
  final bool circular;
  final bool showEditBadge;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = accentColor ?? p.primary;
    final resolvedBorder = borderColor ?? accent.withValues(alpha: 0.35);
    final shape = circular ? BoxShape.circle : BoxShape.rectangle;
    final radius = circular ? null : BorderRadius.circular(AppRadius.card);

    Widget content;
    if (memoryBytes != null && memoryBytes!.isNotEmpty) {
      content = Image.memory(
        memoryBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else if (avatarPath != null && avatarPath!.trim().isNotEmpty) {
      content = _SignedAvatarImage(
        avatarPath: avatarPath!,
        size: size,
        fallback: _InitialFallback(
          displayName: displayName,
          accent: accent,
          size: size,
        ),
      );
    } else {
      content = _InitialFallback(
        displayName: displayName,
        accent: accent,
        size: size,
      );
    }

    Widget box = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        shape: shape,
        borderRadius: radius,
        border: Border.all(color: resolvedBorder, width: borderWidth),
      ),
      child: circular
          ? ClipOval(child: content)
          : ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.card - 1),
              child: content,
            ),
    );

    if (showEditBadge) {
      box = Stack(
        clipBehavior: Clip.none,
        children: [
          box,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: p.surface,
                shape: BoxShape.circle,
                border: Border.all(color: p.border),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 11,
                color: p.primary,
              ),
            ),
          ),
        ],
      );
    }

    if (onTap == null) return box;

    final tappable = Semantics(
      button: true,
      label: tooltip ?? displayName,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(circular ? size : AppRadius.card),
        child: box,
      ),
    );
    return tooltip != null
        ? Tooltip(message: tooltip!, child: tappable)
        : tappable;
  }
}

class _SignedAvatarImage extends ConsumerWidget {
  const _SignedAvatarImage({
    required this.avatarPath,
    required this.size,
    required this.fallback,
  });

  final String avatarPath;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final urlAsync = ref.watch(avatarSignedUrlProvider(avatarPath));
    final url = urlAsync.asData?.value;
    if (url == null || url.isEmpty) return fallback;

    return Image.network(
      url,
      width: size,
      height: size,
      cacheWidth: (size * 2).round(),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _InitialFallback extends StatelessWidget {
  const _InitialFallback({
    required this.displayName,
    required this.accent,
    required this.size,
  });

  final String displayName;
  final Color accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : '?';
    final style = size >= 52 ? AppTextStyles.title : AppTextStyles.subtitle;
    return Center(
      child: Text(initial, style: style.copyWith(color: accent)),
    );
  }
}
