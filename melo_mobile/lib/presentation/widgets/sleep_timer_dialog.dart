import 'package:flutter/material.dart';
import '../../services/sleep_timer_service.dart';

/// Modal dialog allowing users to set or cancel a sleep timer.
void showSleepTimerDialog(BuildContext context, SleepTimerService sleepTimer) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return ListenableBuilder(
        listenable: sleepTimer,
        builder: (ctx, _) {
          final isActive = sleepTimer.isActive;
          final isEndOfTrack = sleepTimer.isEndOfTrack;
          final remaining = sleepTimer.remaining;

          String remainingText = '';
          if (isActive) {
            if (isEndOfTrack) {
              remainingText = 'Sleep at end of current track';
            } else {
              final mins = remaining.inMinutes;
              final secs = remaining.inSeconds % 60;
              remainingText = 'Remaining: ${mins}m ${secs.toString().padLeft(2, '0')}s';
            }
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Sleep Timer',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        if (isActive)
                          Text(
                            remainingText,
                            style: const TextStyle(color: Colors.amber, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                      ],
                    ),
                  ),
                  const Divider(),
                  _buildPresetTile(ctx, sleepTimer, '15 Minutes', const Duration(minutes: 15)),
                  _buildPresetTile(ctx, sleepTimer, '30 Minutes', const Duration(minutes: 30)),
                  _buildPresetTile(ctx, sleepTimer, '45 Minutes', const Duration(minutes: 45)),
                  _buildPresetTile(ctx, sleepTimer, '60 Minutes', const Duration(minutes: 60)),
                  ListTile(
                    leading: const Icon(Icons.music_off),
                    title: const Text('End of Current Track'),
                    trailing: isEndOfTrack ? const Icon(Icons.check, color: Colors.green) : null,
                    onTap: () {
                      sleepTimer.setEndOfTrack();
                      Navigator.of(ctx).pop();
                    },
                  ),
                  if (isActive) ...[
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.cancel, color: Colors.redAccent),
                      title: const Text('Cancel Timer', style: TextStyle(color: Colors.redAccent)),
                      onTap: () {
                        sleepTimer.cancelTimer();
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildPresetTile(
  BuildContext context,
  SleepTimerService timer,
  String title,
  Duration duration,
) {
  final isSelected = timer.isActive &&
      !timer.isEndOfTrack &&
      timer.initialDuration == duration;

  return ListTile(
    leading: const Icon(Icons.timer_outlined),
    title: Text(title),
    trailing: isSelected ? const Icon(Icons.check, color: Colors.green) : null,
    onTap: () {
      timer.startTimer(duration);
      Navigator.of(context).pop();
    },
  );
}
