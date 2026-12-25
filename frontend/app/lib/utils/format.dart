/// Formats a whole-rupee amount with Indian digit grouping.
String formatRupees(num value) {
  final digits = value.round().toString();
  if (digits.length <= 3) return '₹$digits';
  final head = digits.substring(0, digits.length - 3);
  final groups = head.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{2})+$)'),
    (m) => '${m[1]},',
  );
  return '₹$groups,${digits.substring(digits.length - 3)}';
}
