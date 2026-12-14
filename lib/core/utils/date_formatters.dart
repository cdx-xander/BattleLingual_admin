/// Shared date/time formatting helpers for admin tables, logs, and session timers.
String formatAdminDateTime(DateTime? dt, {bool includeSeconds = false}) {
  if (dt == null) return 'Never';
  final local = dt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final base =
      '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  return includeSeconds ? '$base:${two(local.second)}' : base;
}

/// Formats remaining inactivity duration as `MM:SS`.
String formatIdleCountdown(Duration duration) {
  final mins = duration.inMinutes.clamp(0, 15).toString().padLeft(2, '0');
  final secs = (duration.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
  return '$mins:$secs';
}
