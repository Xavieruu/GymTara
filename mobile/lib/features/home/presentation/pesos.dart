String pesos(int cents) {
  final amount = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  final remainder = cents % 100;
  return remainder == 0
      ? '₱$amount'
      : '₱$amount.${remainder.toString().padLeft(2, '0')}';
}
