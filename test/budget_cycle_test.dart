import 'package:flutter_test/flutter_test.dart';
import 'package:kosku_app/models/budget_cycle.dart';

void main() {
  test(
    'budget cycle includes allowance day through the day before next one',
    () {
      final cycle = BudgetCycle.forDate(
        date: DateTime(2026, 12, 31),
        allowanceDay: 10,
      );

      expect(cycle.startDate, DateTime(2026, 12, 10));
      expect(cycle.endDateExclusive, DateTime(2027, 1, 10));
      expect(cycle.contains(DateTime(2026, 12, 9)), isFalse);
      expect(cycle.contains(DateTime(2026, 12, 10)), isTrue);
      expect(cycle.contains(DateTime(2027, 1, 9)), isTrue);
      expect(cycle.contains(DateTime(2027, 1, 10)), isFalse);
    },
  );

  test('date before allowance day uses previous month cycle start', () {
    final cycle = BudgetCycle.forDate(
      date: DateTime(2027, 1, 5),
      allowanceDay: 10,
    );

    expect(cycle.startDate, DateTime(2026, 12, 10));
    expect(cycle.endDate, DateTime(2027, 1, 9));
  });

  test('daily spending limit divides remaining cycle budget by days left', () {
    final cycle = BudgetCycle.forDate(
      date: DateTime(2026, 12, 31),
      allowanceDay: 10,
    );

    expect(
      cycle.dailySpendingLimit(
        targetBudget: 1000000,
        spent: 730000,
        daysRemaining: 10,
      ),
      27000,
    );
    expect(
      cycle.dailySpendingLimit(
        targetBudget: 1000000,
        spent: 1000000,
        daysRemaining: 10,
      ),
      0,
    );
  });
}
