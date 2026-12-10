/// Regras de planejamento de metas, sem depender do fuso do dispositivo.
class GoalRules {
  const GoalRules._();

  /// Meses de aporte até o prazo, contando o mês do prazo e não o atual:
  /// de 10/09 até 10/12 são 3 aportes (out, nov, dez). Prazo no mês atual
  /// ou já passado conta como 1 quando ainda não venceu, 0 quando venceu.
  static int monthsUntil(DateTime deadline, DateTime today) {
    final end = DateTime(deadline.year, deadline.month, deadline.day);
    final start = DateTime(today.year, today.month, today.day);
    if (end.isBefore(start)) return 0;
    final months = (end.year - start.year) * 12 + end.month - start.month;
    return months < 1 ? 1 : months;
  }

  /// Quanto guardar por mês (centavos, arredondado para cima) para cumprir a
  /// meta no prazo. Nulo sem prazo, com prazo vencido ou meta já cumprida.
  static int? monthlyContribution({
    required int targetInCents,
    required int savedInCents,
    required DateTime? deadline,
    required DateTime today,
  }) {
    final remaining = targetInCents - savedInCents;
    if (deadline == null || remaining <= 0) return null;
    final months = monthsUntil(deadline, today);
    if (months == 0) return null;
    return (remaining + months - 1) ~/ months;
  }
}
