import 'dart:async';
import 'dart:io';

import 'apache_site.dart';

enum _Trouble { refuses, limits, ignores }

/// Stands before a site and passes requests on, except those it is told to
/// refuse with a 503, to turn away as too many, or to leave without an answer.
class UnsteadyServer {
  UnsteadyServer._(this._server, this._site) {
    _server.listen(_answer);
  }

  final HttpServer _server;
  final ApacheSite _site;
  final Map<String, _Trouble> _once = {};
  final Map<String, _Trouble> _always = {};

  static Future<UnsteadyServer> before(ApacheSite site) async =>
      UnsteadyServer._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
        site,
      );

  Uri get address => Uri.parse('http://127.0.0.1:${_server.port}/');

  void refuseOnce(String path) => _once[path] = _Trouble.refuses;
  void refuseAlways(String path) => _always[path] = _Trouble.refuses;
  void limitOnce(String path) => _once[path] = _Trouble.limits;
  void ignoreOnce(String path) => _once[path] = _Trouble.ignores;
  void ignoreAlways(String path) => _always[path] = _Trouble.ignores;

  Future<void> stop() => _server.close(force: true);

  Future<void> _answer(HttpRequest request) async {
    final path = request.uri.path;
    switch (_once.remove(path) ?? _always[path]) {
      case _Trouble.ignores:
        return;
      case _Trouble.refuses:
        request.response.statusCode = HttpStatus.serviceUnavailable;
      case _Trouble.limits:
        request.response.statusCode = HttpStatus.tooManyRequests;
      case null:
        await _passOn(request);
    }
    await request.response.close();
  }

  Future<void> _passOn(HttpRequest request) async {
    final answer = await _site.get(
      request.uri.path,
      headers: {HttpHeaders.hostHeader: request.headers.value('host')!},
    );
    request.response
      ..statusCode = answer.status
      ..headers.contentType = ContentType.binary;
    for (final name in [
      HttpHeaders.locationHeader,
      HttpHeaders.cacheControlHeader,
    ]) {
      final value = answer.headers[name];
      if (value != null) request.response.headers.set(name, value);
    }
    request.response.write(answer.body);
  }
}
