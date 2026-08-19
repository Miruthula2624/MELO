import 'package:flutter/material.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';

/// Screen listing artists in MELO music library from Drift database.
class ArtistsScreen extends StatelessWidget {
  final LocalMusicRepository? repository;

  const ArtistsScreen({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return _buildMockList(context);
    }

    return FutureBuilder<List<Artist>>(
      future: repository!.getAllArtists(),
      builder: (context, snapshot) {
        final artists = snapshot.data ?? [];
        if (artists.isEmpty) {
          return _buildMockList(context);
        }

        final theme = Theme.of(context);
        return ListView.builder(
          itemCount: artists.length,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemBuilder: (context, index) {
            final artist = artists[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Icon(
                  Icons.person,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              title: Text(artist.name),
              subtitle: Text(artist.bio ?? 'Local Artist'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {},
            );
          },
        );
      },
    );
  }

  Widget _buildMockList(BuildContext context) {
    final mockArtists = [
      {'name': 'Sample Artist', 'tracks': '12 tracks'},
      {'name': 'Sound Explorer', 'tracks': '8 tracks'},
      {'name': 'Local Producer', 'tracks': '15 tracks'},
    ];

    final theme = Theme.of(context);

    return ListView.builder(
      itemCount: mockArtists.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        final artist = mockArtists[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.person,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          title: Text(artist['name']!),
          subtitle: Text(artist['tracks']!),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {},
        );
      },
    );
  }
}
