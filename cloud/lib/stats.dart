import 'package:shelf/shelf.dart';

/// What the admin's Server page shows about this program: requests, answer
/// times and the last errors — paths and error types only, never bodies.
class ServerStats {
  final DateTime started = DateTime.now();
  int requests = 0;
  final _times = <int>[];
  final errors = <(DateTime, String)>[];

  void error(String what) {
    errors.insert(0, (DateTime.now(), what));
    if (errors.length > 50) errors.removeLast();
  }

  int errorsSince(Duration d) => errors.where((e) => DateTime.now().difference(e.$1) < d).length;

  /// Average and 95th-percentile answer time in ms (waiting calls left out).
  (int avg, int p95) get times {
    if (_times.isEmpty) return (0, 0);
    final s = [..._times]..sort();
    return (s.reduce((a, b) => a + b) ~/ s.length, s[(s.length * 95 ~/ 100).clamp(0, s.length - 1)]);
  }

  Middleware get middleware => (inner) => (req) async {
    final sw = Stopwatch()..start();
    final path = '/${req.url.path}';
    try {
      final res = await inner(req);
      if (res.statusCode >= 500) error('${req.method} $path → ${res.statusCode}');
      return res;
    } catch (e) {
      error('${req.method} $path: ${e.runtimeType}');
      rethrow;
    } finally {
      requests++;
      if (path != '/v1/wait') {
        _times.add(sw.elapsedMilliseconds);
        if (_times.length > 1000) _times.removeAt(0);
      }
    }
  };
}
