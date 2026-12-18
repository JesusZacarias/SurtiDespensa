import 'package:flutter_test/flutter_test.dart';
import 'package:surtidespensa/features/planner/models/meal_plan.dart';

void main() {
  test('acepta un periodo flexible de hasta catorce días', () {
    final plan = MealPlan(
      id: 'plan-1',
      startDate: DateTime(2026, 10, 28, 18),
      endDate: DateTime(2026, 11, 10, 9),
    );

    expect(plan.dayCount, 14);
    expect(plan.days.first, DateTime(2026, 10, 28));
    expect(plan.days.last, DateTime(2026, 11, 10));
  });

  test('rechaza periodos mayores a catorce días', () {
    expect(
      () => MealPlan(
        id: 'plan-1',
        startDate: DateTime(2026, 10, 1),
        endDate: DateTime(2026, 10, 15),
      ),
      throwsArgumentError,
    );
  });
}
