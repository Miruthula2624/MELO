import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../data/repositories/local_music_repository.dart';
import '../state/player_state_notifier.dart';
import '../widgets/cosmic_background.dart';

/// Screen displaying recent local playback history from Drift play_history table with rich cards.
class HistoryScreen extends StatelessWidget {
  final LocalMusicRepository? repository;
  final PlayerStateNotifier? playerNotifier;

  const HistoryScreen({
    super.key,
    this.repository,
    this.playerNotifier,
  });

  String _formatPlayedAt(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  void _confirmClearHistory(BuildContext context) {
    if (repository == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Clear Play History'),
        content: const Text('Are you sure you want to clear your local playback history? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await repository!.clearHistory();
              if (context.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CosmicBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              pinned: true,
              title: const Text(
                'Recently Played',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
              actions: [
                if (repository != null)
                  IconButton(
                    icon: const Icon(Icons.delete_sweep_rounded),
                    tooltip: 'Clear History',
                    onPressed: () => _confirmClearHistory(context),
                  ),
              ],
            ),
            if (repository == null)
              const SliverFillRemaining(
                child: Center(child: Text('Repository unavailable')),
              )
            else
              StreamBuilder<List<HistoryItemWithTrack>>(
                stream: repository!.watchRecentHistoryWithTracks(),
                builder: (context, snapshot) {
                  final historyItems = snapshot.data ?? [];

                  if (historyItems.isEmpty) {
                    return SliverFillRemaining(
                      child: Center(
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
                                child: const Icon(Icons.history_rounded, size: 36, color: AppColors.primary),
                              ),
                              const SizedBox(height: 18),
                              const Text(
                                'No playback history yet',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Songs you listen to will appear here automatically.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFF8E84A3), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = historyItems[index];
                          final track = item.track;
                          final playedAt = item.history.playedAt;
                          final pct = (item.history.completionPercentage * 100).round();

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0x0FFFFFFF),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0x18FFFFFF)),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  gradient: AppColors.meloPrimaryGradient,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              title: Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                              ),
                              subtitle: Row(
                                children: [
                                  Text(
                                    _formatPlayedAt(playedAt),
                                    style: const TextStyle(color: Color(0xFF8E84A3), fontSize: 11.5),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$pct% played',
                                    style: TextStyle(
                                      color: pct >= 80 ? AppColors.luminousCyan : const Color(0xFF8E84A3),
                                      fontSize: 11.5,
                                      fontWeight: pct >= 80 ? FontWeight.bold : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.play_circle_filled_rounded, color: AppColors.primary, size: 32),
                                onPressed: () {
                                  playerNotifier?.playTrack(track);
                                },
                              ),
                              onTap: () {
                                playerNotifier?.playTrack(track);
                              },
                            ),
                          );
                        },
                        childCount: historyItems.length,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
