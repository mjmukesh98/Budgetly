import 'dart:async';
import 'dart:io';

typedef ConnectivityChecker = Future<bool> Function();

class NetworkService {
  const NetworkService({this._checker});

  final ConnectivityChecker? _checker;

  Future<bool> hasInternet() async {
    final custom = _checker;
    if (custom != null) {
      try {
        return await custom();
      } catch (_) {
        return false;
      }
    }
    return _defaultDnsCheck();
  }

  static Future<bool> _defaultDnsCheck() async {
    const hosts = [
      'firestore.googleapis.com',
      'clients3.google.com',
    ];
    for (final host in hosts) {
      try {
        final result = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 3));
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        // Try fallback host.
      }
    }
    return false;
  }
}
