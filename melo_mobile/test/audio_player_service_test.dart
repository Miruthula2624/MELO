import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/data/local/app_database.dart';
import 'package:melo_mobile/data/repositories/local_music_repository.dart';
import 'package:melo_mobile/presentation/state/player_state_notifier.dart';

void main() {
  late MeloLocalDatabase db;
  late LocalMusicRepository repository;
  late PlayerStateNotifier notifier;

  final testTrack1 = Track(
    id: 1,
    title: 'Test Track 1',
    uriPath: '/music/track1.mp3',
    durationMs: 100000,
    fileSize: 1000,
    lastModified: DateTime.now(),
    isAvailable: true,
  );

  final testTrack2 = Track(
    id: 2,
    title: 'Test Track 2',
    uriPath: '/music/track2.mp3',
    fileSize: 2000,
    lastModified: DateTime.now(),
    isAvailable: true,
  );

  final testTrack3 = Track(
    id: 3,
    title: 'Test Track 3',
    uriPath: '/music/track3.mp3',
    fileSize: 3000,
    lastModified: DateTime.now(),
    isAvailable: true,
  );

  setUp(() {
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
    notifier = PlayerStateNotifier(repository: repository);
  });

  tearDown(() async {
    notifier.dispose();
    await db.close();
  });

  test('Initial state of PlayerStateNotifier', () {
    expect(notifier.queue, isEmpty);
    expect(notifier.currentTrack, isNull);
    expect(notifier.isPlaying, isFalse);
    expect(notifier.currentIndex, equals(-1));
    expect(notifier.isShuffleMode, isFalse);
    expect(notifier.repeatMode, equals(MeloRepeatMode.off));
  });

  test('setQueue initializes queue and sets active track', () async {
    await notifier.setQueue([testTrack1, testTrack2, testTrack3], initialIndex: 1);

    expect(notifier.queue, hasLength(3));
    expect(notifier.currentIndex, equals(1));
    expect(notifier.currentTrack?.title, equals('Test Track 2'));
    expect(notifier.isPlaying, isTrue);
  });

  test('playNext advances queue index and wrap-around in repeat all mode', () async {
    await notifier.setQueue([testTrack1, testTrack2], initialIndex: 0);

    await notifier.playNext();
    expect(notifier.currentIndex, equals(1));
    expect(notifier.currentTrack?.title, equals('Test Track 2'));

    // End of queue without repeat -> stops
    await notifier.playNext();
    expect(notifier.isPlaying, isFalse);

    // Turn on repeat mode ALL -> loops back to index 0
    notifier.cycleRepeatMode(); // MeloRepeatMode.all
    expect(notifier.repeatMode, equals(MeloRepeatMode.all));

    await notifier.playNext();
    expect(notifier.currentIndex, equals(0));
    expect(notifier.currentTrack?.title, equals('Test Track 1'));
  });

  test('reorderQueue updates queue positions and adjusts active index', () async {
    await notifier.setQueue([testTrack1, testTrack2, testTrack3], initialIndex: 0);

    // Reorder track 0 to index 2
    notifier.reorderQueue(0, 2);
    expect(notifier.queue[0].title, equals('Test Track 2'));
    expect(notifier.queue[1].title, equals('Test Track 1'));
    expect(notifier.queue[2].title, equals('Test Track 3'));
    expect(notifier.currentIndex, equals(1)); // active track follow
  });

  test('play history logging triggers when track reaches >80% completion', () async {
    // Insert test track into DB
    await repository.insertTrack(
      TracksCompanion(
        id: const Value(1),
        title: const Value('Test Track 1'),
        uriPath: const Value('/music/track1.mp3'),
        fileSize: const Value(1000),
        lastModified: Value(DateTime.now()),
      ),
    );

    await notifier.setQueue([testTrack1], initialIndex: 0);

    // Simulate duration set and position progressing past 80%
    await notifier.seek(const Duration(seconds: 85));

    final history = await repository.getRecentHistory(limit: 5);
    expect(history, hasLength(1));
    expect(history.first.trackId, equals(1));
  });
}
