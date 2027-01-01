import 'dart:io';

/// The PATH on which each name runs the script given for it.
String pathWith(Map<String, String> scripts, {required Directory within}) {
  final tools = Directory('${within.path}/tools')..createSync();
  scripts.forEach((name, script) {
    File('${tools.path}/$name').writeAsStringSync(script.trimLeft());
    Process.runSync('chmod', ['+x', '${tools.path}/$name']);
  });
  return '${tools.path}:${Platform.environment['PATH']}';
}

/// Keeps assets in a folder per tag, as the real one keeps them on GitHub.
const githubStandIn = r'''
#!/usr/bin/env bash
echo "$*" >> "$SHELF/calls"
if [ -n "${OUTAGE:-}" ]; then echo "$OUTAGE" >&2; exit 1; fi
shift; action=$1; tag=$2; shift 2
case "$action" in
  view) [ -d "$SHELF/$tag" ] || { echo 'release not found' >&2; exit 1; }; ls "$SHELF/$tag" ;;
  create) mkdir "$SHELF/$tag" ;;
  upload) cp "$1" "$SHELF/$tag/" ;;
  download) cp "$SHELF/$tag/$2" "$4/" ;;
  delete-asset) rm "$SHELF/$tag/$1" ;;
esac
''';
