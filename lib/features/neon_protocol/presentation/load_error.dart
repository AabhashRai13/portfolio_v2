import 'package:flutter/foundation.dart';

/// Reports whatever goes wrong [during] the [load], then lets it fail.
Future<T> reportingErrors<T>(
  Future<T> Function() load, {
  required String during,
}) async {
  try {
    return await load();
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'Neon Protocol',
        context: ErrorDescription(during),
      ),
    );
    rethrow;
  }
}
