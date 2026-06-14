extension StringExtensions on String {
  String get capitalizeFirst =>
    isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  String get titleCase => split(' ')
    .map((w) => w.capitalizeFirst)
    .join(' ');

  String get initials => split(' ')
    .take(2)
    .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
    .join('');
}

extension DateExtensions on DateTime {
  String get friendlyDate {
    final now  = DateTime.now();
    final diff = now.difference(this);
    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7)  return '${diff.inDays} days ago';
    return '$day/${month.toString().padLeft(2, '0')}/$year';
  }
}

extension NumExtensions on num {
  String get fileSizeLabel {
    if (this < 1024)          return '${toStringAsFixed(0)} B';
    if (this < 1024 * 1024)   return '${(this / 1024).toStringAsFixed(1)} KB';
    return '${(this / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}
