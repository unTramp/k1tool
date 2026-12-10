/// [Future.wait] over [items], but at most [limit] tasks at a time.
/// Results are in [items] order.
Future<List<R>> mapLimited<T, R>(
    List<T> items, int limit, Future<R> Function(T item) task) async {
  final results = List<R?>.filled(items.length, null);
  var next = 0;
  Future<void> worker() async {
    while (next < items.length) {
      final i = next++;
      results[i] = await task(items[i]);
    }
  }

  await Future.wait([
    for (var w = 0; w < limit && w < items.length; w++) worker(),
  ]);
  return results.cast<R>();
}
