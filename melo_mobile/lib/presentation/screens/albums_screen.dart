import 'package:flutter/material.dart';
import '../widgets/album_card.dart';

/// Screen displaying albums grid in MELO music library.
class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Placeholder mock data for Milestone 4 UI shell verification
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
