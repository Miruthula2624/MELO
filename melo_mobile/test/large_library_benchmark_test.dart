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

  setUp(() {
    db = MeloLocalDatabase.forTesting(NativeDatabase.memory());
    repository = LocalMusicRepository(db);
    notifier = PlayerStateNotifier(repository: repository);
  });

  tearDown(() async {
    notifier.dispose();
    await db.close();
  });

  test('Benchmark 1,000+ Track Library Performance', () async {
    const trackCount = 1000;

    // 1. Measure Batch Insertion Timing
    final insertStopwatch = Stopwatch()..start();

    await repository.transaction(() async {
      final artistId = await repository.insertArtist(
        const ArtistsCompanion(
          name: Value('Benchmark Artist'),
        ),
      );

      final albumId = await repository.insertAlbum(
        AlbumsCompanion(
          title: const Value('Benchmark Album'),
          artistId: Value(artistId),
        ),
      );

      for (int i = 1; i <= trackCount; i++) {
        await repository.insertTrack(
          TracksCompanion(
            title: Value('Benchmark Track #$i'),
            uriPath: Value('/music/benchmark/track_$i.mp3'),
            trackNumber: Value(i),
            durationMs: const Value(200000),
            format: const Value('mp3'),
            bitrate: const Value(320),
            fileSize: const Value(5000000),
            lastModified: Value(DateTime.now()),
            isAvailable: const Value(true),
            artistId: Value(artistId),
            albumId: Value(albumId),
          ),
        );
      }
    });

    insertStopwatch.stop();
    final insertTimeMs = insertStopwatch.elapsedMilliseconds;

    // 2. Measure Database Query Timing
    final queryStopwatch = Stopwatch()..start();
    final allTracks = await repository.getAllTracks();
    queryStopwatch.stop();
    final queryTimeMs = queryStopwatch.elapsedMilliseconds;

    expect(allTracks, hasLength(trackCount));

    // 3. Measure Queue Initialization Timing
    final queueStopwatch = Stopwatch()..start();
    await notifier.setQueue(allTracks, initialIndex: 0);
    queueStopwatch.stop();
    final queueTimeMs = queueStopwatch.elapsedMilliseconds;

    expect(notifier.queue, hasLength(trackCount));
    expect(notifier.currentIndex, equals(0));

    // 4. Measure Queue Reordering Timing
    final reorderStopwatch = Stopwatch()..start();
    notifier.reorderQueue(0, 500);
    reorderStopwatch.stop();
    final reorderTimeMs = reorderStopwatch.elapsedMilliseconds;

    // 5. Measure Shuffle Index Generation Timing
    final shuffleStopwatch = Stopwatch()..start();
    notifier.toggleShuffle();
    shuffleStopwatch.stop();
    final shuffleTimeMs = shuffleStopwatch.elapsedMilliseconds;

    // Report Actual Measured Results
    // ignore: avoid_print
    print('=== MELO BENCHMARK RESULTS (1,000 Tracks) ===');
    // ignore: avoid_print
    print('1. Batch Insertion (1,000 tracks): ${insertTimeMs}ms');
    // ignore: avoid_print
    print('2. Database Query (1,000 tracks): ${queryTimeMs}ms');
    // ignore: avoid_print
    print('3. Queue Setup (1,000 tracks): ${queueTimeMs}ms');
    // ignore: avoid_print
    print('4. Queue Reorder (1,000 tracks): ${reorderTimeMs}ms');
    // ignore: avoid_print
    print('5. Shuffle Generation (1,000 tracks): ${shuffleTimeMs}ms');
    // ignore: avoid_print
    print('=============================================');

    expect(insertTimeMs, greaterThan(0));
    expect(queryTimeMs, greaterThanOrEqualTo(0));
    expect(queueTimeMs, greaterThanOrEqualTo(0));
  });
}
