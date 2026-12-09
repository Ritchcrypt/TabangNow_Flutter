String presenceLabel({required bool online, required Object? lastSeen, DateTime? now}) {
  if (online) return 'Online now';
  final seen = DateTime.tryParse(lastSeen?.toString() ?? '');
  if (seen == null) return 'Offline';
  final elapsed = (now ?? DateTime.now()).difference(seen);
  if (elapsed.isNegative || elapsed.inMinutes < 1) return 'Last online just now';
  if (elapsed.inHours < 1) return 'Last online ${elapsed.inMinutes} min ago';
  if (elapsed.inDays < 1) return 'Last online ${elapsed.inHours} hr ago';
  return 'Last online ${elapsed.inDays} day${elapsed.inDays == 1 ? '' : 's'} ago';
}
