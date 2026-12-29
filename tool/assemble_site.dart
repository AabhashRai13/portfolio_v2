import 'dart:io';

import 'release/assemble.dart';
import 'release/html_site.dart';
import 'release/release_manifest.dart';

const _usage = '''
dart run tool/assemble_site.dart --games <folder> --phone <folder> --html <folder> --snapshot <file> --output <folder> --commit <sha> [--previous <folder>]
dart run tool/assemble_site.dart --rollback <folder> [--previous <folder>] [--live <deploy-manifest.json>] [--accept-post-changes true]''';

void main(List<String> arguments) {
  final options = _read(arguments);
  Directory? folder(String name) =>
      options[name] == null ? null : Directory(options[name]!);

  try {
    final rollback = folder('rollback');
    final manifest = rollback != null
        ? prepareRollback(
            release: rollback,
            replaced: folder('previous'),
            live: options['live'] == null
                ? null
                : ReleaseManifest.readFile(File(options['live']!)),
            acceptPostChanges: options['accept-post-changes'] == 'true',
          )
        : assembleSite(
            gamesBuild: folder('games')!,
            phoneBuild: folder('phone')!,
            output: folder('output')!,
            commit: options['commit']!,
            builtAt: DateTime.now(),
            previous: folder('previous'),
            html: HtmlSite.read(
              build: folder('html')!,
              snapshot: File(options['snapshot']!),
            ),
          );
    stdout.writeln(manifest.id);
  } on ReleaseException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}

Map<String, String> _read(List<String> arguments) {
  final options = <String, String>{};
  for (var index = 0; index + 1 < arguments.length; index += 2) {
    options[arguments[index].replaceFirst('--', '')] = arguments[index + 1];
  }
  final isComplete =
      options.keys.toSet().containsAll({
        'games',
        'phone',
        'html',
        'snapshot',
        'output',
        'commit',
      }) ||
      options.containsKey('rollback');
  if (arguments.length.isOdd || !isComplete) {
    stderr.writeln(_usage);
    exit(64);
  }
  return options;
}
