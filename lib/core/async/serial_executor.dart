import 'dart:async';

/// Runs async actions strictly one after another (a tiny mutex).
///
/// Used by repositories so read-modify-write sequences never interleave:
/// two quick orders (or watchlist edits) cannot read the same state and
/// overwrite each other.
class SerialExecutor {
  Future<void>? _tail;

  Future<T> run<T>(Future<T> Function() action) async {
    final previous = _tail;
    final done = Completer<void>();
    _tail = done.future;
    try {
      if (previous != null) await previous;
      return await action();
    } finally {
      done.complete();
      if (identical(_tail, done.future)) _tail = null;
    }
  }
}
