import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mostaqem/src/screens/home/data/surah.dart';
import 'package:mostaqem/src/screens/reciters/data/reciters_data.dart';

part 'album.freezed.dart';
part 'album.g.dart';

@Freezed(copyWith: true, toJson: true)
abstract class Album with _$Album {
  const factory Album({
    required Surah surah,
    required Reciter reciter,
    required String url,
    required int recitationID,
    @Default(0) int position,
    @Default(0) int duration,
    @Default(false) bool isLocal,

    /// Tilawa name saved in a downloaded file's tags; null when streaming.
    String? tilawa,
  }) = _Album;

  factory Album.fromJson(Map<String, dynamic> json) => _$AlbumFromJson(json);

  factory Album.fromExtras(Map<String, dynamic> extras) {
    return Album(
      surah: Surah.fromJson(extras['surah'] as Map<String, dynamic>),
      reciter: Reciter.fromJson(extras['reciter'] as Map<String, dynamic>),
      url: extras['url'] as String,
      recitationID: extras['recitationID'] as int,
    );
  }
}

extension AlbumTilawa on Album {
  /// The tilawa (moshaf) name, from the file tags or the reciter's list.
  /// An empty tag (common in files tagged by other tools) counts as missing.
  String? get tilawaName => (tilawa?.trim().isNotEmpty ?? false)
      ? tilawa
      : reciter.moshaf.where((m) => m.id == recitationID).firstOrNull?.name;
}
