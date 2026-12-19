/// Splitting one cost across the people who share it.
///
/// The arithmetic is in cents and the remainder is handed out one cent at a
/// time, because a share that is rounded on its own does not add back up to the
/// bill. A 100.00 cost split three ways is 33.34, 33.33, 33.33 - not three
/// times 33.33 with a cent lost, and not three times 33.34 with a cent invented.
class TenantShare {
  const TenantShare({required this.label, required this.cents});
  final String label;
  final int cents;
}

List<TenantShare> splitCost({
  required int totalCents,
  required List<String> labels,
  List<int>? weights,
}) {
  if (labels.isEmpty || totalCents <= 0) return const [];
  final w = (weights != null && weights.length == labels.length)
      ? weights
      : List<int>.filled(labels.length, 1);
  final weightSum = w.fold<int>(0, (a, b) => a + b);
  if (weightSum <= 0) return const [];

  final shares = <int>[];
  var handedOut = 0;
  for (final weight in w) {
    final share = (totalCents * weight) ~/ weightSum;
    shares.add(share);
    handedOut += share;
  }
  // The remainder goes to the largest shares first, one cent each, so the
  // difference between two equal shares is never more than a cent.
  var rest = totalCents - handedOut;
  var i = 0;
  while (rest > 0) {
    shares[i % shares.length] += 1;
    rest -= 1;
    i += 1;
  }
  return [
    for (var j = 0; j < labels.length; j++)
      TenantShare(label: labels[j], cents: shares[j]),
  ];
}
