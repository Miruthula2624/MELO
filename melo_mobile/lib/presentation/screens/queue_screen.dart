import 'package:flutter/material.dart';
import '../widgets/track_tile.dart';

/// Screen displaying current playback queue in MELO.
class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final mockQueue = [
      {'title': 'Local Symphony No. 5', 'artist': 'Sample Artist', 'duration': '3:45'},
      {'title': 'Acoustic Journey', 'artist': 'Sound Explorer', 'duration': '4:12'},
      {'title': 'Midnight Groove', 'artist': 'Sample Artist', 'duration': '2:58'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playback Queue'),
        actions: [
          TextButton(
            onPressed: () {},
            child: const Text('Clear'),
          ),
        ],
      ),
      body: ReorderableListView.builder(
        itemCount: mockQueue.length,
        padding: const EdgeInsets.symmetric(vertical: 8),
        onReorderItem: (oldIndex, newIndex) {},
        itemBuilder: (context, index) {
          final track = mockQueue[index];
          return TrackTile(
            key: ValueKey(track['title']),
            title: track['title']!,
            artist: track['artist']!,
            duration: track['duration']!,
            isPlaying: index == 0,
          );
        },
      ),
    );
  }
}
