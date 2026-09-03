import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/playlist_action_dialogs.dart';
import '../widgets/track_tile.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';
import 'playlist_detail_screen.dart';

/// Full-featured offline search screen querying local Drift database with rich results.
class SearchScreen extends StatefulWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const SearchScreen({
    super.key,
    this.repository,
    this.playerNotifier,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  SearchResult _searchResult = const SearchResult();
  bool _isLoading = false;
  String _currentQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    final clean = query.trim();
    setState(() {
      _currentQuery = clean;
    });

    if (clean.isEmpty) {
      setState(() {
        _searchResult = const SearchResult();
        _isLoading = false;
      });
      return;
    }

    if (widget.repository == null) return;

    setState(() {
      _isLoading = true;
    });

    final result = await widget.repository!.searchLibrary(clean);

    if (mounted) {
      setState(() {
        _searchResult = result;
        _isLoading = false;
      });
    }
  }

  String _formatMs(int? ms) {
    if (ms == null || ms == 0) return '--:--';
    final minutes = (ms / 60000).floor();
    final seconds = ((ms % 60000) / 1000).floor().toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;

    return Scaffold(
      body: CosmicBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Search Input Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0x1AFFFFFF),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0x33A78BFA)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: false,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Search songs, artists, albums...',
                      hintStyle: const TextStyle(color: Color(0xFF8E84A3), fontSize: 14),
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              onPressed: () {
                                _searchController.clear();
                                _performSearch('');
                              },
                            )
                          : null,
                    ),
                    onChanged: _performSearch,
                  ),
                ),
              ),
              Expanded(
                child: _buildBody(repo),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(LocalMusicRepository? repo) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      );
    }

    if (_currentQuery.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.meloCosmicCardGradient,
                  border: Border.all(color: const Color(0x33A78BFA)),
                ),
                child: const Icon(Icons.search_rounded, size: 36, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                'Search your library',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Find songs, albums, and artists instantly offline.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8E84A3), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    if (_searchResult.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off_rounded, size: 56, color: Color(0xFF8E84A3)),
              const SizedBox(height: 16),
              Text(
                'No results for "$_currentQuery"',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Try searching with another word or artist name.',
                style: TextStyle(color: Color(0xFF8E84A3), fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
      children: [
        // --- TRACKS ---
        if (_searchResult.tracks.isNotEmpty) ...[
          _buildSectionHeader('TRACKS (${_searchResult.tracks.length})'),
          ..._searchResult.tracks.map((track) {
            final isPlaying = widget.playerNotifier?.currentTrack?.id == track.id;
            return TrackTile(
              title: track.title,
              artist: 'Artist ID ${track.artistId ?? "Unknown"}',
              duration: _formatMs(track.durationMs),
              isPlaying: isPlaying,
              isAvailable: track.isAvailable,
              onTap: () {
                widget.playerNotifier?.playTrack(track);
              },
              onMorePressed: repo == null ? null : () => _showTrackMenu(context, track, repo),
            );
          }),
          const SizedBox(height: 16),
        ],

        // --- ARTISTS ---
        if (_searchResult.artists.isNotEmpty) ...[
          _buildSectionHeader('ARTISTS (${_searchResult.artists.length})'),
          ..._searchResult.artists.map((artist) {
            return ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.meloPrimaryGradient,
                ),
                child: Center(
                  child: Text(
                    artist.name.isNotEmpty ? artist.name[0].toUpperCase() : 'A',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              title: Text(artist.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(artist.bio ?? 'Artist', style: const TextStyle(color: Color(0xFF8E84A3), fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF8E84A3)),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => ArtistDetailScreen(
                      artist: artist,
                      repository: widget.repository,
                      playerNotifier: widget.playerNotifier,
                    ),
                  ),
                );
              },
            );
          }),
          const SizedBox(height: 16),
        ],

        // --- ALBUMS ---
        if (_searchResult.albums.isNotEmpty) ...[
          _buildSectionHeader('ALBUMS (${_searchResult.albums.length})'),
          ..._searchResult.albums.map((album) {
            return ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.meloPrimaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.album_rounded, color: Colors.white, size: 24),
              ),
              title: Text(album.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                album.releaseYear != null ? 'Released ${album.releaseYear}' : 'Album',
                style: const TextStyle(color: Color(0xFF8E84A3), fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF8E84A3)),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AlbumDetailScreen(
                      album: album,
                      artistName: 'Album',
                      repository: widget.repository,
                      playerNotifier: widget.playerNotifier,
                    ),
                  ),
                );
              },
            );
          }),
          const SizedBox(height: 16),
        ],

        // --- PLAYLISTS ---
        if (_searchResult.playlists.isNotEmpty) ...[
          _buildSectionHeader('PLAYLISTS (${_searchResult.playlists.length})'),
          ..._searchResult.playlists.map((playlist) {
            return ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.meloPrimaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.playlist_play_rounded, color: Colors.white, size: 24),
              ),
              title: Text(playlist.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: playlist.description != null ? Text(playlist.description!) : null,
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF8E84A3)),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => PlaylistDetailScreen(
                      playlist: playlist,
                      repository: widget.repository,
                      playerNotifier: widget.playerNotifier,
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Color(0xFF8E84A3),
          letterSpacing: 1,
        ),
      ),
    );
  }

  void _showTrackMenu(BuildContext context, Track track, LocalMusicRepository repo) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.playlist_add_rounded, color: AppColors.primary),
                title: const Text('Add to Playlist'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  PlaylistActionDialogs.showAddToPlaylistDialog(context, repo, track);
                },
              ),
              StreamBuilder<bool>(
                stream: repo.watchIsFavorite(track.id),
                builder: (context, snapshot) {
                  final isFav = snapshot.data ?? false;
                  return ListTile(
                    leading: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? AppColors.neonPink : null,
                    ),
                    title: Text(isFav ? 'Remove from Favorites' : 'Add to Favorites'),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      if (isFav) {
                        await repo.removeFavorite(track.id);
                      } else {
                        await repo.addFavorite(
                          FavoritesCompanion(
                            trackId: drift.Value(track.id),
                            createdAt: drift.Value(DateTime.now()),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
