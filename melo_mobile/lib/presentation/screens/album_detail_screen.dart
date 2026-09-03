import 'dart:io';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/playlist_action_dialogs.dart';
import '../widgets/track_tile.dart';

/// Screen displaying album metadata, cover art, and ordered tracks from Drift database.
class AlbumDetailScreen extends StatelessWidget {
  final Album album;
  final String? artistName;
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const AlbumDetailScreen({
    super.key,
    required this.album,
    this.artistName,
    this.repository,
    this.playerNotifier,
  });

  String _formatDuration(int? durationMs) {
    if (durationMs == null || durationMs <= 0) return '--:--';
    final totalSeconds = durationMs ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _showTrackActions(BuildContext context, Track track) {
    if (repository == null) return;
    final repo = repository!;

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StreamBuilder<bool>(
          stream: repo.watchIsFavorite(track.id),
          builder: (ctx, snapshot) {
            final isFav = snapshot.data ?? false;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.music_note, color: AppColors.primary),
                      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(artistName ?? 'Unknown Artist'),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.playlist_add_rounded, color: AppColors.primary),
                      title: const Text('Add to Playlist'),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        PlaylistActionDialogs.showAddToPlaylistDialog(context, repo, track);
                      },
                    ),
                    ListTile(
                      leading: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? AppColors.neonPink : null,
                      ),
                      title: Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
                      onTap: () async {
                        if (isFav) {
                          await repo.removeFavorite(track.id);
                        } else {
                          await repo.addFavorite(
                            FavoritesCompanion(
                              trackId: drift.Value(track.id),
                              createdAt: drift.Value(DateTime.now()),
                            ),
                          );
                        }
                        if (context.mounted) Navigator.of(ctx).pop();
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.play_arrow_rounded, color: AppColors.luminousCyan),
                      title: const Text('Play Now'),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        playerNotifier?.playTrack(track);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasArtwork = album.coverArtPath != null && File(album.coverArtPath!).existsSync();

    return Scaffold(
      body: CosmicBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  album.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                  ),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (hasArtwork)
                      Image.file(File(album.coverArtPath!), fit: BoxFit.cover)
                    else
                      Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.meloPrimaryGradient,
                        ),
                        child: const Center(
                          child: Icon(Icons.album_rounded, size: 80, color: Colors.white70),
                        ),
                      ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Color(0xE60A0714)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (repository == null)
              const SliverFillRemaining(child: Center(child: Text('Database unavailable')))
            else
              StreamBuilder<List<Track>>(
                stream: repository!.watchTracksByAlbum(album.id),
                builder: (context, snapshot) {
                  final tracks = snapshot.data ?? [];

                  if (tracks.isEmpty) {
                    return const SliverFillRemaining(
                      child: Center(child: Text('No tracks in this album')),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Play / Shuffle Buttons
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: AppColors.meloPrimaryGradient,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                                  label: const Text('Play All', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  onPressed: () {
                                    playerNotifier?.setQueue(tracks, initialIndex: 0);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0x33A78BFA)),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                icon: const Icon(Icons.shuffle_rounded, color: AppColors.neonPink),
                                label: const Text('Shuffle', style: TextStyle(fontWeight: FontWeight.bold)),
                                onPressed: () {
                                  playerNotifier?.setQueue(tracks, initialIndex: 0);
                                  playerNotifier?.toggleShuffle();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ...tracks.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final track = entry.value;
                          final durationStr = _formatDuration(track.durationMs);

                          return TrackTile(
                            title: track.title,
                            artist: artistName ?? 'Unknown Artist',
                            duration: durationStr,
                            isPlaying: playerNotifier?.currentTrack?.id == track.id,
                            onTap: () {
                              playerNotifier?.setQueue(tracks, initialIndex: idx);
                            },
                            onMorePressed: () => _showTrackActions(context, track),
                          );
                        }),
                      ]),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
