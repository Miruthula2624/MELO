import 'package:flutter/material.dart';

/// Screen listing user playlists in MELO.
class PlaylistsScreen extends StatelessWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mockPlaylists = [
      {'name': 'Favorites', 'count': '24 tracks'},
      {'name': 'Workout Mix', 'count': '15 tracks'},
      {'name': 'Chill & Relax', 'count': '30 tracks'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView.builder(
        itemCount: mockPlaylists.length,
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemBuilder: (context, index) {
          final playlist = mockPlaylists[index];
          return ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                index == 0 ? Icons.favorite : Icons.playlist_play,
                color: index == 0 ? Colors.redAccent : theme.colorScheme.primary,
              ),
            ),
            title: Text(playlist['name']!),
            subtitle: Text(playlist['count']!),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          );
        },
      ),
    );
  }
}
