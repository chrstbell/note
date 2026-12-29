import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../core/config.dart';

/// A newer release published for the app.
class UpdateInfo {
  const UpdateInfo({
    required this.tagName,
    required this.versionName,
    required this.buildNumber,
    required this.notes,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  /// Release tag as published (for example `v1.0.1`).
  final String tagName;

  /// Version shown to the user (for example `1.0.1`).
  final String versionName;

  /// Build number from tags like `v1.0.1+12`, or 0 when the tag has none.
  final int buildNumber;

  /// Release notes written on GitHub.
  final String notes;

  /// Direct URL of the APK asset attached to the release.
  final String downloadUrl;

  /// Expected APK size in bytes, or 0 when GitHub did not report it.
  final int sizeBytes;

  /// File name used inside the app's private updates folder.
  String get fileName {
    final safe = tagName.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    return 'note-update-$safe.apk';
  }
}

/// Result of a manual or automatic update check.
enum UpdateCheckOutcome { available, upToDate, failed, skipped }

class UpdateException implements Exception {
  const UpdateException(this.message);

  final String message;

  @override
  String toString() => 'UpdateException: $message';
}

/// Thrown when a running download is cancelled (for example on sign-out).
class UpdateCancelled implements Exception {
  const UpdateCancelled();
}

/// Strips a leading `v` and any pre-release suffix from a version string.
String stripVersionPrefix(String value) {
  var v = value.trim();
  if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
  final dash = v.indexOf('-');
  if (dash >= 0) v = v.substring(0, dash);
  return v;
}

int _buildNumberOf(String value) {
  final plus = value.indexOf('+');
  if (plus < 0) return 0;
  return int.tryParse(value.substring(plus + 1).trim()) ?? 0;
}

/// Compares app versions such as `1.0.1` or `1.0.1+2`.
///
/// Returns a negative number when [a] is older than [b], zero when both are
/// the same version, and a positive number when [a] is newer.
int compareAppVersions(String a, String b) {
  List<int> parse(String value) {
    var v = stripVersionPrefix(value);
    final plus = v.indexOf('+');
    var build = 0;
    if (plus >= 0) {
      build = int.tryParse(v.substring(plus + 1).trim()) ?? 0;
      v = v.substring(0, plus);
    }
    final parts = v
        .split('.')
        .map((part) => int.tryParse(part.trim()) ?? 0)
        .toList();
    if (parts.isEmpty) parts.add(0);
    return [...parts, build];
  }

  final pa = parse(a);
  final pb = parse(b);
  final length = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < length; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// Checks GitHub Releases for a newer version of the app and downloads the
/// release APK directly inside the app.
class UpdateService {
  UpdateService({
    http.Client? client,
    String? repo,
    Future<String> Function()? currentVersion,
  }) : _client = client ?? http.Client(),
       _repo = _normalizeRepo(repo ?? AppConfig.updateRepo),
       _currentVersion = currentVersion ?? _readCurrentVersion;

  static const Duration requestTimeout = Duration(seconds: 15);
  static const Duration downloadTimeout = Duration(seconds: 30);
  static const Duration downloadIdleTimeout = Duration(seconds: 30);

  final http.Client _client;
  final String _repo;
  final Future<String> Function() _currentVersion;

  String get repo => _repo;

  static String _normalizeRepo(String value) {
    var repo = value.trim();
    final uri = Uri.tryParse(repo);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host == 'github.com') {
      repo = uri.path;
    }
    repo = repo.replaceAll(RegExp(r'^/+|/+$'), '');
    if (repo.endsWith('.git')) repo = repo.substring(0, repo.length - 4);
    return repo.isEmpty ? 'chrstbell/note' : repo;
  }

  static Future<String> _readCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    final build = int.tryParse(info.buildNumber) ?? 0;
    return build > 0 ? '${info.version}+$build' : info.version;
  }

  /// Asks GitHub for the latest published release.
  ///
  /// Returns `null` when there is no release yet, when the latest release has
  /// no APK attached, or when it is not newer than the installed version.
  /// Throws [UpdateException] on network or server errors.
  Future<UpdateInfo?> checkForUpdate() async {
    final uri = Uri.parse(
      'https://api.github.com/repos/$_repo/releases/latest',
    );
    http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
              'User-Agent': 'Note-Android-Updater',
            },
          )
          .timeout(requestTimeout);
    } catch (e) {
      throw UpdateException('network: $e');
    }
    // A repository without any published release answers 404: not an error,
    // there is simply nothing to install yet.
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw UpdateException('http ${response.statusCode}');
    }

    Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const UpdateException('invalid response');
    }
    if (decoded is! Map) throw const UpdateException('invalid response');
    final tag = (decoded['tag_name'] as String? ?? '').trim();
    if (tag.isEmpty ||
        decoded['draft'] == true ||
        decoded['prerelease'] == true) {
      return null;
    }

    String? downloadUrl;
    var sizeBytes = 0;
    final assets = decoded['assets'];
    if (assets is List) {
      for (final raw in assets) {
        if (raw is! Map) continue;
        final name = (raw['name'] as String? ?? '').trim().toLowerCase();
        final url = raw['browser_download_url'] as String? ?? '';
        if (!name.endsWith('.apk') || url.isEmpty) continue;
        final preferred = name == 'app-release.apk';
        if (downloadUrl == null || preferred) {
          downloadUrl = url;
          sizeBytes = (raw['size'] as num?)?.toInt() ?? 0;
          if (preferred) break;
        }
      }
    }
    if (downloadUrl == null) return null;

    final current = await _currentVersion();
    if (compareAppVersions(tag, current) <= 0) return null;

    final versionName = stripVersionPrefix(tag).split('+').first;
    return UpdateInfo(
      tagName: tag,
      versionName: versionName,
      buildNumber: _buildNumberOf(tag),
      notes: (decoded['body'] as String? ?? '').trim(),
      downloadUrl: downloadUrl,
      sizeBytes: sizeBytes,
    );
  }

  /// Downloads [info]'s APK into [directory].
  ///
  /// The file is written to a `.part` file first and only renamed to its
  /// final name after it looks like a complete APK, so a broken download is
  /// never offered for installation. [onProgress] is called with the number
  /// of bytes received and the total when known.
  Future<File> downloadApk(
    UpdateInfo info, {
    required Directory directory,
    void Function(int received, int? total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    await directory.create(recursive: true);
    final target = File(p.join(directory.path, info.fileName));
    final part = File('${target.path}.part');
    if (await part.exists()) await part.delete();
    if (await target.exists()) await target.delete();

    final request = http.Request('GET', Uri.parse(info.downloadUrl))
      ..headers['User-Agent'] = 'Note-Android-Updater'
      ..headers['Accept'] = 'application/octet-stream';

    http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(downloadTimeout);
    } catch (e) {
      throw UpdateException('download: $e');
    }
    if (response.statusCode != 200) {
      throw UpdateException('download http ${response.statusCode}');
    }

    final total =
        (response.contentLength != null && response.contentLength! > 0)
        ? response.contentLength
        : (info.sizeBytes > 0 ? info.sizeBytes : null);

    final sink = part.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(downloadIdleTimeout)) {
        if (isCancelled?.call() ?? false) throw const UpdateCancelled();
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
      await sink.flush();
      await sink.close();
    } catch (e) {
      try {
        await sink.close();
      } catch (_) {}
      if (await part.exists()) {
        try {
          await part.delete();
        } catch (_) {}
      }
      if (e is UpdateCancelled) rethrow;
      throw UpdateException('download: $e');
    }

    // Guard against HTML error pages or cut-off transfers that still claim
    // success: an APK is a ZIP archive and must match the advertised size.
    var valid = received >= 1024;
    if (valid) {
      final raf = await part.open();
      try {
        final magic = await raf.read(2);
        valid = magic.length == 2 && magic[0] == 0x50 && magic[1] == 0x4B;
      } finally {
        await raf.close();
      }
    }
    if (valid && info.sizeBytes > 0 && received != info.sizeBytes) {
      valid = false;
    }
    if (!valid) {
      try {
        await part.delete();
      } catch (_) {}
      throw const UpdateException('incomplete download');
    }
    return part.rename(target.path);
  }

  /// Removes leftover downloads, optionally keeping one file.
  Future<void> cleanDownloads(Directory directory, {String? keepPath}) async {
    if (!await directory.exists()) return;
    try {
      await for (final entity in directory.list()) {
        if (entity is! File) continue;
        if (!entity.path.endsWith('.apk') && !entity.path.endsWith('.part')) {
          continue;
        }
        if (keepPath != null && p.equals(entity.path, keepPath)) continue;
        try {
          await entity.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }
}

/// Native Android bridge that hands the downloaded APK to the system package
/// installer (see `MainActivity` and `res/xml/update_paths.xml`).
class UpdateInstaller {
  const UpdateInstaller([
    this._channel = const MethodChannel('id.chrstbell.note/updater'),
  ]);

  final MethodChannel _channel;

  /// Creates (if needed) and returns the app's private updates folder, or
  /// `null` when the native side is not available.
  Future<String?> updatesDirectory() async {
    try {
      return await _channel.invokeMethod<String>('updatesDir');
    } catch (_) {
      return null;
    }
  }

  /// Whether Note is currently allowed to install unknown apps.
  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _channel.invokeMethod<bool>('canInstall') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the system screen where "Install unknown apps" can be allowed for
  /// Note. Returns whether the settings screen was opened.
  Future<bool> openInstallPermissionSettings() async {
    try {
      return await _channel.invokeMethod<bool>('openInstallSettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Launches the system installer for [path]. Returns `ok`, `permission`,
  /// `missing` or `error`.
  Future<String> installApk(String path) async {
    try {
      return await _channel.invokeMethod<String>('installApk', {
            'path': path,
          }) ??
          'error';
    } catch (_) {
      return 'error';
    }
  }
}
