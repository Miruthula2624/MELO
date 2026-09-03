import 'package:flutter/material.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/playlist_action_dialogs.dart';
import '../widgets/track_tile.dart';

/// Screen displaying playlist tracks with playback, reordering, and removal actions.
class PlaylistDetailScreen extends StatefulWidget {
  final Playlist? playlist;
  final bool isFavorites;
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const PlaylistDetailScreen({
    super.key,
    this.playlist,
    this.isFavorites = false,
    this.repository,
    this.playerNotifier,
  });

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  late String _currentTitle;
  String? _currentDescription;

  @override
  void initState() {
    super.initState();
    _currentTitle = widget.isFavorites ? 'Favorites' : (widget.playlist?.name ?? 'Playlist');
    _currentDescription = widget.isFavorites ? 'Your favorited local tracks' : widget.playlist?.description;
  }

  void _playAll(List<Track> tracks) {
    if (tracks.isEmpty || widget.playerNotifier == null) return;
    widget.playerNotifier!.setQueue(tracks, initialIndex: 0);
  }

  void _shuffleAll(List<Track> tracks) {
    if (tracks.isEmpty || widget.playerNotifier == null) return;
    widget.playerNotifier!.setQueue(tracks, initialIndex: 0);
    if (!widget.playerNotifier!.isShuffleMode) {
      widget.playerNotifier!.toggleShuffle();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = widget.repository;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTitle),
        actions: [
          if (!widget.isFavorites && widget.playlist != null && repo != null)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'rename') {
                  final renamed = await PlaylistActionDialogs.showRenamePlaylistDialog(
                    context,
                    repo,
                    widget.playlist!,
                  );
                  if (renamed && mounted) {
                    final updatedList = await repo.getAllPlaylists();
                    final updated = updatedList.firstWhere(
                      (p) => p.id == widget.playlist!.id,
                      orElse: () => widget.playlist!,
                    );
                    setState(() {
                      _currentTitle = updated.name;
                      _currentDescription = updated.description;
                    });
                  }
                } else if (value == 'delete') {
                  final deleted = await PlaylistActionDialogs.showDeletePlaylistDialog(
                    context,
                    repo,
                    widget.playlist!,
                  );
                  if (deleted == true && mounted) {
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  }
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 12),
                      Text('Rename Playlist'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.redAccent),
                      SizedBox(width: 12),
                      Text('Delete Playlist', style: TextStyle(color: Colors.redAccent)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: repo == null
          ? const Center(child: Text('Database unavailable'))
          : StreamBuilder<List<Track>>(
              stream: widget.isFavorites
                  ? repo.watchFavoriteTracks()
                  : (widget.playlist != null ? repo.watchPlaylistTracks(widget.playlist!.id) : Stream.value([])),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final tracks = snapshot.data ?? [];

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                color: widget.isFavorites
                                    ? Colors.redAccent.withValues(alpha: 0.15)
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                widget.isFavorites ? Icons.favorite : Icons.queue_music,
                                size: 64,
                                color: widget.isFavorites ? Colors.redAccent : theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _currentTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (_currentDescription != null && _currentDescription!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                _currentDescription!,
                                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              '${tracks.length} track${tracks.length == 1 ? '' : 's'}',
                              style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed: tracks.isNotEmpty ? () => _playAll(tracks) : null,
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('Play'),
                                ),
                                const SizedBox(width: 12),
                                OutlinedButton.icon(
                                  onPressed: tracks.isNotEmpty ? () => _shuffleAll(tracks) : null,
                                  icon: const Icon(Icons.shuffle),
                                  label: const Text('Shuffle'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (tracks.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  widget.isFavorites ? Icons.favorite_border : Icons.music_off,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  widget.isFavorites
                                      ? 'No favorite tracks yet.\nTap the heart icon on any track to add it here.'
                                      : 'No tracks in this playlist.\nAdd tracks from the track list options.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (widget.isFavorites)
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final track = tracks[index];
                            return _buildTrackRow(track, index, tracks, repo);
                          },
                          childCount: tracks.length,
                        ),
                      )
                    else
                      SliverReorderableList(
                        itemCount: tracks.length,
                        onReorderItem: (oldIndex, newIndex) async {
                          if (widget.playlist != null) {
                            await repo.reorderPlaylistTracks(widget.playlist!.id, oldIndex, newIndex);
                          }
                        },
                        itemBuilder: (context, index) {
                          final track = tracks[index];
                          return ReorderableDelayedDragStartListener(
                            key: ValueKey(track.id),
                            index: index,
                            child: _buildTrackRow(track, index, tracks, repo),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildTrackRow(Track track, int index, List<Track> allTracks, LocalMusicRepository repo) {
    return ListenableBuilder(
      listenable: widget.playerNotifier ?? ChangeNotifier(),
      builder: (context, _) {
        final isCurrent = widget.playerNotifier?.currentTrack?.id == track.id;
        final isPlaying = isCurrent && (widget.playerNotifier?.isPlaying ?? false);

        return Dismissible(
          key: ValueKey('dismiss_${track.id}_$index'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            color: Colors.redAccent,
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) async {
            if (widget.isFavorites) {
              await repo.removeFavorite(track.id);
            } else if (widget.playlist != null) {
              await repo.removeTrackFromPlaylist(widget.playlist!.id, track.id);
            }
          },
          child: TrackTile(
            title: track.title,
            artist: 'Artist ID ${track.artistId ?? "Unknown"}',
            duration: _formatMs(track.durationMs),
            isPlaying: isPlaying,
            isAvailable: track.isAvailable,
            onTap: () {
              widget.playerNotifier?.setQueue(allTracks, initialIndex: index);
            },
            onMorePressed: () => _showTrackMenu(context, track, repo),
          ),
        );
      },
    );
  }

  void _showTrackMenu(BuildContext context, Track track, LocalMusicRepository repo) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: const Text('Add to another playlist'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  PlaylistActionDialogs.showAddToPlaylistDialog(context, repo, track);
                },
              ),
              if (widget.isFavorites)
                ListTile(
                  leading: const Icon(Icons.favorite, color: Colors.redAccent),
                  title: const Text('Remove from Favorites'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await repo.removeFavorite(track.id);
                  },
                )
              else if (widget.playlist != null)
                ListTile(
                  leading: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                  title: const Text('Remove from this playlist'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await repo.removeTrackFromPlaylist(widget.playlist!.id, track.id);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  String _formatMs(int? ms) {
    if (ms == null || ms == 0) return '0:00';
    final totalSeconds = (ms / 1000).round();
    final minutes = totalSeconds ~/ 60;
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
