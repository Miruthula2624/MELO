import 'package:flutter/material.dart';

/// Screen listing artists in MELO music library.
class ArtistsScreen extends StatelessWidget {
  const ArtistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
