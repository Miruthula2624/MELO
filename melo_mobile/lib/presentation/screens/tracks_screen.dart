import 'package:flutter/material.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../widgets/track_tile.dart';

/// Screen listing tracks in MELO music library from Drift database.
class TracksScreen extends StatelessWidget {
  final LocalMusicRepository? repository;

  const TracksScreen({super.key, this.repository});

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return _buildMockList();
    }

    return FutureBuilder<List<Track>>(
      future: repository!.getAllTracks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final tracks = snapshot.data ?? [];
        if (tracks.isEmpty) {
          return _buildMockList();
        }

        return ListView.builder(
          itemCount: tracks.length,
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemBuilder: (context, index) {
            final track = tracks[index];
            final durationStr = track.durationMs != null
                ? '${(track.durationMs! / 60000).floor()}:${((track.durationMs! % 60000) / 1000).floor().toString().padLeft(2, '0')}'
                : '--:--';

            return TrackTile(
              title: track.title,
              artist: 'Track ${track.id}',
              duration: durationStr,
              isPlaying: index == 0,
              isAvailable: track.isAvailable,
            );
          },
        );
      },
    );
  }

  Widget _buildMockList() {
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
