import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'quran.dart';

/// Recitation files kept on the device: one mp3 per verse, downloaded from everyayah.com the first time and then reused offline.
class AudioCache {
  static final http.Client _http = http.Client();
  static final Map<String, Future<String>> _inflight = {};
  static Directory? _root;

  /// Fast, local-only estimate of the remaining audio download size for every surah.
  /// It never contacts the audio host and never downloads a sample file.
  static Future<Map<int, int>> estimatedSurahDownloadBytesAll(String reciter) async {
    final r = await root();
    final dir = Directory('${r.path}${Platform.pathSeparator}$reciter');
    final cachedBytes = <int, int>{};
    final cachedCounts = <int, int>{};
    var allCachedBytes = 0;
    var allCachedCount = 0;

    if (await dir.exists()) {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File || !entity.path.toLowerCase().endsWith('.mp3')) continue;
        final name = entity.uri.pathSegments.last;
        if (name.length < 9) continue;
        final surah = int.tryParse(name.substring(0, 3));
        final ayah = int.tryParse(name.substring(3, 6));
        if (surah == null || ayah == null || surah < 1 || surah > 114 ||
            ayah < 1 || ayah > Quran.I.surah(surah).ayahs.length) continue;
        final size = await entity.length();
        if (size <= 1024) continue;
        cachedBytes[surah] = (cachedBytes[surah] ?? 0) + size;
        cachedCounts[surah] = (cachedCounts[surah] ?? 0) + 1;
        allCachedBytes += size;
        allCachedCount++;
      }
    }

    // Prefer the real average of this reciter's files already on the device.
    // On a fresh install, estimate a 4.5-second verse at the bitrate in the reciter ID.
    final bitrate = int.tryParse(RegExp(r'_(\\d+)kbps', caseSensitive: false)
        .firstMatch(reciter)?.group(1) ?? '') ?? 128;
    final averageBytes = allCachedCount > 0
        ? allCachedBytes / allCachedCount
        : bitrate * 1000 * 4.5 / 8;

    return {
      for (final surah in Quran.I.surahs)
        surah.n: ((surah.ayahs.length - (cachedCounts[surah.n] ?? 0)).clamp(0, surah.ayahs.length) * averageBytes).round(),
    };
  }

  /// Approximate remaining bytes, computed entirely from local cache metadata.
  static Future<int> downloadBytesForSurahs(String reciter, List<int> surahs) async {
    final estimates = await estimatedSurahDownloadBytesAll(reciter);
    return surahs.fold<int>(0, (sum, surah) => sum + (estimates[surah] ?? 0));
  }

  static String fileName(int s, int a) => '${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3';

  static Future<Directory> root() async {
    if (_root != null) return _root!;
    final base = await getApplicationSupportDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}audio');
    if (!await d.exists()) await d.create(recursive: true);
    return _root = d;
  }

  static Future<File> file(String reciter, int s, int a) async {
    final r = await root();
    final dir = Directory('${r.path}${Platform.pathSeparator}$reciter');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return File('${dir.path}${Platform.pathSeparator}${fileName(s, a)}');
  }

  static Future<bool> has(String reciter, int s, int a) async {
    final f = await file(reciter, s, a);
    return f.existsSync() && f.lengthSync() > 1024;
  }

  /// Local path of the verse's audio, downloading it first when needed. Concurrent calls share one download.
  static Future<String> ensure(String reciter, int s, int a) {
    final key = '$reciter/$s:$a';
    return _inflight.putIfAbsent(key, () async {
      try {
        final f = await file(reciter, s, a);
        if (f.existsSync() && f.lengthSync() > 1024) return f.path;
        final res = await _http.get(Uri.parse('https://everyayah.com/data/$reciter/${fileName(s, a)}')).timeout(const Duration(seconds: 40));
        if (res.statusCode != 200) throw Exception('Audio unavailable (${res.statusCode}). Check your connection.');
        final tmp = File('${f.path}.part');
        await tmp.writeAsBytes(res.bodyBytes, flush: true);
        await tmp.rename(f.path);
        return f.path;
      } finally {
        _inflight.remove(key);
      }
    });
  }

  /// How many of a surah's verses are already on the device.
  static int cachedCount(String reciter, int surah) {
    final r = _root;
    if (r == null) return 0;
    final dir = Directory('${r.path}${Platform.pathSeparator}$reciter');
    if (!dir.existsSync()) return 0;
    var n = 0;
    final count = Quran.I.surah(surah).ayahs.length;
    for (var a = 1; a <= count; a++) {
      final f = File('${dir.path}${Platform.pathSeparator}${fileName(surah, a)}');
      if (f.existsSync()) n++;
    }
    return n;
  }

  /// Exact bytes already stored for the selected surah and reciter.
  static Future<int> surahBytes(String reciter, int surah) async {
    final r = await root();
    final dir = Directory('${r.path}${Platform.pathSeparator}$reciter');
    if (!await dir.exists()) return 0;
    var total = 0;
    for (var a = 1; a <= Quran.I.surah(surah).ayahs.length; a++) {
      final f = File('${dir.path}${Platform.pathSeparator}${fileName(surah, a)}');
      if (await f.exists()) total += await f.length();
    }
    return total;
  }

  /// Per-surah size estimate, calculated from actual cached verse-file sizes in one directory scan.
  /// A fully cached surah reports its exact byte size; partial caches are extrapolated and labelled approximate in the UI.
  static Future<Map<int, int?>> estimatedSurahBytesAll(String reciter) async {
    final r = await root();
    final dir = Directory('${r.path}${Platform.pathSeparator}$reciter');
    if (!await dir.exists()) return {for (final s in Quran.I.surahs) s.n: null};
    final bytes = <int, int>{}, counts = <int, int>{};
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.mp3')) continue;
      final name = entity.uri.pathSegments.last;
      if (name.length < 9) continue;
      final surah = int.tryParse(name.substring(0, 3));
      final ayah = int.tryParse(name.substring(3, 6));
      if (surah == null || ayah == null || surah < 1 || surah > 114) continue;
      final size = await entity.length();
      if (size <= 1024) continue;
      bytes[surah] = (bytes[surah] ?? 0) + size;
      counts[surah] = (counts[surah] ?? 0) + 1;
    }
    var allBytes = 0, allCount = 0;
    for (final entry in bytes.entries) {
      allBytes += entry.value;
      allCount += counts[entry.key] ?? 0;
    }
    if (allCount == 0) return {for (final s in Quran.I.surahs) s.n: null};
    final average = allBytes / allCount;
    return {
      for (final s in Quran.I.surahs)
        s.n: (counts[s.n] ?? 0) >= s.ayahs.length
            ? bytes[s.n]
            : (bytes[s.n] == null ? (average * s.ayahs.length).round() : (bytes[s.n]! + average * (s.ayahs.length - (counts[s.n] ?? 0))).round()),
    };
  }

  static Future<int> totalBytes() async {
    final r = await root();
    var total = 0;
    await for (final e in r.list(recursive: true, followLinks: false)) {
      if (e is File) total += await e.length();
    }
    return total;
  }

  static Future<void> clear() async {
    final r = await root();
    if (await r.exists()) await r.delete(recursive: true);
    _root = null;
    await root();
  }
}
