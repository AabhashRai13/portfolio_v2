import 'dart:convert';
import 'dart:io';

typedef ServerAnswer = ({
  int status,
  String? location,
  String body,
  Map<String, String> headers,
});

/// Runs Apache over a folder, so `.htaccess` is tested by a real server.
class ApacheSite {
  ApacheSite._(this._home, this._config, this.address);

  final Directory _home;
  final File _config;
  final Uri address;

  static const List<String> _servers = [
    '/usr/sbin/httpd',
    '/usr/sbin/apache2',
  ];
  static const List<String> _moduleFolders = [
    '/usr/libexec/apache2',
    '/usr/lib/apache2/modules',
  ];
  static const List<String> _modules = [
    'mpm_prefork',
    'authz_core',
    'unixd',
    'dir',
    'mime',
    'rewrite',
    'headers',
    'autoindex',
  ];

  static String? get _server => _firstThatExists(_servers);

  static bool get isInstalled => _server != null;

  static String? _firstThatExists(List<String> paths) => paths
      .where(
        (path) =>
            FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound,
      )
      .firstOrNull;

  static Future<ApacheSite> serve(Directory root) async {
    final home = await Directory.systemTemp.createTemp('apache_site_');
    final port = await _freePort();
    final modules = _firstThatExists(_moduleFolders)!;
    final config = File('${home.path}/httpd.conf')
      ..writeAsStringSync('''
ServerRoot "${home.path}"
ServerName localhost
Listen 127.0.0.1:$port
PidFile "${home.path}/httpd.pid"
ErrorLog "${home.path}/error.log"
${_modules.map((name) => '<IfModule !${name}_module>\n'
          '<IfFile "$modules/mod_$name.so">\n'
          'LoadModule ${name}_module "$modules/mod_$name.so"\n'
          '</IfFile>\n</IfModule>').join('\n')}
TypesConfig /dev/null
AddType text/html .html
DocumentRoot "${root.resolveSymbolicLinksSync()}"
DirectoryIndex index.html
<Directory "${root.resolveSymbolicLinksSync()}">
  AllowOverride All
  Require all granted
</Directory>
''');
    final site = ApacheSite._(
      home,
      config,
      Uri.parse('http://127.0.0.1:$port/'),
    );
    await site._control('start');
    await site._waitUntilUp();
    return site;
  }

  Future<ServerAnswer> get(
    String path, {
    Map<String, String> headers = const {},
  }) async {
    final client = realHttpClient();
    try {
      final request =
          await client.openUrl('GET', Uri.parse('${address.origin}$path'))
            ..followRedirects = false;
      headers.forEach(request.headers.set);
      final response = await request.close();
      return (
        status: response.statusCode,
        location: response.headers.value(HttpHeaders.locationHeader),
        body: await response.transform(utf8.decoder).join(),
        headers: _flatten(response.headers),
      );
    } finally {
      client.close();
    }
  }

  Future<void> stop() async {
    await _control('stop');
    await _home.delete(recursive: true);
  }

  Future<void> _control(String action) async {
    final result = await Process.run(_server!, [
      '-f',
      _config.path,
      '-k',
      action,
    ]);
    if (result.exitCode != 0) {
      throw StateError('Apache would not $action: ${result.stderr}$_errors');
    }
  }

  Future<void> _waitUntilUp() async {
    for (var attempt = 0; attempt < 50; attempt++) {
      try {
        final socket = await Socket.connect(address.host, address.port);
        socket.destroy();
        return;
      } on SocketException {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    throw StateError('Apache did not start: $_errors');
  }

  String get _errors {
    final log = File('${_home.path}/error.log');
    return log.existsSync() ? log.readAsStringSync() : '';
  }

  static Future<int> _freePort() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    return port;
  }

  static Map<String, String> _flatten(HttpHeaders headers) {
    final flat = <String, String>{};
    headers.forEach((name, values) => flat[name] = values.join(', '));
    return flat;
  }
}

/// flutter_test answers every request with a 400 of its own; this one asks.
HttpClient realHttpClient() => _RealHttp().createHttpClient(null);

class _RealHttp extends HttpOverrides {}

/// Skips a server test where Apache is missing, except in CI, where a missing
/// server would hide a broken rule.
String? get skipWithoutApache =>
    ApacheSite.isInstalled || Platform.environment['CI'] == 'true'
    ? null
    : 'Apache is not installed';
