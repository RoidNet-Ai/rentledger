import 'package:flutter_test/flutter_test.dart';

import 'package:rentledger/core/tenant_split.dart';

/// A split that does not add back up to the bill is worse than no split: the
/// person paying it has to explain the missing cent. The arithmetic is in
/// cents, and the remainder is handed out so the shares sum exactly.
void main() {
  test('the shares add up to the bill, to the cent', () {
    final three = splitCost(
      totalCents: 10000,
      labels: const ['A', 'B', 'C'],
    );
    expect(three.map((s) => s.cents).reduce((a, b) => a + b), 10000);
    expect(three.map((s) => s.cents).toList(), [3334, 3333, 3333]);

    final weighted = splitCost(
      totalCents: 10000,
      labels: const ['A', 'B'],
      weights: const [2, 1],
    );
    expect(weighted.map((s) => s.cents).reduce((a, b) => a + b), 10000);
    expect(weighted.first.cents, 6667);
    expect(weighted.last.cents, 3333);

    // An odd cent cannot be halved; it stays with the first share rather than
    // vanishing.
    final odd = splitCost(totalCents: 19501, labels: const ['A', 'B']);
    expect(odd.map((s) => s.cents).reduce((a, b) => a + b), 19501);

    expect(splitCost(totalCents: 1000, labels: const []), isEmpty);
    expect(splitCost(totalCents: 0, labels: const ['A']), isEmpty);
  });
}
