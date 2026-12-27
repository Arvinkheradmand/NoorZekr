import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'quran.dart';

/// Recitation files kept on the device: one mp3 per verse, downloaded from everyayah.com the first time and then reused offline.
class AudioCache {
  static final http.Client _http = http.Client();
  static final Map<String, Future<String>> _inflight = {};
  static Directory? _root;

  // Exact remote sizes are memoized per reciter/surah for this app session.
  static final Map<String, Future<int?>> _exactSurahSizeCache = {};
  static final Map<String, int> _storedExactSurahSizes = {};
  static final Map<String, int> _storedExactSurahSavedAt = {};
  static final Map<String, Future<void>> _sizeWarmups = {};
  static final Set<String> _sizeWarmupCompleted = {};
  static Future<void>? _sizeCacheLoad;
  static Future<void> _sizeCacheWrites = Future<void>.value();

  static Future<File> _sizeCacheFile() async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}${Platform.pathSeparator}audio_sizes.json');
  }

  static Future<void> _loadStoredExactSizes() {
    return _sizeCacheLoad ??= () async {
      try {
        final file = await _sizeCacheFile();
        if (!await file.exists()) return;
        final decoded = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final legacySavedAt = decoded['savedAt'] as int? ?? 0;
        final sizes = decoded['sizes'];
        final timestamps = decoded['timestamps'];
        final now = DateTime.now().millisecondsSinceEpoch;
        if (sizes is Map) {
          for (final entry in sizes.entries) {
            final key = entry.key.toString();
            final value = entry.value;
            final savedAt = timestamps is Map ? (timestamps[key] as int? ?? legacySavedAt) : legacySavedAt;
            if (value is int && value >= 0 && savedAt > 0 && now - savedAt <= const Duration(days: 30).inMilliseconds) {
              _storedExactSurahSizes[key] = value;
              _storedExactSurahSavedAt[key] = savedAt;
            }
          }
        }
      } catch (_) {
        _storedExactSurahSizes.clear();
      }
    }();
  }

  static Future<void> _persistStoredExactSizes() {
    _sizeCacheWrites = _sizeCacheWrites.then((_) async {
      final file = await _sizeCacheFile();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'sizes': _storedExactSurahSizes,
        'timestamps': _storedExactSurahSavedAt,
      }), flush: true);
      if (await file.exists()) await file.delete();
      await temp.rename(file.path);
    }).catchError((_) {});
    return _sizeCacheWrites;
  }
  static int _activeHeadRequests = 0;
  static final Queue<Completer<void>> _headWaiters = Queue<Completer<void>>();
  static const int _maxHeadRequests = 32;

  static Future<void> _acquireHeadSlot() async {
    if (_activeHeadRequests < _maxHeadRequests) {
      _activeHeadRequests++;
      return;
    }
    final waiter = Completer<void>();
    _headWaiters.addLast(waiter);
    await waiter.future;
  }

  static void _releaseHeadSlot() {
    if (_headWaiters.isNotEmpty) {
      _headWaiters.removeFirst().complete();
    } else {
      _activeHeadRequests--;
    }
  }

  static Future<int?> _remoteFileBytes(String reciter, int surah, int ayah) async {
    await _acquireHeadSlot();
    try {
      final response = await _http
          .head(Uri.parse('https://everyayah.com/data/$reciter/${fileName(surah, ayah)}'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200 && response.statusCode != 206) return null;
      return response.contentLength;
    } catch (_) {
      return null;
    } finally {
      _releaseHeadSlot();
    }
  }

  /// Returns the exact remaining bytes for one surah. Only HEAD metadata is
  /// requested; no audio payload is downloaded during size verification.
  /// A null result means the host did not provide a reliable Content-Length.
  static Future<int?> downloadBytesForSurah(String reciter, int surah) async {
    await _loadStoredExactSizes();
    final key = '$reciter/$surah';
    final savedAt = _storedExactSurahSavedAt[key] ?? 0;
    if (_storedExactSurahSizes.containsKey(key) && DateTime.now().millisecondsSinceEpoch - savedAt <= const Duration(days: 30).inMilliseconds) {
      return _storedExactSurahSizes[key];
    }
    _storedExactSurahSizes.remove(key);
    _storedExactSurahSavedAt.remove(key);
    final future = _exactSurahSizeCache.putIfAbsent(key, () async {
      final cached = await root();
      final dir = Directory('${cached.path}${Platform.pathSeparator}$reciter');
      final count = Quran.I.surah(surah).ayahs.length;
      final sizes = await Future.wait<int?>([
        for (var ayah = 1; ayah <= count; ayah++) () async {
          final local = File('${dir.path}${Platform.pathSeparator}${fileName(surah, ayah)}');
          if (await local.exists()) {
            final length = await local.length();
            if (length > 1024) return 0;
          }
          return _remoteFileBytes(reciter, surah, ayah);
        }(),
      ]);
      var total = 0;
      for (final size in sizes) {
        if (size == null) return null;
        if (size > 0) total += size;
      }
      return total;
    });
    final size = await future;
    if (size == null) {
      _exactSurahSizeCache.remove(key);
      return null;
    }
    _storedExactSurahSizes[key] = size;
    _storedExactSurahSavedAt[key] = DateTime.now().millisecondsSinceEpoch;
    await _persistStoredExactSizes();
    return size;
  }

  static Future<void> _recordDownloadedAudio(String reciter, int surah, int bytes) async {
    await _loadStoredExactSizes();
    final key = '$reciter/$surah';
    final current = _storedExactSurahSizes[key];
    if (current == null || current < bytes) {
      invalidateSurahSize(reciter, surah);
      return;
    }
    _storedExactSurahSizes[key] = current - bytes;
    _storedExactSurahSavedAt[key] = DateTime.now().millisecondsSinceEpoch;
    await _persistStoredExactSizes();
  }

  static void invalidateSurahSize(String reciter, int surah) {
    final key = '$reciter/$surah';
    _exactSurahSizeCache.remove(key);
    _storedExactSurahSizes.remove(key);
    _storedExactSurahSavedAt.remove(key);
    unawaited(_persistStoredExactSizes());
  }

  /// Refreshes exact metadata for every surah of the selected reciter in the background.
  /// Each surah is persisted independently, so interruption never discards completed work.
  static Future<void> warmExactAudioSizes(String reciter) {
    if (_sizeWarmupCompleted.contains(reciter)) return Future<void>.value();
    return _sizeWarmups.putIfAbsent(reciter, () async {
      try {
        await _loadStoredExactSizes();
        for (var surah = 1; surah <= 114; surah++) {
          final key = '$reciter/$surah';
          final savedAt = _storedExactSurahSavedAt[key] ?? 0;
          final fresh = _storedExactSurahSizes.containsKey(key) &&
              DateTime.now().millisecondsSinceEpoch - savedAt <= const Duration(days: 30).inMilliseconds;
          if (!fresh) {
            try { await downloadBytesForSurah(reciter, surah); } catch (_) {}
          }
          // Yield between surahs to keep startup and foreground interactions responsive.
          await Future<void>.delayed(const Duration(milliseconds: 60));
        }
        _sizeWarmupCompleted.add(reciter);
      } finally {
        _sizeWarmups.remove(reciter);
      }
    });
  }

  /// Exact total for the selected surahs. Per-file requests are bounded and
  /// shared with the sizes already being displayed in the list.
  static Future<int?> downloadBytesForSurahs(String reciter, List<int> surahs) async {
    final sizes = await Future.wait<int?>([
      for (final surah in surahs) downloadBytesForSurah(reciter, surah),
    ]);
    var total = 0;
    for (final size in sizes) {
      if (size == null) return null;
      total += size;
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
        await _recordDownloadedAudio(reciter, s, res.bodyBytes.length);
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
    _storedExactSurahSizes.clear();
    _storedExactSurahSavedAt.clear();
    _exactSurahSizeCache.clear();
    await _persistStoredExactSizes();
    await root();
  }
}
