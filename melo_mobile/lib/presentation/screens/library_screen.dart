import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/repositories/local_music_repository.dart';
import '../../services/library_indexer_service.dart';
import '../state/player_state_notifier.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/melo_logo.dart';
import 'albums_screen.dart';
import 'artists_screen.dart';
import 'history_screen.dart';
import 'search_screen.dart';
import 'tracks_screen.dart';

/// Cosmic, tabbed home library screen hosting Tracks, Albums, and Artists with full storage scanning.
class LibraryScreen extends StatefulWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;
  final LibraryIndexerService? indexerService;
  final Function(String path)? onScanRequested;

  const LibraryScreen({
    super.key,
    this.repository,
    this.playerNotifier,
    this.indexerService,
    this.onScanRequested,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  bool _isScanning = false;

  Future<void> _autoScanDevice() async {
    setState(() => _isScanning = true);
    try {
      if (widget.indexerService != null) {
        final result = await widget.indexerService!.scanStandardDeviceDirectories();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Auto-scan complete: ${result.newTracksAdded} new tracks added (${result.totalScanned} scanned)',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Auto-scan error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _pickAndScanFiles() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.audio,
      );

      final validPaths = files.map((f) => f.path).whereType<String>().toList();
      if (validPaths.isNotEmpty) {
        setState(() => _isScanning = true);
        if (widget.indexerService != null) {
          final res = await widget.indexerService!.scanPickedFiles(validPaths);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Imported ${res.newTracksAdded} new tracks (${res.totalScanned} selected)'),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File selection error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _pickAndScanFolder() async {
    try {
      final selectedDirectory = await FilePicker.getDirectoryPath();
      if (selectedDirectory != null) {
        setState(() => _isScanning = true);

        if (widget.onScanRequested != null) {
          await widget.onScanRequested!(selectedDirectory);
        } else if (widget.indexerService != null) {
          final res = await widget.indexerService!.scanDirectory(selectedDirectory);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Folder scan complete: ${res.newTracksAdded} new tracks added'),
              ),
            );
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Scan finished: $selectedDirectory')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Directory picker action: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _showImportOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      const MeloLogo(size: 28, isGlowing: false),
                      const SizedBox(width: 12),
                      Text(
                        'Import Local Music',
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.phonelink_setup, color: AppColors.luminousCyan),
                  title: const Text('Auto-Scan Device Storage'),
                  subtitle: const Text('Scans standard Music, Downloads, and Audio folders'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _autoScanDevice();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.audio_file, color: AppColors.neonPink),
                  title: const Text('Select Audio Files'),
                  subtitle: const Text('Pick individual or multiple songs via system file picker'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndScanFiles();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_open, color: AppColors.amberGlow),
                  title: const Text('Select Music Folder'),
                  subtitle: const Text('Scan an entire specific folder tree'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _pickAndScanFolder();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: CosmicBackground(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  floating: true,
                  pinned: true,
                  title: const Row(
                    children: [
                      MeloLogo(size: 28),
                      SizedBox(width: 10),
                      Text(
                        'MELO Library',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                          fontSize: 19,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.history_rounded),
                      tooltip: 'Recently Played',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => HistoryScreen(
                              repository: widget.repository,
                              playerNotifier: widget.playerNotifier,
                            ),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.search_rounded),
                      tooltip: 'Search Library',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => SearchScreen(
                              repository: widget.repository,
                              playerNotifier: widget.playerNotifier,
                            ),
                          ),
                        );
                      },
                    ),
                    if (_isScanning)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.neonPink),
                          ),
                        ),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.add_to_photos_rounded, color: AppColors.primary),
                        tooltip: 'Import Music',
                        onPressed: _showImportOptions,
                      ),
                  ],
                  bottom: TabBar(
                    indicatorColor: AppColors.neonPink,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: const Color(0xFF8E84A3),
                    labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    tabs: const [
                      Tab(text: 'Tracks'),
                      Tab(text: 'Albums'),
                      Tab(text: 'Artists'),
                    ],
                  ),
                ),
              ];
            },
            body: TabBarView(
              children: [
                TracksScreen(
                  repository: widget.repository,
                  playerNotifier: widget.playerNotifier,
                  onImportRequested: _showImportOptions,
                ),
                AlbumsScreen(
                  repository: widget.repository,
                  playerNotifier: widget.playerNotifier,
                  onImportRequested: _showImportOptions,
                ),
                ArtistsScreen(
                  repository: widget.repository,
                  playerNotifier: widget.playerNotifier,
                  onImportRequested: _showImportOptions,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
