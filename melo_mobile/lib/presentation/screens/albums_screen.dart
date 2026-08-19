import 'package:flutter/material.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../widgets/album_card.dart';

/// Screen displaying albums grid in MELO music library from Drift database.
class AlbumsScreen extends StatelessWidget {
  final LocalMusicRepository? repository;

  const AlbumsScreen({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return _buildMockGrid();
    }

    return FutureBuilder<List<Album>>(
      future: repository!.getAlbumsByArtist(0), // Fetch all or filter
      builder: (context, snapshot) {
        final albums = snapshot.data ?? [];
        if (albums.isEmpty) {
          return _buildMockGrid();
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.8,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: albums.length,
          itemBuilder: (context, index) {
            final album = albums[index];
            return AlbumCard(
              title: album.title,
              artist: 'Album Artist',
              year: album.releaseYear?.toString(),
            );
          },
        );
      },
    );
  }

  Widget _buildMockGrid() {
    final mockAlbums = [
      {'title': 'Local Anthems', 'artist': 'Sample Artist', 'year': '2024'},
      {'title': 'Acoustic Sessions', 'artist': 'Sound Explorer', 'year': '2023'},
      {'title': 'Night Vibes', 'artist': 'Various Artists', 'year': '2022'},
      {'title': 'Offline Classics', 'artist': 'Local Producer', 'year': '2024'},
    ];

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: mockAlbums.length,
      itemBuilder: (context, index) {
        final album = mockAlbums[index];
        return AlbumCard(
          title: album['title']!,
          artist: album['artist']!,
          year: album['year'],
        );
      },
    );
  }
}
