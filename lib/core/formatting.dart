/// Small date helpers (no extra package needed).

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int value) => value.toString().padLeft(2, '0');

/// e.g. "27 Nov 2026, 14:05". Records still syncing have no server time yet.
String formatDateTime(DateTime? date) {
  if (date == null) return 'Just now (syncing)';
  final local = date.toLocal();
  return '${local.day} ${_months[local.month - 1]} ${local.year}, '
      '${_two(local.hour)}:${_two(local.minute)}';
}

/// e.g. "5 min ago", "3 h ago", "2 days ago", then the full date.
String relativeTime(DateTime? date, {DateTime? now}) {
  if (date == null) return 'Just now';
  final difference = (now ?? DateTime.now()).difference(date);

  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inHours < 1) return '${difference.inMinutes} min ago';
  if (difference.inDays < 1) return '${difference.inHours} h ago';
  if (difference.inDays < 7) {
    return difference.inDays == 1 ? '1 day ago' : '${difference.inDays} days ago';
  }
  return formatDateTime(date);
}
