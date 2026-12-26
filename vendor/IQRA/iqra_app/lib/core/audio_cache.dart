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
  static final Map<String, int> _remoteLengthCache = {};
  static final Queue<Completer<void>> _sizeWaiters = Queue<Completer<void>>();
  static int _activeSizeChecks = 0;
  static const int _maxSizeChecks = 12;
  static Directory? _root;

  static Future<T> _withSizeSlot<T>(Future<T> Function() action) async {
    if (_activeSizeChecks >= _maxSizeChecks) {
      final waiter = Completer<void>();
      _sizeWaiters.addLast(waiter);
      await waiter.future;
    } else {
      _activeSizeChecks++;
    }
    try {
      return await action();
    } finally {
      if (_sizeWaiters.isNotEmpty) {
        _sizeWaiters.removeFirst().complete();
      } else {
        _activeSizeChecks--;
      }
    }
  }

  /// Exact bytes still needed for the requested surahs. Uses HTTP HEAD
  /// Content-Length values and excludes files already present on the device.
  /// Returns null if the host does not disclose a size for every missing file.
  static Future<int?> downloadBytesForSurahs(String reciter, List<int> surahs) async {
    final checks = <Future<int?> Function()>[];
    for (final surah in surahs) {
      final count = Quran.I.surah(surah).ayahs.length;
      for (var ayah = 1; ayah <= count; ayah++) {
        final f = await file(reciter, surah, ayah);
        if (f.existsSync() && f.lengthSync() > 1024) continue;
        final key = '$reciter/$surah:$ayah';
        final known = _remoteLengthCache[key];
        if (known != null) {
          checks.add(() async => known);
          continue;
        }
        checks.add(() async {
          try {
            final response = await _withSizeSlot(() => _http.head(
              Uri.parse('https://everyayah.com/data/$reciter/${fileName(surah, ayah)}'),
            ).timeout(const Duration(seconds: 20)));
            if (response.statusCode != 200) return null;
            final length = int.tryParse(response.headers['content-length'] ?? '');
            if (length == null || length <= 0) return null;
            _remoteLengthCache[key] = length;
            return length;
          } catch (_) {
            return null;
          }
        });
      }
    }

    var total = 0;
    for (var i = 0; i < checks.length; i += 12) {
      final batch = await Future.wait(checks.skip(i).take(12).map((check) => check()));
      if (batch.any((size) => size == null)) return null;
      total += batch.cast<int>().fold<int>(0, (sum, size) => sum + size);
    }
    return total;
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
