import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'animated_equalizer.dart';

/// Redesigned, modern track tile featuring artwork, animated equalizer for playing state, and heart favorites.
class TrackTile extends StatelessWidget {
  final String title;
  final String artist;
  final String duration;
  final String? coverArtPath;
  final bool isPlaying;
  final bool isAvailable;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoritePressed;
  final VoidCallback? onMorePressed;
  final Widget? customTrailing;

  const TrackTile({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
    this.coverArtPath,
    this.isPlaying = false,
    this.isAvailable = true,
    this.isFavorite = false,
    this.onTap,
    this.onFavoritePressed,
    this.onMorePressed,
    this.customTrailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasArtwork = coverArtPath != null && File(coverArtPath!).existsSync();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: isPlaying
            ? AppColors.primary.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: isPlaying
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isAvailable ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                // 1. Artwork or Gradient Music Icon
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: hasArtwork ? null : AppColors.meloPrimaryGradient,
                      color: hasArtwork ? null : theme.colorScheme.surfaceContainerHighest,
                    ),
                    child: hasArtwork
                        ? Image.file(
                            File(coverArtPath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _buildFallbackIcon(theme),
                          )
                        : _buildFallbackIcon(theme),
                  ),
                ),
                const SizedBox(width: 12),

                // 2. Title & Artist Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: isPlaying ? FontWeight.w700 : FontWeight.w600,
                          color: isAvailable
                              ? (isPlaying ? AppColors.activePlayer : theme.textTheme.bodyLarge?.color)
                              : theme.disabledColor,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isAvailable ? artist : '$artist � Unavailable',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isAvailable
                              ? (isPlaying ? AppColors.activePlayer.withValues(alpha: 0.8) : const Color(0xFF9E94AB))
                              : theme.disabledColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Trailing (Equalizer, Duration, Favorite, More)
                if (customTrailing != null)
                  customTrailing!
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isPlaying)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: AnimatedEqualizer(
                            isPlaying: true,
                            size: 16,
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Text(
                            duration,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF8E84A3),
                            ),
                          ),
                        ),
                      if (onFavoritePressed != null)
                        IconButton(
                          iconSize: 20,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? AppColors.neonPink : const Color(0xFF8E84A3),
                          ),
                          onPressed: onFavoritePressed,
                        ),
                      IconButton(
                        iconSize: 20,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        icon: const Icon(Icons.more_vert, color: Color(0xFF8E84A3)),
                        onPressed: onMorePressed,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackIcon(ThemeData theme) {
    return Center(
      child: Icon(
        isPlaying ? Icons.graphic_eq : Icons.music_note,
        color: Colors.white.withValues(alpha: 0.9),
        size: 24,
      ),
    );
  }
}
