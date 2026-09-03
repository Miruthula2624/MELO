import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/album_card.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/playlist_action_dialogs.dart';
import '../widgets/track_tile.dart';
import 'album_detail_screen.dart';

/// Screen displaying artist profile, discography albums, and tracks from Drift database.
class ArtistDetailScreen extends StatelessWidget {
  final Artist artist;
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const ArtistDetailScreen({
    super.key,
    required this.artist,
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
                      subtitle: Text(artist.name),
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
    return Scaffold(
      body: CosmicBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 220,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  artist.name,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        gradient: AppColors.meloPrimaryGradient,
                      ),
                      child: Center(
                        child: CircleAvatar(
                          radius: 46,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          child: Text(
                            artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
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
            else ...[
              // Discography Section
              StreamBuilder<List<Album>>(
                stream: repository!.watchAllAlbums(),
                builder: (context, snapshot) {
                  final albums = snapshot.data ?? [];
                  if (albums.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

                  return SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                          child: Text(
                            'DISCOGRAPHY',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: Color(0xFF8E84A3)),
                          ),
                        ),
                        SizedBox(
                          height: 190,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: albums.length,
                            itemBuilder: (context, index) {
                              final album = albums[index];
                              return Container(
                                width: 140,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                child: AlbumCard(
                                  title: album.title,
                                  artist: artist.name,
                                  year: album.releaseYear?.toString(),
                                  coverArtPath: album.coverArtPath,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => AlbumDetailScreen(
                                          album: album,
                                          artistName: artist.name,
                                          repository: repository,
                                          playerNotifier: playerNotifier,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              // Tracks Section
              StreamBuilder<List<Track>>(
                stream: repository!.watchTracksByArtist(artist.id),
                builder: (context, snapshot) {
                  final tracks = snapshot.data ?? [];

                  if (tracks.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: Text('No tracks by this artist')),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                          child: Text(
                            'SONGS',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1, color: Color(0xFF8E84A3)),
                          ),
                        ),
                        ...tracks.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final track = entry.value;
                          final durationStr = _formatDuration(track.durationMs);

                          return TrackTile(
                            title: track.title,
                            artist: artist.name,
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
          ],
        ),
      ),
    );
  }
}
