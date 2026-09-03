import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/playlist_action_dialogs.dart';
import '../widgets/track_tile.dart';

/// Screen listing tracks in MELO music library from Drift database with artwork, favorites, and queue actions.
class TracksScreen extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final VoidCallback? onImportRequested;

  const TracksScreen({
    super.key,
    this.repository,
    this.playerNotifier,
    this.onImportRequested,
  });

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return _buildMockList();
    }

    return StreamBuilder<List<Track>>(
      stream: repository!.watchAllTracks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          );
        }

        final tracks = snapshot.data ?? [];
        if (tracks.isEmpty) {
          return _buildEmptyState(context);
        }

        return ListView.builder(
          itemCount: tracks.length,
          padding: const EdgeInsets.only(top: 8, bottom: 80),
          itemBuilder: (context, index) {
            final track = tracks[index];
            final durationStr = track.durationMs != null
                ? '${(track.durationMs! / 60000).floor()}:${((track.durationMs! % 60000) / 1000).floor().toString().padLeft(2, '0')}'
                : '--:--';

            final isPlaying = playerNotifier?.currentTrack?.id == track.id &&
                (playerNotifier?.isPlaying ?? false);

            return StreamBuilder<bool>(
              stream: repository!.watchIsFavorite(track.id),
              builder: (context, favSnap) {
                final isFav = favSnap.data ?? false;

                return TrackTile(
                  title: track.title,
                  artist: 'Artist ID ${track.artistId ?? "Unknown"}',
                  duration: durationStr,
                  isPlaying: isPlaying,
                  isAvailable: track.isAvailable,
                  isFavorite: isFav,
                  onTap: () {
                    if (playerNotifier != null) {
                      playerNotifier!.setQueue(tracks, initialIndex: index);
                    }
                  },
                  onFavoritePressed: () async {
                    if (isFav) {
                      await repository!.removeFavorite(track.id);
                    } else {
                      await repository!.addFavorite(
                        FavoritesCompanion(
                          trackId: drift.Value(track.id),
                          createdAt: drift.Value(DateTime.now()),
                        ),
                      );
                    }
                  },
                  onMorePressed: () {
                    _showTrackActions(context, track);
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 48),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.meloCosmicCardGradient,
                border: Border.all(color: const Color(0x33A78BFA), width: 1.5),
              ),
              child: const Icon(
                Icons.music_note_rounded,
                size: 44,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your music starts here',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Scan your device and bring your music into MELO.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.65),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                gradient: AppColors.meloPrimaryGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: onImportRequested,
                icon: const Icon(Icons.add_to_photos_rounded, color: Colors.white),
                label: const Text(
                  'Scan / Import Music',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTrackActions(BuildContext context, Track track) {
    if (repository == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.playlist_add, color: AppColors.primary),
                title: const Text('Add to Playlist'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  PlaylistActionDialogs.showAddToPlaylistDialog(
                    context,
                    repository!,
                    track,
                  );
                },
              ),
              StreamBuilder<bool>(
                stream: repository!.watchIsFavorite(track.id),
                builder: (context, snapshot) {
                  final isFav = snapshot.data ?? false;
                  return ListTile(
                    leading: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? AppColors.neonPink : null,
                    ),
                    title: Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      if (isFav) {
                        await repository!.removeFavorite(track.id);
                      } else {
                        await repository!.addFavorite(
                          FavoritesCompanion(
                            trackId: drift.Value(track.id),
                            createdAt: drift.Value(DateTime.now()),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.play_arrow_rounded, color: AppColors.luminousCyan),
                title: const Text('Play Track'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  playerNotifier?.playTrack(track);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMockList() {
    final mockTracks = [
      {'title': 'Track Item 1', 'artist': 'Artist 1', 'duration': '3:45'},
      {'title': 'Track Item 2', 'artist': 'Artist 2', 'duration': '4:12'},
    ];

    return ListView.builder(
      itemCount: mockTracks.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        final track = mockTracks[index];
        return TrackTile(
          title: track['title']!,
          artist: track['artist']!,
          duration: track['duration']!,
          isPlaying: index == 0,
        );
      },
    );
  }
}
