import 'financial_rules.dart';
import 'investment_rules.dart';
import 'models.dart';

/// Humor do pet, do melhor para o pior.
enum PetMood { happy, calm, worried, tired }

/// Visual do pet que pode ser desbloqueado com conquistas.
class PetSkin {
  const PetSkin({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.howToUnlock,
  });

  final String id;
  final String name;
  final int colorValue;
  final String howToUnlock;
}

/// Estado do pet calculado a partir dos dados do mês.
class PetState {
  const PetState({
    required this.mood,
    required this.message,
    required this.unlocked,
  });

  final PetMood mood;

  /// Frase curta do pet explicando o humor.
  final String message;

  /// Ids de [PetRules.skins] já liberados.
  final Set<String> unlocked;
}

class PetRules {
  const PetRules._();

  static const skins = [
    PetSkin(
      id: 'classic',
      name: 'Clássico',
      colorValue: 0xFFF2921D,
      howToUnlock: 'Disponível desde o início',
    ),
    PetSkin(
      id: 'saver',
      name: 'Poupador',
      colorValue: 0xFF3DD68C,
      howToUnlock: 'Conclua uma meta',
    ),
    PetSkin(
      id: 'organized',
      name: 'Organizado',
      colorValue: 0xFF4CB4E8,
      howToUnlock:
          'Tenha orçamento no mês, sem estourar e sem contas atrasadas',
    ),
    PetSkin(
      id: 'investor',
      name: 'Investidor',
      colorValue: 0xFF7C6CF0,
      howToUnlock: 'Tenha a carteira de investimentos no lucro',
    ),
    PetSkin(
      id: 'legend',
      name: 'Lendário',
      colorValue: 0xFFE8C547,
      howToUnlock: 'Conclua duas metas ou mais, e todas as que tiver',
    ),
  ];

  static PetSkin skin(String id) =>
      skins.firstWhere((item) => item.id == id, orElse: () => skins.first);

  static PetState evaluate({
    required Iterable<TransactionRecord> transactions,
    required Iterable<Budget> budgets,
    required Iterable<FinancialGoal> goals,
    required Iterable<InvestmentPosition> investments,
    required DateTime today,
  }) {
    final day = DateTime(today.year, today.month, today.day);
    final list = transactions.toList();
    final overdue = list
        .where((item) =>
            item.type == TransactionType.expense &&
            !item.isSettled &&
            DateTime(item.occurredOn.year, item.occurredOn.month,
                    item.occurredOn.day)
                .isBefore(day))
        .length;
    final month = list.where((item) =>
        item.isSettled &&
        item.occurredOn.year == day.year &&
        item.occurredOn.month == day.month);
    var incomes = 0, expenses = 0;
    for (final item in month) {
      if (item.type == TransactionType.income) incomes += item.amountInCents;
      if (item.type == TransactionType.expense) expenses += item.amountInCents;
    }
    final monthBudgets = budgets
        .where((item) => item.year == day.year && item.month == day.month)
        .toList();
    final exceeded = monthBudgets
        .where((item) =>
            FinancialRules.budgetSpent(item, list) > item.limitInCents)
        .length;
    final goalList = goals.toList();
    final completedGoals =
        goalList.where((g) => g.savedInCents >= g.targetInCents).length;
    final investmentList = investments.toList();
    final investing =
        investmentList.isNotEmpty && InvestmentRules.profit(investmentList) > 0;

    final unlocked = <String>{'classic'};
    if (completedGoals >= 1) unlocked.add('saver');
    if (monthBudgets.isNotEmpty && exceeded == 0 && overdue == 0) {
      unlocked.add('organized');
    }
    if (investing) unlocked.add('investor');
    if (completedGoals >= 2 && completedGoals == goalList.length) {
      unlocked.add('legend');
    }

    final PetMood mood;
    final String message;
    if (overdue > 0) {
      mood = PetMood.worried;
      message = overdue == 1
          ? 'Tem uma conta atrasada. Vamos resolver?'
          : 'Tem $overdue contas atrasadas. Vamos resolver?';
    } else if (exceeded > 0) {
      mood = PetMood.worried;
      message = exceeded == 1
          ? 'Um orçamento passou do limite este mês.'
          : '$exceeded orçamentos passaram do limite este mês.';
    } else if (incomes == 0 && expenses == 0) {
      mood = PetMood.tired;
      message = 'Ainda não vi nenhum movimento neste mês.';
    } else if (expenses > incomes) {
      mood = PetMood.tired;
      message = 'Saiu mais do que entrou este mês. Fôlego!';
    } else if (incomes > 0 && (incomes - expenses) * 5 >= incomes) {
      mood = PetMood.happy;
      message = 'Mês no azul e sobrando dinheiro. Que orgulho!';
    } else {
      mood = PetMood.calm;
      message = 'Tudo sob controle por aqui.';
    }
    return PetState(mood: mood, message: message, unlocked: unlocked);
  }
}
