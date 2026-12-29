import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Stops a release, with the reason in words.
class ReleaseException implements Exception {
  const ReleaseException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// What a release holds. It is served beside the site, so the next deploy, the
/// check after an upload and a rollback all know what is live.
class ReleaseManifest {
  const ReleaseManifest({
    required this.id,
    required this.commit,
    required this.builtAt,
    required this.appFolder,
    required this.files,
    this.carriedFolders = const [],
    this.isRollback = false,
  });

  factory ReleaseManifest.fromJson(Map<String, Object?> json) =>
      ReleaseManifest(
        id: json['id']! as String,
        commit: json['commit']! as String,
        builtAt: DateTime.parse(json['builtAt']! as String),
        appFolder: json['appFolder']! as String,
        carriedFolders: (json['carriedFolders']! as List).cast<String>(),
        isRollback: json['isRollback']! as bool,
        files: (json['files']! as Map).cast<String, String>(),
      );

  factory ReleaseManifest.readFrom(Directory release) {
    final file = File('${release.path}/$fileName');
    if (!file.existsSync()) {
      throw ReleaseException('${release.path} has no $fileName');
    }
    try {
      return ReleaseManifest.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
      );
    } on Object catch (error) {
      throw ReleaseException('$fileName in ${release.path} is broken: $error');
    }
  }

  static const String fileName = 'deploy-manifest.json';

  final String id;
  final String commit;
  final DateTime builtAt;

  /// Where the Flutter app of this release lives, such as `app/0123456789ab`.
  final String appFolder;

  /// App folders of the release before, kept so a page someone already has
  /// open can still load the rest of its app.
  final List<String> carriedFolders;
  final bool isRollback;

  /// Every file but the manifest itself, with the SHA-256 of its contents.
  final Map<String, String> files;

  Map<String, Object?> toJson() => {
    'id': id,
    'commit': commit,
    'builtAt': builtAt.toUtc().toIso8601String(),
    'appFolder': appFolder,
    'carriedFolders': carriedFolders,
    'isRollback': isRollback,
    'files': files,
  };

  void writeTo(Directory release) =>
      File(
        '${release.path}/$fileName',
      ).writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(toJson())}\n',
      );
}

String hashOf(File file) => sha256.convert(file.readAsBytesSync()).toString();

/// Every file under [folder] by its path within it, in a steady order.
Map<String, File> filesIn(Directory folder) {
  final root = folder.absolute.path;
  final files = {
    for (final file
        in folder.absolute.listSync(recursive: true).whereType<File>())
      file.path.substring(root.length + 1): file,
  };
  return {for (final path in files.keys.toList()..sort()) path: files[path]!};
}
