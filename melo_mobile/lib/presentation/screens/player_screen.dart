import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/animated_equalizer.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/playback_speed_dialog.dart';
import '../widgets/playlist_action_dialogs.dart' as pad;
import '../widgets/sleep_timer_dialog.dart';
import 'queue_screen.dart';

/// Immersive, luminous Now Playing screen for MELO.
class PlayerScreen extends StatelessWidget {
  final PlayerStateNotifier? notifier;

  const PlayerScreen({super.key, this.notifier});

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (notifier == null) {
      return _buildStaticPlayer(context);
    }

    return ListenableBuilder(
      listenable: notifier!,
      builder: (context, _) {
        final track = notifier!.currentTrack;
        final title = track?.title ?? 'No Track Playing';
        final artist = track != null ? 'Artist ID ${track.artistId ?? "Unknown"}' : 'Local Music';
        final isPlaying = notifier!.isPlaying;
        final position = notifier!.position;
        final duration = notifier!.duration;
        final isShuffle = notifier!.isShuffleMode;
        final repeatMode = notifier!.repeatMode;
        final repo = notifier!.repository;
        final sleepTimer = notifier!.sleepTimer;

        final durationMs = duration.inMilliseconds;
        final positionMs = position.inMilliseconds;
        final maxSlider = durationMs > 0 ? durationMs.toDouble() : 1.0;
        final currentSlider = positionMs.toDouble().clamp(0.0, maxSlider);

        return Scaffold(
          body: CosmicBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  children: [
                    // 1. Top Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Column(
                          children: [
                            Text(
                              'NOW PLAYING',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.5,
                                color: AppColors.primary.withValues(alpha: 0.9),
                              ),
                            ),
                            if (sleepTimer != null && sleepTimer.isActive)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.timer, size: 12, color: AppColors.amberGlow),
                                    const SizedBox(width: 4),
                                    Text(
                                      sleepTimer.isEndOfTrack
                                          ? 'End of track'
                                          : '${sleepTimer.remaining.inMinutes}m left',
                                      style: const TextStyle(fontSize: 11, color: AppColors.amberGlow),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        Row(
                          children: [
                            if (sleepTimer != null)
                              IconButton(
                                icon: Icon(
                                  sleepTimer.isActive ? Icons.timer : Icons.timer_outlined,
                                  color: sleepTimer.isActive ? AppColors.amberGlow : null,
                                  size: 22,
                                ),
                                tooltip: 'Sleep Timer',
                                onPressed: () => showSleepTimerDialog(context, sleepTimer),
                              ),
                            IconButton(
                              icon: const Icon(Icons.queue_music_rounded, size: 24),
                              tooltip: 'Queue',
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => QueueScreen(notifier: notifier),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Spacer(flex: 1),

                    // 2. Large Central Artwork Container with Glow
                    Container(
                      width: MediaQuery.of(context).size.width * 0.76,
                      height: MediaQuery.of(context).size.width * 0.76,
                      decoration: BoxDecoration(
                        gradient: AppColors.meloPrimaryGradient,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: isPlaying ? 0.45 : 0.2),
                            blurRadius: isPlaying ? 36 : 20,
                            spreadRadius: isPlaying ? 2 : 0,
                            offset: const Offset(0, 12),
                          ),
                          BoxShadow(
                            color: AppColors.neonPink.withValues(alpha: isPlaying ? 0.25 : 0.1),
                            blurRadius: 48,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.music_note_rounded,
                          size: 110,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    const Spacer(flex: 1),

                    // 3. Animated Equalizer Waveform & Track Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                artist,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF9E94AB),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (isPlaying)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: AnimatedEqualizer(
                              isPlaying: true,
                              size: 26,
                            ),
                          ),
                        if (track != null && repo != null)
                          _FavoriteButton(
                            repository: repo,
                            trackId: track.id,
                          ),
                        if (track != null && repo != null)
                          IconButton(
                            icon: const Icon(Icons.playlist_add_rounded, size: 26),
                            tooltip: 'Add to Playlist',
                            onPressed: () {
                              pad.PlaylistActionDialogs.showAddToPlaylistDialog(context, repo, track);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 4. Progress Slider & Timestamps
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.neonPink,
                        inactiveTrackColor: const Color(0x33A78BFA),
                        thumbColor: Colors.white,
                        overlayColor: AppColors.neonPink.withValues(alpha: 0.2),
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        trackHeight: 4,
                      ),
                      child: Slider(
                        value: currentSlider,
                        min: 0.0,
                        max: maxSlider,
                        onChanged: (val) {
                          notifier!.seek(Duration(milliseconds: val.toInt()));
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(position),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF8E84A3)),
                          ),
                          Text(
                            _formatDuration(duration),
                            style: const TextStyle(fontSize: 12, color: Color(0xFF8E84A3)),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 1),

                    // 5. Main Controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: isShuffle ? AppColors.neonPink : const Color(0xFF8E84A3),
                            size: 24,
                          ),
                          onPressed: () => notifier!.toggleShuffle(),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 38,
                          ),
                          onPressed: () => notifier!.playPrevious(),
                        ),
                        // Glowing Play/Pause Center Button
                        GestureDetector(
                          onTap: () => notifier!.togglePlayPause(),
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: AppColors.meloPrimaryGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.45),
                                  blurRadius: 20,
                                  spreadRadius: 1,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(
                              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              size: 38,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            size: 38,
                          ),
                          onPressed: () => notifier!.playNext(),
                        ),
                        IconButton(
                          icon: Icon(
                            repeatMode == MeloRepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: repeatMode != MeloRepeatMode.off
                                ? AppColors.neonPink
                                : const Color(0xFF8E84A3),
                            size: 24,
                          ),
                          onPressed: () => notifier!.cycleRepeatMode(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // 6. Playback Speed Chip
                    ActionChip(
                      backgroundColor: const Color(0x1AFFFFFF),
                      side: const BorderSide(color: Color(0x22A78BFA)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      avatar: const Icon(Icons.speed, size: 16, color: AppColors.luminousCyan),
                      label: Text(
                        '${notifier!.playbackSpeed}x Speed',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () => showPlaybackSpeedDialog(context, notifier!),
                    ),
                    const Spacer(flex: 1),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStaticPlayer(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Now Playing'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text('No Track Selected'),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  final LocalMusicRepository repository;
  final int trackId;

  const _FavoriteButton({
    required this.repository,
    required this.trackId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: repository.watchIsFavorite(trackId),
      builder: (context, snapshot) {
        final isFav = snapshot.data ?? false;

        return IconButton(
          icon: Icon(
            isFav ? Icons.favorite : Icons.favorite_border,
            color: isFav ? AppColors.neonPink : null,
            size: 26,
          ),
          onPressed: () async {
            if (isFav) {
              await repository.removeFavorite(trackId);
            } else {
              await repository.addFavorite(
                FavoritesCompanion(
                  trackId: drift.Value(trackId),
                  createdAt: drift.Value(DateTime.now()),
                ),
              );
            }
          },
        );
      },
    );
  }
}
