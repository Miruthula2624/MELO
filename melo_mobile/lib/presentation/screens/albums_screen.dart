import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/album_card.dart';
import 'album_detail_screen.dart';

/// Screen displaying albums grid in MELO music library from Drift database.
class AlbumsScreen extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final VoidCallback? onImportRequested;

  const AlbumsScreen({
    super.key,
    this.repository,
    this.playerNotifier,
    this.onImportRequested,
  });

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return _buildMockGrid();
    }

    return StreamBuilder<List<Album>>(
      stream: repository!.watchAllAlbums(),
      builder: (context, snapshot) {
        final albums = snapshot.data ?? [];
        if (albums.isEmpty) {
          return _buildEmptyState(context);
        }

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.78,
            crossAxisSpacing: 16,
            mainAxisSpacing: 20,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            return AlbumCard(
              title: album.title,
              artist: 'Local Album',
              year: album.releaseYear?.toString(),
              coverArtPath: album.coverArtPath,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AlbumDetailScreen(
                      album: album,
                      artistName: 'Local Album',
                      repository: repository,
                      playerNotifier: playerNotifier,
                    ),
                  ),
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
                Icons.album_rounded,
                size: 44,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No albums found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Albums will appear automatically once music is scanned and indexed.',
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

  Widget _buildMockGrid() {
    return const SizedBox.shrink();
  }
}
