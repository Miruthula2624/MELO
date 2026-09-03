import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../data/datasources/artwork_cache_manager.dart';
import '../../data/repositories/local_music_repository.dart';
import '../../services/sync_service.dart';
import '../widgets/cosmic_background.dart';

/// Comprehensive settings screen covering Themes, Cloud Sync, and Storage/Cache management.
class SettingsScreen extends StatefulWidget {
  final SyncService? syncService;
  final ThemeController? themeController;
  final ArtworkCacheManager? cacheManager;
  final LocalMusicRepository? repository;

  const SettingsScreen({
    super.key,
    this.syncService,
    this.themeController,
    this.cacheManager,
    this.repository,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlController;
  bool _isTestingConnection = false;
  String? _connectionTestResult;
  int _cacheSizeBytes = 0;
  bool _isClearingCache = false;

  int _trackCount = 0;
  int _albumCount = 0;
  int _artistCount = 0;
  int _playlistCount = 0;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.syncService?.serverUrl ?? 'http://10.0.2.2:8000',
    );
    _loadStatsAndCache();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadStatsAndCache() async {
    if (widget.cacheManager != null) {
      final size = await widget.cacheManager!.getCacheSizeBytes();
      if (mounted) setState(() => _cacheSizeBytes = size);
    }
    if (widget.repository != null) {
      final tracks = await widget.repository!.getAllTracks();
      final albums = await widget.repository!.getAllAlbums();
      final artists = await widget.repository!.getAllArtists();
      final playlists = await widget.repository!.getAllPlaylists();
      if (mounted) {
        setState(() {
          _trackCount = tracks.length;
          _albumCount = albums.length;
          _artistCount = artists.length;
          _playlistCount = playlists.length;
        });
      }
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _testConnection() async {
    if (widget.syncService == null) return;
    setState(() {
      _isTestingConnection = true;
      _connectionTestResult = null;
    });

    widget.syncService!.setServerUrl(_urlController.text);
    final isOnline = await widget.syncService!.checkConnection();

    if (mounted) {
      setState(() {
        _isTestingConnection = false;
        _connectionTestResult = isOnline ? 'Connected to backend server' : 'Backend server unreachable';
      });
    }
  }

  Future<void> _clearCache() async {
    if (widget.cacheManager == null) return;
    setState(() => _isClearingCache = true);
    await widget.cacheManager!.clearAllCache();
    await _loadStatsAndCache();
    if (mounted) {
      setState(() => _isClearingCache = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Artwork cache cleared successfully')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sync = widget.syncService;
    final themeCtrl = widget.themeController;

    return Scaffold(
      body: CosmicBackground(
        child: CustomScrollView(
          slivers: [
            const SliverAppBar(
              floating: true,
              pinned: true,
              title: Text(
                'Settings & Storage',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. APPEARANCE & THEME CARD
                  if (themeCtrl != null)
                    ListenableBuilder(
                      listenable: themeCtrl,
                      builder: (context, _) {
                        return _buildSectionCard(
                          title: 'Appearance & Theme',
                          icon: Icons.palette_rounded,
                          iconColor: AppColors.primary,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildThemeChip('System', AppThemeMode.system, themeCtrl),
                                  _buildThemeChip('Light', AppThemeMode.light, themeCtrl),
                                  _buildThemeChip('Dark', AppThemeMode.dark, themeCtrl),
                                  _buildThemeChip('AMOLED Black', AppThemeMode.amoled, themeCtrl),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 16),

                  // 2. STORAGE & METRICS CARD
                  _buildSectionCard(
                    title: 'Storage & Library Metrics',
                    icon: Icons.storage_rounded,
                    iconColor: AppColors.luminousCyan,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildMetricRow('Indexed Songs', '$_trackCount tracks'),
                        const SizedBox(height: 6),
                        _buildMetricRow('Albums / Artists', '$_albumCount albums / $_artistCount artists'),
                        const SizedBox(height: 6),
                        _buildMetricRow('Custom Playlists', '$_playlistCount playlists'),
                        const SizedBox(height: 6),
                        _buildMetricRow('Artwork Disk Cache', _formatBytes(_cacheSizeBytes), isHighlight: true),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0x33A78BFA)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _isClearingCache ? null : _clearCache,
                            icon: _isClearingCache
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.cleaning_services_rounded, color: AppColors.secondary),
                            label: const Text('Clear Artwork Cache'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. CLOUD SYNC CARD
                  if (sync != null)
                    ListenableBuilder(
                      listenable: sync,
                      builder: (context, _) {
                        final isSyncing = sync.isSyncing;
                        final status = sync.status;
                        final lastSynced = sync.lastSyncedAt;
                        final error = sync.lastError;

                        return _buildSectionCard(
                          title: 'Cross-Device Cloud Sync',
                          icon: Icons.cloud_sync_rounded,
                          iconColor: AppColors.neonPink,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Optionally synchronize your playlists, favorites, and history with your personal FastAPI backend.',
                                style: TextStyle(color: Color(0xFF9E94AB), fontSize: 12.5),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _urlController,
                                style: const TextStyle(fontSize: 13),
                                decoration: InputDecoration(
                                  labelText: 'Backend Server URL',
                                  hintText: 'http://192.168.1.100:8000',
                                  filled: true,
                                  fillColor: const Color(0x0FFFFFFF),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0x22FFFFFF)),
                                  ),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.check_rounded, color: AppColors.primary),
                                    tooltip: 'Save URL',
                                    onPressed: () {
                                      sync.setServerUrl(_urlController.text);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Server URL saved')),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: _isTestingConnection || isSyncing ? null : _testConnection,
                                    icon: _isTestingConnection
                                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                        : const Icon(Icons.wifi_tethering_rounded, size: 18),
                                    label: const Text('Test'),
                                  ),
                                  const Spacer(),
                                  FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    onPressed: isSyncing
                                        ? null
                                        : () async {
                                            sync.setServerUrl(_urlController.text);
                                            await sync.syncNow();
                                          },
                                    icon: isSyncing
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                          )
                                        : const Icon(Icons.sync_rounded, size: 18),
                                    label: Text(isSyncing ? 'Syncing...' : 'Sync Now'),
                                  ),
                                ],
                              ),
                              if (_connectionTestResult != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _connectionTestResult!,
                                  style: TextStyle(
                                    color: _connectionTestResult!.contains('Connected')
                                        ? Colors.greenAccent
                                        : Colors.orangeAccent,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              const Divider(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Status:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  _buildStatusBadge(status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Last Synced:', style: TextStyle(color: Color(0xFF8E84A3), fontSize: 12)),
                                  Text(
                                    lastSynced != null ? _formatDateTime(lastSynced) : 'Never',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              if (error != null) ...[
                                const SizedBox(height: 6),
                                Text('Error: $error', style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 16),

                  // 4. OFFLINE-FIRST CARD
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0x0CFFFFFF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0x18FFFFFF)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.offline_bolt_rounded, color: AppColors.amberGlow, size: 24),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '100% Offline-First Architecture',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'MELO plays high-res local media directly from device storage. Sleep timers, speed modulations, and playlists remain fully operational offline.',
                                style: TextStyle(color: Color(0xFF8E84A3), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0x0EFFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x1AFFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, {bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF9E94AB), fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: isHighlight ? AppColors.luminousCyan : null,
          ),
        ),
      ],
    );
  }

  Widget _buildThemeChip(String label, AppThemeMode mode, ThemeController ctrl) {
    final isSelected = ctrl.themeMode == mode;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary.withValues(alpha: 0.25),
      side: BorderSide(color: isSelected ? AppColors.primary : const Color(0x22FFFFFF)),
      onSelected: (_) => ctrl.setThemeMode(mode),
    );
  }

  Widget _buildStatusBadge(SyncStatus status) {
    Color bg;
    String label;

    switch (status) {
      case SyncStatus.idle:
        bg = Colors.grey.shade800;
        label = 'Idle';
        break;
      case SyncStatus.syncing:
        bg = AppColors.electricBlue;
        label = 'Syncing...';
        break;
      case SyncStatus.success:
        bg = Colors.green.shade800;
        label = 'Synced';
        break;
      case SyncStatus.error:
        bg = Colors.red.shade800;
        label = 'Error';
        break;
      case SyncStatus.offline:
        bg = Colors.orange.shade900;
        label = 'Offline';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
