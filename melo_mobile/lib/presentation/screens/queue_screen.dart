import 'package:flutter/material.dart';
import '../state/player_state_notifier.dart';
import '../widgets/track_tile.dart';

/// Screen displaying current playback queue in MELO connected to PlayerStateNotifier.
class QueueScreen extends StatelessWidget {
  final PlayerStateNotifier? notifier;

  const QueueScreen({super.key, this.notifier});

  @override
  Widget build(BuildContext context) {
    if (notifier == null) {
      return _buildStaticQueue();
    }

    return ListenableBuilder(
      listenable: notifier!,
      builder: (context, _) {
        final queue = notifier!.queue;
        final activeIndex = notifier!.currentIndex;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Playback Queue'),
          ),
          body: queue.isEmpty
              ? const Center(child: Text('Queue is empty'))
              : ReorderableListView.builder(
                  itemCount: queue.length,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  onReorderItem: (oldIndex, newIndex) {
                    notifier!.reorderQueue(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final track = queue[index];
                    final durationStr = track.durationMs != null
                        ? '${(track.durationMs! / 60000).floor()}:${((track.durationMs! % 60000) / 1000).floor().toString().padLeft(2, '0')}'
                        : '--:--';

                    return TrackTile(
                      key: ValueKey(track.id),
                      title: track.title,
                      artist: 'Artist ID ${track.artistId ?? "Unknown"}',
                      duration: durationStr,
                      isPlaying: index == activeIndex,
                      isAvailable: track.isAvailable,
                    );
                  },
                ),
        );
      },
    );
  }

  Widget _buildStaticQueue() {
    final mockQueue = [
      {'title': 'Local Symphony No. 5', 'artist': 'Sample Artist', 'duration': '3:45'},
      {'title': 'Acoustic Journey', 'artist': 'Sound Explorer', 'duration': '4:12'},
      {'title': 'Midnight Groove', 'artist': 'Sample Artist', 'duration': '2:58'},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playback Queue'),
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
