import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:mostaqem/src/screens/navigation/data/script.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'reading_providers.g.dart';

@riverpod
Future<List<Script>> fetchQuran(Ref ref, {required int surahID}) async {
  final quran = await rootBundle.loadString('assets/quran/quran.json');
  final jsonData = jsonDecode(quran) as Map<String, dynamic>;
  final decodedJson = jsonData['$surahID'] as List;
  return decodedJson
      .map<Script>((e) => Script.fromJson(e as Map<String, dynamic>))
      .toList();
}
