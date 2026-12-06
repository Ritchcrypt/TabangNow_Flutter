/// Reconcile saved presentation order with the current authorized module list.
/// Removed modules and duplicate or malformed saved IDs never become visible.
List<String> reconcileModuleOrder(Iterable<String> allowed, Iterable<String> saved) {
  final remaining = allowed.toSet();
  return [
    for (final id in saved) if (remaining.remove(id)) id,
    ...remaining,
  ];
}
