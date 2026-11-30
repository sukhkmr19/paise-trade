import 'dart:developer' as developer;

/// Where recoverable failures go (corrupt storage, skipped records).
///
/// The app recovers from these silently for the user, but they must not
/// disappear: in production this would forward to Crashlytics/Sentry.
abstract interface class ErrorReporter {
  void report(Object error, StackTrace stack, {required String context});
}

/// Default reporter: structured log via `dart:developer` (visible in
/// DevTools / logcat), no third-party dependency.
class LogErrorReporter implements ErrorReporter {
  const LogErrorReporter();

  @override
  void report(Object error, StackTrace stack, {required String context}) {
    developer.log(
      context,
      name: 'trading_app',
      error: error,
      stackTrace: stack,
      level: 900, // WARNING
    );
  }
}
