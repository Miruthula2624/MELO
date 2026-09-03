import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../state/player_state_notifier.dart';
import 'animated_equalizer.dart';

/// Floating, translucent Now Playing bar with progress indicator and playback controls.
class NowPlayingBar extends StatelessWidget {
  final String title;
  final String artist;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onPlayPauseToggle;
  final PlayerStateNotifier? notifier;

  const NowPlayingBar({
    super.key,
    this.title = '',
    this.artist = '',
    this.isPlaying = false,
    this.onTap,
    this.onPlayPauseToggle,
    this.notifier,
  });

  @override
  Widget build(BuildContext context) {
    if (notifier != null) {
      return ListenableBuilder(
        listenable: notifier!,
        builder: (context, _) {
          final track = notifier!.currentTrack;
          if (track == null && notifier!.queue.isEmpty) {
            return const SizedBox.shrink();
          }

          final displayTitle = track?.title ?? (title.isNotEmpty ? title : 'MELO Music');
          final displayArtist = track != null
              ? 'Artist ID ${track.artistId ?? "Unknown"}'
              : (artist.isNotEmpty ? artist : 'Select a track to play');
          final activeIsPlaying = notifier!.isPlaying;
          final progress = notifier!.progressPercentage;

          return _buildContent(
            context: context,
            displayTitle: displayTitle,
            displayArtist: displayArtist,
            activeIsPlaying: activeIsPlaying,
            progress: progress,
            onToggle: () => notifier!.togglePlayPause(),
            onNext: () => notifier!.playNext(),
          );
        },
      );
    }

    if (title.isEmpty) return const SizedBox.shrink();

    return _buildContent(
      context: context,
      displayTitle: title,
      displayArtist: artist,
      activeIsPlaying: isPlaying,
      progress: 0.0,
      onToggle: onPlayPauseToggle,
      onNext: null,
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required String displayTitle,
    required String displayArtist,
    required bool activeIsPlaying,
    required double progress,
    required VoidCallback? onToggle,
    required VoidCallback? onNext,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xE618112E) : Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0x33A78BFA) : const Color(0x228B5CF6),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? AppColors.primary.withValues(alpha: 0.25)
                : Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            spreadRadius: -2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Linear Progress Track
            LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 2.5,
              backgroundColor: Colors.transparent,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.neonPink),
            ),
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    // Artwork Thumbnail with animated equalizer overlay
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppColors.meloPrimaryGradient,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: activeIsPlaying
                            ? const AnimatedEqualizer(
                                isPlaying: true,
                                size: 20,
                                color: Colors.white,
                              )
                            : const Icon(
                                Icons.music_note,
                                color: Colors.white,
                                size: 22,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title & Artist
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayTitle,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayArtist,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF9E94AB),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Controls
                    IconButton(
                      icon: Icon(
                        activeIsPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                        size: 36,
                        color: AppColors.primary,
                      ),
                      onPressed: onToggle,
                    ),
                    if (onNext != null)
                      IconButton(
                        icon: const Icon(
                          Icons.skip_next_rounded,
                          size: 26,
                          color: Color(0xFF9E94AB),
                        ),
                        onPressed: onNext,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
