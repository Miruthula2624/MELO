import 'package:flutter/material.dart';

/// Reusable track tile widget for displaying track list items in MELO.
class TrackTile extends StatelessWidget {
  final String title;
  final String artist;
  final String duration;
  final bool isPlaying;
  final bool isAvailable;
  final VoidCallback? onTap;

  const TrackTile({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
    this.isPlaying = false,
    this.isAvailable = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = TextStyle(
      color: isAvailable
          ? (isPlaying ? theme.colorScheme.primary : theme.textTheme.bodyLarge?.color)
          : theme.disabledColor,
      fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
    );

    return ListTile(
      onTap: isAvailable ? onTap : null,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          isPlaying ? Icons.equalizer : Icons.music_note,
          color: isAvailable
              ? (isPlaying ? theme.colorScheme.primary : Colors.grey)
              : Colors.grey.shade600,
        ),
      ),
      title: Text(
        title,
        style: textStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        isAvailable ? artist : '$artist • Unavailable',
        style: TextStyle(
          color: isAvailable ? Colors.grey : theme.disabledColor,
          fontSize: 12,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            duration,
            style: TextStyle(
              color: isAvailable ? Colors.grey : theme.disabledColor,
              fontSize: 12,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
