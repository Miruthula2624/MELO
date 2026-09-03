import 'package:flutter/material.dart';
import '../state/player_state_notifier.dart';

/// Modal bottom sheet allowing users to set audio playback speed.
void showPlaybackSpeedDialog(BuildContext context, PlayerStateNotifier notifier) {
  const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  showModalBottomSheet(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return ListenableBuilder(
        listenable: notifier,
        builder: (ctx, _) {
          final currentSpeed = notifier.playbackSpeed;

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Text(
                      'Playback Speed',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Divider(),
                  ...speeds.map((s) {
                    final isSelected = (currentSpeed - s).abs() < 0.01;
                    return ListTile(
                      leading: const Icon(Icons.speed),
                      title: Text(s == 1.0 ? '1.0x (Normal)' : '${s}x'),
                      trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
                      onTap: () {
                        notifier.setPlaybackSpeed(s);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
