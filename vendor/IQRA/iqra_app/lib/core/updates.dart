import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'quran.dart';

const kRepo = 'Arvinkheradmand/NoorZekr';
const _geo = MethodChannel('iqra/geo');

class _Asset {
  const _Asset(this.name, this.url, this.size);
  final String name, url;
  final int size;
}

/// Looks for a newer release on GitHub (at start-up, or when asked) and installs it: on Android the new APK is downloaded
/// and handed to the system installer; on Windows the installer is downloaded and run, and the app starts again.
class UpdateChecker extends ChangeNotifier {
  String current = '';
  String? latest;
  String? url;
  String releaseNotes = '';
  bool checking = false;
  bool checkedOnce = false;
  String? message;
  List<_Asset> _assets = const [];

  bool downloading = false;
  double progress = 0;
  String? installMessage;

  /// Android: the finished download, waiting to be installed.
  String? readyPath;
  bool get ready => readyPath != null && available;

  /// The person closed the notice for this run of the app (it comes back next time, and while a download is under way).
  bool dismissed = false;
  void dismiss() {
    dismissed = true;
    notifyListeners();
  }

  @visibleForTesting
  void debugOffer(String version) {
    current = '3.7.0';
    latest = version;
    dismissed = false;
    notifyListeners();
  }

  /// Whether the notice that sits on every screen should show.
  bool get showBanner => available && !personal && (!dismissed || downloading || ready);

  bool get available => latest != null && current.isNotEmpty && _newer(latest!, current);

  /// A personal copy (it carries the licensed mushaf fonts): the public update does not have them, so it must never replace this one.
  bool get personal => Quran.I.hasQcf;

  static bool _newer(String a, String b) {
    List<int> p(String s) => s.split('.').map((x) => int.tryParse(x.replaceAll(RegExp(r'\D'), '')) ?? 0).toList();
    final x = p(a), y = p(b);
    for (var i = 0; i < 3; i++) {
      final u = i < x.length ? x[i] : 0, v = i < y.length ? y[i] : 0;
      if (u != v) return u > v;
    }
    return false;
  }

  String statusText(String language) {
    final fa = language == 'fa', ar = language == 'ar';
    if (checking) return fa ? 'در حال بررسی نسخه جدید…' : ar ? 'جارٍ التحقق من وجود إصدار جديد…' : 'Checking for updates…';
    if (downloading) return fa ? 'در حال دریافت ${(progress * 100).round()}٪؛ می‌توانید برنامه را ببندید.' : ar ? 'جارٍ التنزيل ${(progress * 100).round()}٪؛ يمكنك إغلاق التطبيق.' : 'Downloading ${(progress * 100).round()}%. You can close the app.';
    final detail = installMessage ?? '';
    if (detail.contains('permission')) return fa ? 'اجازه نصب برنامه را در تنظیمات فعال کنید و دوباره نصب را بزنید.' : ar ? 'اسمح بتثبيت التطبيقات من الإعدادات ثم اضغط تثبيت مجددًا.' : 'Allow app installation in settings, then tap Install again.';
    if (ready) return fa ? 'دریافت کامل شد. برای نصب، لمس کنید.' : ar ? 'اكتمل التنزيل. اضغط للتثبيت.' : 'Downloaded. Tap Install to finish.';
    if (detail.toLowerCase().contains('failed') || detail.toLowerCase().contains('could not')) return fa ? 'عملیات به‌روزرسانی ناموفق بود. اتصال را بررسی و دوباره تلاش کنید.' : ar ? 'تعذّر إكمال التحديث. تحقق من الاتصال وحاول مجددًا.' : 'The update could not be completed. Check your connection and try again.';
    if (available) return fa ? 'نسخه جدید ${latest ?? ''} آماده دریافت است.' : ar ? 'الإصدار الجديد ${latest ?? ''} متاح للتنزيل.' : 'Version ${latest ?? ''} is available.';
    if (checkedOnce && message?.contains('latest version') == true) return fa ? 'از آخرین نسخه استفاده می‌کنید.' : ar ? 'لديك أحدث إصدار.' : 'You have the latest version.';
    if (checkedOnce && message?.contains('Could not check') == true) return fa ? 'بررسی نسخه ممکن نشد؛ اتصال اینترنت را بررسی کنید.' : ar ? 'تعذّر التحقق من الإصدار؛ تحقق من اتصال الإنترنت.' : 'Could not check for updates. Check your connection.';
    return fa ? 'برای بررسی نسخه جدید لمس کنید.' : ar ? 'اضغط للتحقق من وجود إصدار أحدث.' : 'Tap to check for a newer version.';
  }

