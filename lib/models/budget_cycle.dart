class BudgetCycle {
  final DateTime startDate;
  final DateTime endDateExclusive;

  const BudgetCycle({required this.startDate, required this.endDateExclusive});

  factory BudgetCycle.forDate({
    required DateTime date,
    required int allowanceDay,
  }) {
    if (allowanceDay < 1 || allowanceDay > 28) {
      throw ArgumentError.value(allowanceDay, 'allowanceDay');
    }

    final today = DateTime(date.year, date.month, date.day);
    final thisMonthAllowance = DateTime(date.year, date.month, allowanceDay);
    final startDate = today.isBefore(thisMonthAllowance)
        ? DateTime(date.year, date.month - 1, allowanceDay)
        : thisMonthAllowance;
    final endDateExclusive = DateTime(
      startDate.year,
      startDate.month + 1,
      allowanceDay,
    );

    return BudgetCycle(
      startDate: startDate,
      endDateExclusive: endDateExclusive,
    );
  }

  DateTime get endDate => endDateExclusive.subtract(const Duration(days: 1));

  bool contains(DateTime date) {
    final transactionDate = DateTime(date.year, date.month, date.day);
    return !transactionDate.isBefore(startDate) &&
        transactionDate.isBefore(endDateExclusive);
  }

  int dailySpendingLimit({
    required int targetBudget,
    required int spent,
    required int daysRemaining,
  }) {
    if (daysRemaining < 1) {
      throw ArgumentError.value(daysRemaining, 'daysRemaining');
    }

    final remainingBudget = targetBudget - spent;
    if (remainingBudget <= 0) return 0;
    return remainingBudget ~/ daysRemaining;
  }
}
