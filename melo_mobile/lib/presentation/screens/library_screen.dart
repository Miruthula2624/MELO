import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../data/repositories/local_music_repository.dart';
import 'tracks_screen.dart';
import 'albums_screen.dart';
import 'artists_screen.dart';

/// Tabbed library screen hosting Tracks, Albums, and Artists tabs with directory scan trigger.
class LibraryScreen extends StatefulWidget {
  final LocalMusicRepository? repository;
  final Function(String path)? onScanRequested;

  const LibraryScreen({
    super.key,
    this.repository,
    this.onScanRequested,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool _isScanning = false;

  Future<void> _pickAndScanFolder() async {
    try {
      final selectedDirectory = await FilePicker.getDirectoryPath();
      if (selectedDirectory != null) {
        setState(() {
          _isScanning = true;
        });

        if (widget.onScanRequested != null) {
          await widget.onScanRequested!(selectedDirectory);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Scanning complete for: $selectedDirectory'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Directory picker action: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('MELO Library'),
          actions: [
            if (_isScanning)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              IconButton(
                icon: const Icon(Icons.folder_open),
                tooltip: 'Scan Local Music Folder',
                onPressed: _pickAndScanFolder,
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
        body: TabBarView(
          children: [
            TracksScreen(repository: widget.repository),
            AlbumsScreen(repository: widget.repository),
            ArtistsScreen(repository: widget.repository),
          ],
        ),
      ),
    );
  }
}
