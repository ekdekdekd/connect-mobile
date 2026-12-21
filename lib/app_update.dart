import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n.dart';

/// Keep in sync with `pubspec.yaml` `version:` (name before `+build`).
const String kAppVersionName = '0.1.9';

const String _releasesApi =
    'https://api.github.com/repos/ekdekdekd/connect-mobile/releases?per_page=15';
const String _releasesPage =
    'https://github.com/ekdekdekd/connect-mobile/releases';

/// Session-only: versions the user tapped **Update later** for (AndVPN-style dismiss).
final Set<String> _dismissedVersions = <String>{};

class MobileUpdateOffer {
  MobileUpdateOffer({
    required this.version,
    required this.apkUrl,
    required this.releaseNotes,
    required this.htmlUrl,
  });

  final String version;
  final String apkUrl;
  final String releaseNotes;
  final String htmlUrl;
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

  String? apkUrl;
  final assets = body['assets'];
  if (assets is List) {
    for (final asset in assets) {
      if (asset is! Map<String, dynamic>) continue;
      final name = (asset['name'] as String?)?.toLowerCase() ?? '';
      final url = asset['browser_download_url'] as String?;
      if (name.endsWith('.apk') && url != null && url.isNotEmpty) {
        apkUrl = url;
        break;
      }
    }
  }
  if (apkUrl == null) return null;

  return MobileUpdateOffer(
    version: remote,
    apkUrl: apkUrl,
    releaseNotes: (body['body'] as String?)?.trim() ?? '',
    htmlUrl: (body['html_url'] as String?) ?? _releasesPage,
  );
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

Future<void> openUpdateDownload(MobileUpdateOffer offer) async {
  final uri = Uri.parse(offer.apkUrl);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    await launchUrl(
      Uri.parse(offer.htmlUrl),
      mode: LaunchMode.externalApplication,
    );
  }
}

/// Silent check used after launch. Failures are ignored. Never forced.
Future<void> maybePromptGithubUpdate(BuildContext context) async {
  try {
    final offer = await checkGithubApkUpdate();
    if (offer == null || !context.mounted) return;
    await showUpdateDialog(context, offer);
  } catch (_) {
    /* background — stay quiet */
  }
}

Future<void> showUpdateDialog(
  BuildContext context,
  MobileUpdateOffer offer,
) async {
  final t = localeController.l10n;
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      return AlertDialog(
        title: Text(
          t.t('update.availableTitle').replaceAll('{version}', offer.version),
        ),
        content: Text(
          offer.releaseNotes.isEmpty
              ? t.t('update.availableBody')
              : offer.releaseNotes.length > 280
              ? '${offer.releaseNotes.substring(0, 279)}…'
              : offer.releaseNotes,
        ),
        actions: [
          TextButton(
            onPressed: () {
              _dismissedVersions.add(offer.version);
              Navigator.pop(ctx);
            },
            child: Text(t.t('update.later')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await openUpdateDownload(offer);
            },
            child: Text(t.t('update.now')),
          ),
        ],
      );
    },
  );
}

/// Manual check from Settings — surfaces errors; ignores session dismissals.
Future<void> checkUpdatesManual(BuildContext context) async {
  final t = localeController.l10n;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      content: Row(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 16),
          Expanded(child: Text(t.t('update.checking'))),
        ],
      ),
    ),
  );
  try {
    final offer = await checkGithubApkUpdate(ignoreDismissed: true);
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (offer == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.t('update.upToDate'))));
      return;
    }
    await showUpdateDialog(context, offer);
  } catch (e) {
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${t.t('update.failed')}: $e')));
  }
}
