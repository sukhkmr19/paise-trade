/// A write to local storage did not succeed. The in-memory state was rolled
/// back, so nothing the user sees refers to unsaved data.
class PersistenceException implements Exception {
  final String key;
  const PersistenceException(this.key);

  @override
  String toString() => 'PersistenceException: could not save $key';
}
