/// Tells the live site apart from a copy of it, such as a local test build,
/// so a copy never records visits, posts comments or sends mail.
class LiveSite {
  const LiveSite(this.address);

  static const String host = 'aabhashrai.com';

  final Uri address;

  bool get isLive => address.host == host;

  void requireLive() {
    if (!isLive) throw const NotLiveSiteException();
  }
}

class NotLiveSiteException implements Exception {
  const NotLiveSiteException();

  @override
  String toString() => 'Switched off outside ${LiveSite.host}';
}