  DateTime? _lastCheck;

  /// Checks again if the last check was more than half an hour ago (a PC app can stay open for days).
  void checkIfStale() {
    final last = _lastCheck;
    if (last == null || DateTime.now().difference(last) > const Duration(minutes: 30)) check();
  }

  Future<void> check({bool announce = false}) async {
    if (checking) return;
    checking = true;
    if (announce) message = 'Checking…';
    notifyListeners();
    try {
      if (current.isEmpty) current = (await PackageInfo.fromPlatform()).version;
      final res = await http.get(Uri.parse('https://api.github.com/repos/$kRepo/releases?per_page=10'), headers: {'Accept': 'application/vnd.github+json'}).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final releases = (jsonDecode(res.body) as List)
            .whereType<Map<String, dynamic>>()
            .where((release) => release['draft'] != true)
            .toList();
        if (releases.isEmpty) {
          message = 'Could not check for updates.';
        } else {
          // The releases/latest endpoint excludes prereleases. Read the published release list instead,
          // so a published project release is discoverable even if GitHub marks it as a prerelease.
          final j = releases.first;
          final tag = (j['tag_name'] as String).trim();
          latest = tag.startsWith('v') ? tag.substring(1) : tag;
          url = j['html_url'] as String;
          releaseNotes = (j['body'] as String? ?? '').trim();
          _assets = [
            for (final a in (j['assets'] as List? ?? const []))
              _Asset((a as Map)['name'] as String, a['browser_download_url'] as String, (a['size'] as num?)?.toInt() ?? 0),
          ];
          message = available ? (personal ? 'Version $latest is out. This copy includes the licensed fonts, so it is updated from your PC (a new personal build), not from here.' : 'Version $latest is available.') : 'You have the latest version.';
        }
      } else {
        message = 'Could not check for updates.';
      }
    } catch (_) {
      message = 'Could not check. Try again when you are online.';
    }
    checkedOnce = true;
    _lastCheck = DateTime.now();
    checking = false;
    notifyListeners();
  }

  /// True when the update can be installed from inside the app (otherwise the release page is opened).
  bool get canInstallHere {
    if (_assets.isEmpty || personal) return false;
    if (Platform.isAndroid) return true;
    // a portable copy is not replaced by the installer, so it is sent to the download page instead
    if (Platform.isWindows) return Platform.resolvedExecutable.toLowerCase().contains(r'\noorzekr\');
    return false;
  }

  Future<_Asset?> _pick() async {
    if (Platform.isWindows) {
      for (final a in _assets) {
        if (a.name.toLowerCase().endsWith('noorzekr-setup-x64.exe') || a.name.endsWith('Windows-Setup.exe')) return a;
      }
    }
    if (Platform.isAndroid) {
      List<String> abis = const [];
      try {
        abis = (await _geo.invokeMethod<List<Object?>>('abis'))?.cast<String>() ?? const [];
      } catch (_) {}
      final preferred = abis.contains('arm64-v8a')
          ? 'NoorZekr-arm64-v8a-release.apk'
          : abis.contains('armeabi-v7a')
              ? 'NoorZekr-armeabi-v7a-release.apk'
              : abis.contains('x86_64')
                  ? 'NoorZekr-x86_64-release.apk'
                  : null;
      if (preferred != null) {
        for (final a in _assets) {
          if (a.name == preferred) return a;
        }
      }
      for (final a in _assets) {
        if (a.name == 'NoorZekr-Universal-release.apk') return a;
      }
      for (final a in _assets) {
        if (a.name.toLowerCase().endsWith('.apk')) return a;
      }
    }
    return null;
  }

  Future<void> _installApk(String path) async {
    try {
      final r = await _geo.invokeMethod<String>('installApk', {'path': path});
      installMessage = r == 'permission' ? 'Allow NoorZekr to install apps in the settings page that opened, then tap Install again.' : 'Follow the prompt to finish updating.';
    } catch (e) {
      installMessage = 'The update could not be installed ($e).';
    }
    notifyListeners();
  }

  /// Streams the selected release asset into the app's private support directory.
  /// Progress is reported by the app itself; Android then opens the package installer.
  Future<void> install() async {
    if (downloading || personal) return;
    if (Platform.isAndroid && readyPath != null && File(readyPath!).existsSync()) {
      await _installApk(readyPath!);
      return;
    }
    final asset = await _pick();
    if (asset == null || !canInstallHere) {
      if (url != null) await launchUrl(Uri.parse(url!), mode: LaunchMode.externalApplication);
      return;
    }

    downloading = true;
    progress = 0;
    readyPath = null;
    installMessage = 'Starting the download…';
    notifyListeners();

    final client = http.Client();
    try {
      final dir = await getApplicationSupportDirectory();
      await dir.create(recursive: true);
      final file = File('${dir.path}${Platform.pathSeparator}${asset.name}');
      final part = File('${file.path}.part');

      if (await file.exists() && asset.size > 0 && await file.length() == asset.size) {
        if (Platform.isAndroid) {
          readyPath = file.path;
          await _installApk(file.path);
        } else {
          await _runInstaller(file);
        }
        return;
      }

      var have = await part.exists() ? await part.length() : 0;
      if (asset.size > 0 && have >= asset.size) {
        await part.delete();
        have = 0;
      }

      Future<http.StreamedResponse> sendRequest(int offset) async {
        final request = http.Request('GET', Uri.parse(asset.url));
        if (offset > 0) request.headers['Range'] = 'bytes=$offset-';
        return client.send(request).timeout(const Duration(seconds: 30));
      }

      var response = await sendRequest(have);
      if (response.statusCode == 416 && have > 0) {
        await response.stream.drain<void>();
        if (await part.exists()) await part.delete();
        have = 0;
        response = await sendRequest(0);
      }
      if (response.statusCode != 200 && response.statusCode != 206) {
        await response.stream.drain<void>();
        throw 'download failed (${response.statusCode})';
      }
      if (response.statusCode == 200) have = 0;

      final total = asset.size > 0
          ? asset.size
          : (response.contentLength ?? 0) + have;
      var received = have;
      var lastNotify = DateTime.fromMillisecondsSinceEpoch(0);
      final sink = part.openWrite(mode: have > 0 ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in response.stream.timeout(const Duration(seconds: 60))) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) {
            progress = (received / total).clamp(0.0, 1.0).toDouble();
            final now = DateTime.now();
            if (now.difference(lastNotify) >= const Duration(milliseconds: 180) || received >= total) {
              lastNotify = now;
              installMessage = 'Downloading ${(progress * 100).round()}%';
              notifyListeners();
            }
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      final downloadedLength = await part.length();
      if (asset.size > 0 && downloadedLength != asset.size) {
        throw 'download incomplete (${(downloadedLength / asset.size * 100).round()}%). Tap Update to resume';
      }
      if (await file.exists()) await file.delete();
      await part.rename(file.path);
      progress = 1;

      if (Platform.isAndroid) {
        readyPath = file.path;
        await _installApk(file.path);
      } else {
        await _runInstaller(file);
      }
    } catch (e) {
      installMessage = 'The update could not finish: $e.';
    } finally {
      client.close();
      downloading = false;
      notifyListeners();
    }
  }

  Future<void> _runInstaller(File setup) async {
    installMessage = 'Opening the installer…';
    progress = 1;
    notifyListeners();

    // Start Inno Setup directly in the interactive desktop session. A hidden
    // PowerShell parent can swallow or obscure the UAC/setup window on Windows.
    // Inno Setup is configured to close the running app and launch the new
    // installed copy after a successful installation.
    final process = await Process.start(
      setup.path,
      const [],
      mode: ProcessStartMode.detached,
      runInShell: false,
    );
    if (process.pid <= 0) {
      throw StateError('The Windows installer did not start.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 900));
    exit(0);
  }
}
