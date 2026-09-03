import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import 'artist_detail_screen.dart';

/// Screen listing artists in MELO music library from Drift database.
class ArtistsScreen extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final VoidCallback? onImportRequested;

  const ArtistsScreen({
    super.key,
    this.repository,
    this.playerNotifier,
    this.onImportRequested,
  });

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<List<Artist>>(
      stream: repository!.watchAllArtists(),
      builder: (context, snapshot) {
        final artists = snapshot.data ?? [];
        if (artists.isEmpty) {
          return _buildEmptyState(context);
        }

        return ListView.builder(
          itemCount: artists.length,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
          itemBuilder: (context, index) {
            final artist = artists[index];
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.transparent,
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.meloPrimaryGradient,
                  ),
                  child: Center(
                    child: Text(
                      artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  artist.name,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                subtitle: Text(
                  artist.bio ?? 'Local Artist',
                  style: const TextStyle(color: Color(0xFF9E94AB), fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right, color: Color(0xFF8E84A3)),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ArtistDetailScreen(
                        artist: artist,
                        repository: repository,
                        playerNotifier: playerNotifier,
                      ),
                    ),
                  );
                },
              ),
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
                Icons.person_pin_circle_rounded,
                size: 44,
                color: AppColors.luminousCyan,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No artists found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Artists will appear automatically once music is scanned and indexed.',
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
}
