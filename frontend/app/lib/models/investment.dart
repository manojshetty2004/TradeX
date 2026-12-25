/// One fund or stock inside a plan.
typedef Holding = ({String name, String category, int percentage, num amount});

/// A plan the user chose to invest in. Kept in memory for the session only.
class Investment {
  const Investment({
    required this.amount,
    required this.risk,
    required this.tenure,
    required this.strategy,
    required this.expectedReturn,
    required this.holdings,
  });

  final num amount;
  final String risk;
  final String tenure;
  final String strategy;
  final String expectedReturn;
  final List<Holding> holdings;
}

extension InvestmentTotals on List<Investment> {
  num get total => fold(0, (sum, item) => sum + item.amount);

  /// Amount held in each category, largest first.
  List<({String category, num amount})> get byCategory {
    final amounts = <String, num>{};
    for (final holding in expand((item) => item.holdings)) {
      amounts.update(
        holding.category,
        (amount) => amount + holding.amount,
        ifAbsent: () => holding.amount,
      );
    }
    return [
      for (final entry in amounts.entries)
        (category: entry.key, amount: entry.value),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }

  /// Holdings combined across plans, largest first.
  List<({String name, String category, num amount})> get combinedHoldings {
    final amounts = <(String, String), num>{};
    for (final holding in expand((item) => item.holdings)) {
      amounts.update(
        (holding.name, holding.category),
        (amount) => amount + holding.amount,
        ifAbsent: () => holding.amount,
      );
    }
    return [
      for (final entry in amounts.entries)
        (name: entry.key.$1, category: entry.key.$2, amount: entry.value),
    ]..sort((a, b) => b.amount.compareTo(a.amount));
  }
}
