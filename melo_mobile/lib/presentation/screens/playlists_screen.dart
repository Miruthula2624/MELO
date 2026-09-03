import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/playlist_action_dialogs.dart';
import 'playlist_detail_screen.dart';

/// Screen listing user playlists and Favorites in MELO with rich visual cards.
class PlaylistsScreen extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const PlaylistsScreen({
    super.key,
    this.repository,
    this.playerNotifier,
  });

  void _openPlaylistDetail(BuildContext context, {Playlist? playlist, bool isFavorites = false}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PlaylistDetailScreen(
          playlist: playlist,
          isFavorites: isFavorites,
          repository: repository,
          playerNotifier: playerNotifier,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = repository;

    return Scaffold(
      body: CosmicBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              pinned: true,
              title: const Text(
                'Playlists',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_rounded, color: AppColors.primary, size: 28),
                  tooltip: 'New Playlist',
                  onPressed: repo == null
                      ? null
                      : () async {
                          final created = await PlaylistActionDialogs.showCreatePlaylistDialog(context, repo);
                          if (created != null && context.mounted) {
                            _openPlaylistDetail(context, playlist: created);
                          }
                        },
                ),
              ],
            ),
            if (repo == null)
              const SliverFillRemaining(
                child: Center(child: Text('Database unavailable')),
              )
            else
              StreamBuilder<List<Track>>(
                stream: repo.watchFavoriteTracks(),
                builder: (context, favSnapshot) {
                  final favoriteCount = favSnapshot.data?.length ?? 0;

                  return StreamBuilder<List<Playlist>>(
                    stream: repo.watchAllPlaylists(),
                    builder: (context, playlistSnapshot) {
                      final playlists = playlistSnapshot.data ?? [];

                      return SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            // 1. Favorites Super Card
                            Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF7C3AED), Color(0xFFE11D48)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.neonPink.withValues(alpha: 0.3),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => _openPlaylistDetail(context, isFavorites: true),
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(alpha: 0.2),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.favorite_rounded,
                                            color: Colors.white,
                                            size: 28,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Favorites',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 18,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '$favoriteCount song${favoriteCount == 1 ? '' : 's'}',
                                                style: TextStyle(
                                                  color: Colors.white.withValues(alpha: 0.8),
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.play_circle_fill_rounded,
                                          color: Colors.white,
                                          size: 40,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // 2. Custom User Playlists
                            if (playlists.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 72,
                                        height: 72,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: AppColors.meloCosmicCardGradient,
                                          border: Border.all(color: const Color(0x33A78BFA)),
                                        ),
                                        child: const Icon(
                                          Icons.queue_music_rounded,
                                          size: 36,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      const Text(
                                        'Create your first playlist',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Organize your favorite music into custom mixes.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Color(0xFF8E84A3), fontSize: 13),
                                      ),
                                      const SizedBox(height: 20),
                                      FilledButton.icon(
                                        icon: const Icon(Icons.add_rounded),
                                        label: const Text('New Playlist'),
                                        onPressed: () => PlaylistActionDialogs.showCreatePlaylistDialog(context, repo),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                child: Text(
                                  'YOUR MIXES (${playlists.length})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                    color: Color(0xFF8E84A3),
                                  ),
                                ),
                              ),
                              ...playlists.map((p) => _PlaylistRow(
                                    playlist: p,
                                    repository: repo,
                                    onTap: () => _openPlaylistDetail(context, playlist: p),
                                  )),
                            ],
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  final Playlist playlist;
  final LocalMusicRepository repository;
  final VoidCallback onTap;

  const _PlaylistRow({
    required this.playlist,
    required this.repository,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Track>>(
      stream: repository.watchPlaylistTracks(playlist.id),
      builder: (context, snapshot) {
        final trackCount = snapshot.data?.length ?? 0;

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0x0FFFFFFF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x18FFFFFF)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            leading: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: AppColors.meloPrimaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.playlist_play_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            title: Text(
              playlist.name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: Text(
              playlist.description != null && playlist.description!.isNotEmpty
                  ? '${playlist.description} � $trackCount track${trackCount == 1 ? '' : 's'}'
                  : '$trackCount track${trackCount == 1 ? '' : 's'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF8E84A3)),
            ),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Color(0xFF8E84A3)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (value) async {
                if (value == 'rename') {
                  await PlaylistActionDialogs.showRenamePlaylistDialog(context, repository, playlist);
                } else if (value == 'delete') {
                  await PlaylistActionDialogs.showDeletePlaylistDialog(context, repository, playlist);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Text('Rename'),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete', style: TextStyle(color: Colors.redAccent)),
                ),
              ],
            ),
            onTap: onTap,
          ),
        );
      },
    );
  }
}
