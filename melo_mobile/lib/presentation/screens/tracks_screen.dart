import 'package:flutter/material.dart';
import '../widgets/track_tile.dart';

/// Screen listing local tracks in MELO music library.
class TracksScreen extends StatelessWidget {
  const TracksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Placeholder mock data for Milestone 4 UI shell verification
    final mockTracks = [
      {'title': 'Local Symphony No. 5', 'artist': 'Sample Artist', 'duration': '3:45'},
      {'title': 'Acoustic Journey', 'artist': 'Sound Explorer', 'duration': '4:12'},
      {'title': 'Midnight Groove', 'artist': 'Sample Artist', 'duration': '2:58'},
      {'title': 'Offline Beats', 'artist': 'Local Producer', 'duration': '5:01'},
    ];

    return ListView.builder(
      itemCount: mockTracks.length,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemBuilder: (context, index) {
        final track = mockTracks[index];
        return TrackTile(
          title: track['title']!,
          artist: track['artist']!,
          duration: track['duration']!,
          isPlaying: index == 0,
        );
      },
    );
  }
}
