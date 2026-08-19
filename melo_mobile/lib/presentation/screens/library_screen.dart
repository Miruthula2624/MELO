import 'package:flutter/material.dart';
import 'tracks_screen.dart';
import 'albums_screen.dart';
import 'artists_screen.dart';

/// Tabbed library screen hosting Tracks, Albums, and Artists tabs.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('MELO Library'),
          actions: [
            IconButton(
              icon: const Icon(Icons.folder_open),
              tooltip: 'Scan Local Music Folder',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Local music folder scanner will be added in Milestone 5'),
                  ),
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tracks'),
              Tab(text: 'Albums'),
              Tab(text: 'Artists'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            TracksScreen(),
            AlbumsScreen(),
            ArtistsScreen(),
          ],
        ),
      ),
    );
  }
}
