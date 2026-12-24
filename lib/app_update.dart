import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// Keep in sync with `pubspec.yaml` `version:` (name before `+build`).
const String kAppVersionName = '0.1.9';

const String _releasesApi =
    'https://api.github.com/repos/ekdekdekd/connect-mobile/releases?per_page=15';

/// Session-only: versions the user closed the banner for.
final Set<String> _dismissedVersions = <String>{};

/// The newer version the banner is offering, if any.
final ValueNotifier<MobileUpdateOffer?> updateOffer = ValueNotifier(null);

/// True while in a meeting: the banner stays away and nothing gets installed.
final ValueNotifier<bool> inMeeting = ValueNotifier(false);

const MethodChannel _installer = MethodChannel('ekd/update');

void dismissUpdate(MobileUpdateOffer offer) {
  _dismissedVersions.add(offer.version);
  updateOffer.value = null;
}

class MobileUpdateOffer {
  MobileUpdateOffer({
    required this.version,
    required this.apkUrl,
    required this.apkSize,
  });

  final String version;
  final String apkUrl;
  final int apkSize;
}

String normalizeVersion(String raw) {
  var v = raw.trim();
  if (v.startsWith('v') || v.startsWith('V')) {
    v = v.substring(1);
  }
  // Strip Flutter build metadata / Android tag suffixes like `-android`.
  v = v.split('+').first;
  final dash = v.indexOf('-');
  if (dash > 0) {
    final pre = v.substring(dash + 1);
    if (pre == 'android' || pre.startsWith('android.')) {
      v = v.substring(0, dash);
    }
  }
  return v;
}

/// Semver-ish: true when [remote] is strictly newer than [installed].
bool isRemoteNewer(String remote, String installed) {
  final a = normalizeVersion(
    remote,
  ).split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final b = normalizeVersion(
    installed,
  ).split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final len = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < len; i++) {
    final av = i < a.length ? a[i] : 0;
    final bv = i < b.length ? b[i] : 0;
    if (av > bv) return true;
    if (av < bv) return false;
  }
  return false;
}

bool get _isAndroidSideloadTarget {
  if (kIsWeb) return false;
  try {
    return Platform.isAndroid;
  } catch (_) {
    return false;
  }
}

MobileUpdateOffer? _offerFromRelease(Map<String, dynamic> body) {
  if (body['draft'] == true) return null;
  final tag = (body['tag_name'] as String?) ?? '';
  final remote = normalizeVersion(tag);
  if (remote.isEmpty) return null;

  final assets = body['assets'];
  if (assets is! List) return null;
  for (final asset in assets) {
    if (asset is! Map<String, dynamic>) continue;
    final name = (asset['name'] as String?)?.toLowerCase() ?? '';
    final url = asset['browser_download_url'] as String?;
    if (name.endsWith('.apk') && url != null && url.isNotEmpty) {
      return MobileUpdateOffer(
        version: remote,
        apkUrl: url,
        apkSize: (asset['size'] as num?)?.toInt() ?? 0,
      );
    }
  }
  return null;
}

/// Uses the releases list (not `/latest`) so **prereleases** still surface for sideload.
Future<MobileUpdateOffer?> checkGithubApkUpdate({
  String installedVersion = kAppVersionName,
  bool ignoreDismissed = false,
}) async {
  if (!_isAndroidSideloadTarget) return null;

  final res = await http.get(
    Uri.parse(_releasesApi),
    headers: {
      'Accept': 'application/vnd.github+json',
      'User-Agent': 'EKD-Connect-Mobile/$installedVersion',
    },
  );
  if (res.statusCode != 200) return null;
  final decoded = jsonDecode(res.body);
  if (decoded is! List) return null;

  MobileUpdateOffer? best;
  for (final item in decoded) {
    if (item is! Map<String, dynamic>) continue;
    final offer = _offerFromRelease(item);
    if (offer == null) continue;
    if (!isRemoteNewer(offer.version, installedVersion)) continue;
    if (!ignoreDismissed && _dismissedVersions.contains(offer.version))
      continue;
    if (best == null || isRemoteNewer(offer.version, best.version)) {
      best = offer;
    }
  }
  return best;
}

/// Silent check after launch and on return to the app. Failures are ignored.
Future<void> refreshUpdateOffer() async {
  try {
    final offer = await checkGithubApkUpdate();
    if (offer != null) updateOffer.value = offer;
  } catch (_) {
    /* background — stay quiet */
  }
}

/// Downloads the APK into [directory], reporting 0..1. A short file is refused.
Future<File> downloadApk(
  MobileUpdateOffer offer,
  Directory directory, {
  required void Function(double) onProgress,
  http.Client? client,
}) async {
  final http.Client used = client ?? http.Client();
  final folder = Directory('${directory.path}/updates');
  if (await folder.exists()) await folder.delete(recursive: true);
  await folder.create(recursive: true);
  final file = File('${folder.path}/EKD-Connect-${offer.version}.apk');
  try {
    final res = await used.send(http.Request('GET', Uri.parse(offer.apkUrl)));
    if (res.statusCode != 200) {
      throw HttpException('Download answered ${res.statusCode}');
    }
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (offer.apkSize > 0) onProgress(received / offer.apkSize);
      }
    } finally {
      await sink.close();
    }
    if (offer.apkSize > 0 && received != offer.apkSize) {
      throw const HttpException('Download was cut off');
    }
    return file;
  } finally {
    if (client == null) used.close();
  }
}

Future<Directory> updateCacheDirectory() async =>
    Directory((await _installer.invokeMethod<String>('cacheDir'))!);

/// Opens Android's installer. False means the person first has to allow
/// installs from this app; Android shows that screen for them.
/// Android only accepts the file if it is signed with the installed app's key.
Future<bool> installApk(File apk) async =>
    await _installer.invokeMethod<bool>('install', {'path': apk.path}) ?? false;

/// Manual check from Settings — says what it found; ignores dismissals.
Future<void> checkUpdatesManual(BuildContext context) async {
  final t = localeController.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  say(t.t('update.checking'));
  try {
    final offer = await checkGithubApkUpdate(ignoreDismissed: true);
    messenger.hideCurrentSnackBar();
    if (offer == null) {
      say(t.t('update.upToDate'));
      return;
    }
    _dismissedVersions.remove(offer.version);
    updateOffer.value = offer;
  } catch (_) {
    messenger.hideCurrentSnackBar();
    say(t.t('update.failed'));
  }
}
