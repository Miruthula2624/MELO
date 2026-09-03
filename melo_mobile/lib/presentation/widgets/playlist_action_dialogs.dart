import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';

/// Dialog helper functions for playlist creation, renaming, deletion, and track addition.
class PlaylistActionDialogs {
  /// Shows modal dialog to create a new playlist.
  static Future<Playlist?> showCreatePlaylistDialog(
    BuildContext context,
    LocalMusicRepository repository,
  ) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<Playlist>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('New Playlist'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Playlist Name *',
                    hintText: 'e.g. My Favorites',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Playlist name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'e.g. Chill acoustic tracks',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final name = nameController.text.trim();
                  final desc = descController.text.trim();
                  final now = DateTime.now();

                  final id = await repository.createPlaylist(
                    PlaylistsCompanion(
                      name: drift.Value(name),
                      description: desc.isNotEmpty ? drift.Value(desc) : const drift.Value.absent(),
                      createdAt: drift.Value(now),
                      updatedAt: drift.Value(now),
                    ),
                  );

                  final created = Playlist(
                    id: id,
                    name: name,
                    description: desc.isNotEmpty ? desc : null,
                    createdAt: now,
                    updatedAt: now,
                  );

                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(created);
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  /// Shows modal dialog to rename an existing playlist.
  static Future<bool> showRenamePlaylistDialog(
    BuildContext context,
    LocalMusicRepository repository,
    Playlist playlist,
  ) async {
    final nameController = TextEditingController(text: playlist.name);
    final descController = TextEditingController(text: playlist.description ?? '');
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rename Playlist'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Playlist Name *',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Playlist name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final name = nameController.text.trim();
                  final desc = descController.text.trim();
                  await repository.renamePlaylist(
                    playlist.id,
                    name,
                    newDescription: desc.isNotEmpty ? desc : null,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(true);
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  /// Shows confirmation dialog before deleting a playlist.
  static Future<bool> showDeletePlaylistDialog(
    BuildContext context,
    LocalMusicRepository repository,
    Playlist playlist,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Playlist'),
          content: Text('Are you sure you want to delete "${playlist.name}"? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                await repository.deletePlaylist(playlist.id);
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    return confirmed ?? false;
  }

  /// Shows modal bottom sheet to select a playlist to add a track into.
  static Future<void> showAddToPlaylistDialog(
    BuildContext context,
    LocalMusicRepository repository,
    Track track,
  ) async {
    final playlists = await repository.getAllPlaylists();

    if (!context.mounted) return;

    await showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add to Playlist',
                      style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New'),
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        final created = await showCreatePlaylistDialog(context, repository);
                        if (created != null && context.mounted) {
                          await repository.addTrackToPlaylist(
                            PlaylistTracksCompanion(
                              playlistId: drift.Value(created.id),
                              trackId: drift.Value(track.id),
                              position: const drift.Value(0),
                            ),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Added "${track.title}" to "${created.name}"')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  child: Center(
                    child: Text('No custom playlists yet. Tap "New" to create one.'),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (context, index) {
                      final p = playlists[index];
                      return ListTile(
                        leading: const Icon(Icons.playlist_play),
                        title: Text(p.name),
                        subtitle: p.description != null ? Text(p.description!) : null,
                        onTap: () async {
                          final currentTracks = await repository.getPlaylistTracks(p.id);
                          await repository.addTrackToPlaylist(
                            PlaylistTracksCompanion(
                              playlistId: drift.Value(p.id),
                              trackId: drift.Value(track.id),
                              position: drift.Value(currentTracks.length),
                            ),
                          );
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Added "${track.title}" to "${p.name}"')),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
