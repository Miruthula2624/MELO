import 'package:flutter/material.dart';
import 'library_screen.dart';
import 'playlists_screen.dart';
import 'player_screen.dart';
import '../widgets/now_playing_bar.dart';

/// Main navigation screen hosting bottom tabs and persistent Now Playing bar.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _isPlaying = true;

  final List<Widget> _screens = const [
    LibraryScreen(),
    PlaylistsScreen(),
    _PlaceholderSearchScreen(),
    _PlaceholderSettingsScreen(),
  ];

  void _openPlayerScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const PlayerScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),
          ),
          NowPlayingBar(
            title: 'Local Symphony No. 5',
            artist: 'Sample Artist',
            isPlaying: _isPlaying,
            onTap: _openPlayerScreen,
            onPlayPauseToggle: () {
              setState(() {
                _isPlaying = !_isPlaying;
              });
            },
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.playlist_play),
            label: 'Playlists',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _PlaceholderSearchScreen extends StatelessWidget {
  const _PlaceholderSearchScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search local tracks, albums, artists...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlaceholderSettingsScreen extends StatelessWidget {
  const _PlaceholderSettingsScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: const [
          ListTile(
            leading: Icon(Icons.palette),
            title: Text('Appearance'),
            subtitle: Text('Dark Theme'),
          ),
          ListTile(
            leading: Icon(Icons.cloud_off),
            title: Text('Mode'),
            subtitle: Text('Local-First Autonomous Mode'),
          ),
          ListTile(
            leading: Icon(Icons.info),
            title: Text('About MELO'),
            subtitle: Text('Version 0.1.0 (Milestone 4 Foundation)'),
          ),
        ],
      ),
    );
  }
}
