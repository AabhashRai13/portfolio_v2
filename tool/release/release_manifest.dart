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

/// A published post, as far as the next deploy needs to know it.
typedef LivePost = ({String id, String slug, List<String> formerSlugs});

/// What a release holds. It is served beside the site, so the next deploy, the
/// check after an upload and a rollback all know what is live.
class ReleaseManifest {
  const ReleaseManifest({
    required this.id,
    required this.commit,
    required this.builtAt,
    required this.appFolders,
    required this.files,
    this.carriedFolders = const [],
    this.carriedAssets = const [],
    this.posts = const [],
    this.postsHash = '',
    this.isRollback = false,
  });

  factory ReleaseManifest.fromJson(Map<String, Object?> json) =>
      ReleaseManifest(
        id: json['id']! as String,
        commit: json['commit']! as String,
        builtAt: DateTime.parse(json['builtAt']! as String),
        // A release from before the phone and the games were split has one.
        appFolders: (json['appFolders'] as List? ?? [json['appFolder']])
            .cast<String>(),
        carriedFolders: (json['carriedFolders']! as List).cast<String>(),
        carriedAssets: (json['carriedAssets'] as List? ?? []).cast<String>(),
        posts: [
          for (final post
              in (json['posts'] as List? ?? []).cast<Map<String, Object?>>())
            (
              id: post['id']! as String,
              slug: post['slug']! as String,
              formerSlugs: (post['formerSlugs']! as List).cast<String>(),
            ),
        ],
        postsHash: json['postsHash'] as String? ?? '',
        isRollback: json['isRollback']! as bool,
        files: (json['files']! as Map).cast<String, String>(),
      );

  factory ReleaseManifest.readFrom(Directory release) {
    final file = File('${release.path}/$fileName');
    if (!file.existsSync()) {
      throw ReleaseException('${release.path} has no $fileName');
    }
    return ReleaseManifest.readFile(file);
  }

  factory ReleaseManifest.readFile(File file) {
    try {
      return ReleaseManifest.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
      );
    } on Object catch (error) {
      throw ReleaseException('${file.path} is broken: $error');
    }
  }

  static const String fileName = 'deploy-manifest.json';

  final String id;
  final String commit;
  final DateTime builtAt;

  /// Where the Flutter apps of this release live, such as
  /// `game-app/0123456789ab`.
  final List<String> appFolders;

  /// App folders of the release before, kept so a page someone already has
  /// open can still load the rest of its app.
  final List<String> carriedFolders;

  /// Files of the HTML pages of the release before, kept for the same reason.
  final List<String> carriedAssets;

  final List<LivePost> posts;

  /// Changes only when a reader would see a difference in the posts.
  final String postsHash;
  final bool isRollback;

  /// Every file but the manifest itself, with the SHA-256 of its contents.
  final Map<String, String> files;

  ReleaseManifest copyWith({
    Map<String, String>? files,
    List<String>? carriedFolders,
    List<String>? carriedAssets,
    List<LivePost>? posts,
    bool? isRollback,
  }) => ReleaseManifest(
    id: id,
    commit: commit,
    builtAt: builtAt,
    appFolders: appFolders,
    posts: posts ?? this.posts,
    postsHash: postsHash,
    files: files ?? this.files,
    carriedFolders: carriedFolders ?? this.carriedFolders,
    carriedAssets: carriedAssets ?? this.carriedAssets,
    isRollback: isRollback ?? this.isRollback,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'commit': commit,
    'builtAt': builtAt.toUtc().toIso8601String(),
    'appFolders': appFolders,
    // The tools from before the split read only this. Without it, taking the
    // split back could not be deployed.
    'appFolder': appFolders.last,
    'carriedFolders': carriedFolders,
    'carriedAssets': carriedAssets,
    'posts': [
      for (final (:id, :slug, :formerSlugs) in posts)
        {'id': id, 'slug': slug, 'formerSlugs': formerSlugs},
    ],
    'postsHash': postsHash,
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
