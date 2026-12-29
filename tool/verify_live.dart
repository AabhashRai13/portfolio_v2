import 'dart:io';

import 'release/live_check.dart';

/// `dart run tool/verify_live.dart <address> <release folder>`
Future<void> main(List<String> arguments) async {
  final [address, release] = arguments;
  final report = await LiveCheck(
    site: Uri.parse(address),
    release: Directory(release),
  ).run();
  for (final note in report.notes) {
    stdout.writeln('Note: $note');
  }
  for (final problem in report.problems) {
    stderr.writeln('Problem: $problem');
  }
  if (report.problems.isEmpty) stdout.writeln('$address matches the release.');
  exitCode = report.problems.isEmpty ? 0 : 1;
}
