import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/navigation/data/album.dart';
import 'package:mostaqem/src/screens/navigation/repository/player_repository.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';

final Provider<Surah?> currentSurahProvider = Provider.autoDispose(
  (ref) => ref.watch(playerProvider.select((value) => value.album?.surah)),
);

final Provider<Reciter?> currentReciterProvider = Provider.autoDispose((ref) {
  return ref.watch(playerProvider.select((value) => value.album?.reciter));
});

final Provider<bool> isAlbumEmptyProvider = Provider.autoDispose((ref) {
  return ref.watch(playerProvider.select((value) => value.album)) == null;
});

final Provider<Album?> currentAlbumProvider = Provider.autoDispose((ref) {
  return ref.watch(playerProvider.select((value) => value.album));
});

final Provider<bool> isLocalProvider = Provider.autoDispose((ref) {
  return ref.watch(
    playerProvider.select((value) => value.album?.isLocal ?? false),
  );
});

final Provider<int?> currentRecitationProvider = Provider.autoDispose((ref) {
  return ref.watch(playerProvider.select((value) => value.album?.recitationID));
});

final Provider<String?> currentBroadcastProvider = Provider.autoDispose((ref) {
  return ref.watch(playerProvider.select((value) => value.broadcastName));
});

final Provider<bool> isBroadcastProvider = Provider.autoDispose((ref) {
  return ref.watch(
    playerProvider.select((value) => value.broadcastName?.isNotEmpty ?? false),
  );
});
