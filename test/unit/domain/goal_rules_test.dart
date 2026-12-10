import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/goal_rules.dart';

void main() {
  final today = DateTime(2026, 9, 10, 15);

  test('conta os meses de aporte até o prazo', () {
    expect(GoalRules.monthsUntil(DateTime(2026, 12, 10), today), 3);
    expect(GoalRules.monthsUntil(DateTime(2026, 9, 30), today), 1);
    expect(GoalRules.monthsUntil(DateTime(2027, 9, 1), today), 12);
    expect(GoalRules.monthsUntil(DateTime(2026, 9, 9), today), 0);
  });

  test('sugere o aporte mensal arredondando para cima', () {
    expect(
      GoalRules.monthlyContribution(
        targetInCents: 100000,
        savedInCents: 0,
        deadline: DateTime(2026, 12, 10),
        today: today,
      ),
      33334,
    );
    expect(
      GoalRules.monthlyContribution(
        targetInCents: 100000,
        savedInCents: 40000,
        deadline: DateTime(2026, 12, 10),
        today: today,
      ),
      20000,
    );
  });

  test('sem prazo, prazo vencido ou meta cumprida não sugere aporte', () {
    expect(
        GoalRules.monthlyContribution(
            targetInCents: 1000, savedInCents: 0, deadline: null, today: today),
        isNull);
    expect(
        GoalRules.monthlyContribution(
            targetInCents: 1000,
            savedInCents: 0,
            deadline: DateTime(2026, 8, 1),
            today: today),
        isNull);
    expect(
        GoalRules.monthlyContribution(
            targetInCents: 1000,
            savedInCents: 1000,
            deadline: DateTime(2027, 1, 1),
            today: today),
        isNull);
  });
}
