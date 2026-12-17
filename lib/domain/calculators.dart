import 'dart:math' as math;

/// Regras puras das calculadoras financeiras do Organiza.
///
/// Dinheiro entra e sai em centavos (`int`). Taxas são frações decimais
/// (0,01 = 1%). Os cálculos intermediários usam `double` e cada valor exibido
/// é arredondado para o centavo mais próximo.
class CompoundInterestRules {
  const CompoundInterestRules._();

  /// Converte uma taxa anual em taxa mensal equivalente (juros compostos).
  static double monthlyFromAnnual(double annualRate) {
    if (annualRate <= -1) return -1;
    return math.pow(1 + annualRate, 1 / 12).toDouble() - 1;
  }

  /// Simula juros compostos com aporte no fim de cada mês.
  ///
  /// A cada mês o saldo anterior rende [monthlyRate] e, em seguida, recebe
  /// [monthlyContributionCents].
  static CompoundSimulation simulate({
    required int initialCents,
    required int monthlyContributionCents,
    required double monthlyRate,
    required int months,
  }) {
    if (initialCents < 0 || monthlyContributionCents < 0) {
      throw ArgumentError('Os valores não podem ser negativos.');
    }
    if (months < 0) throw ArgumentError('O período não pode ser negativo.');
    var balance = initialCents.toDouble();
    var invested = initialCents;
    final rows = <CompoundMonth>[];
    var previousTotal = initialCents;
    for (var month = 1; month <= months; month++) {
      balance = balance * (1 + monthlyRate) + monthlyContributionCents;
      invested += monthlyContributionCents;
      final total = balance.round();
      rows.add(CompoundMonth(
        month: month,
        interestCents: total - previousTotal - monthlyContributionCents,
        investedCents: invested,
        totalInterestCents: total - invested,
        totalCents: total,
      ));
      previousTotal = total;
    }
    return CompoundSimulation(
      investedCents: invested,
      totalCents: previousTotal,
      months: rows,
    );
  }
}

class CompoundMonth {
  const CompoundMonth({
    required this.month,
    required this.interestCents,
    required this.investedCents,
    required this.totalInterestCents,
    required this.totalCents,
  });

  final int month;

  /// Juros ganhos neste mês.
  final int interestCents;

  /// Total aportado até este mês, incluindo o valor inicial.
  final int investedCents;
  final int totalInterestCents;
  final int totalCents;
}

class CompoundSimulation {
  const CompoundSimulation({
    required this.investedCents,
    required this.totalCents,
    required this.months,
  });

  final int investedCents;
  final int totalCents;
  final List<CompoundMonth> months;

  int get interestCents => totalCents - investedCents;
}

/// Rendimento da poupança pela regra em vigor desde 2012.
class SavingsRules {
  const SavingsRules._();

  /// Selic anual acima da qual a poupança paga 0,5% ao mês + TR.
  static const selicThreshold = 0.085;

  /// Taxa mensal da poupança para uma Selic anual e uma TR mensal.
  ///
  /// Selic acima de 8,5% a.a.: 0,5% a.m. + TR. Caso contrário: 70% da Selic,
  /// mensalizada, + TR.
  static double monthlyRate({
    required double selicAnnualRate,
    double trMonthlyRate = 0,
  }) {
    if (selicAnnualRate > selicThreshold) return 0.005 + trMonthlyRate;
    return CompoundInterestRules.monthlyFromAnnual(selicAnnualRate * 0.7) +
        trMonthlyRate;
  }
}

/// Retiradas mensais a partir de um saldo que continua rendendo.
class WithdrawalRules {
  const WithdrawalRules._();

  /// Limite de meses simulados quando o saldo não se esgota (100 anos).
  static const maxMonths = 1200;

  /// Simula retiradas no fim de cada mês, depois do rendimento.
  ///
  /// Para quando o saldo acaba, quando chega a [months] (se informado) ou em
  /// [maxMonths].
  static WithdrawalSimulation simulate({
    required int balanceCents,
    required int monthlyWithdrawalCents,
    required double monthlyRate,
    int? months,
  }) {
    if (balanceCents < 0 || monthlyWithdrawalCents < 0) {
      throw ArgumentError('Os valores não podem ser negativos.');
    }
    final limit = math.min(months ?? maxMonths, maxMonths);
    var balance = balanceCents.toDouble();
    final rows = <WithdrawalMonth>[];
    var withdrawn = 0;
    var interestTotal = 0;
    var previous = balanceCents;
    for (var month = 1; month <= limit && previous > 0; month++) {
      final afterInterest = balance * (1 + monthlyRate);
      final available = afterInterest.round();
      final withdrawal = math.min(monthlyWithdrawalCents, available);
      balance = afterInterest - withdrawal;
      final total = math.max(0, balance.round());
      if (total == 0) balance = 0;
      final interest = available - previous;
      withdrawn += withdrawal;
      interestTotal += interest;
      rows.add(WithdrawalMonth(
        month: month,
        interestCents: interest,
        withdrawalCents: withdrawal,
        balanceCents: total,
      ));
      previous = total;
    }
    return WithdrawalSimulation(
      startCents: balanceCents,
      endCents: previous,
      totalWithdrawnCents: withdrawn,
      totalInterestCents: interestTotal,
      depleted: previous == 0 && rows.isNotEmpty,
      months: rows,
      lastsForever: months == null &&
          monthlyWithdrawalCents <= sustainableWithdrawal(
            balanceCents: balanceCents,
            monthlyRate: monthlyRate,
          ),
    );
  }

  /// Retirada mensal que preserva o saldo para sempre (viver de renda).
  static int sustainableWithdrawal({
    required int balanceCents,
    required double monthlyRate,
  }) {
    if (monthlyRate <= 0) return 0;
    return (balanceCents * monthlyRate).floor();
  }

  /// Retirada mensal que esgota o saldo exatamente em [months] meses.
  static int withdrawalForDuration({
    required int balanceCents,
    required double monthlyRate,
    required int months,
  }) {
    if (months <= 0) return 0;
    if (monthlyRate == 0) return balanceCents ~/ months;
    final factor = math.pow(1 + monthlyRate, months).toDouble();
    return (balanceCents * monthlyRate * factor / (factor - 1)).floor();
  }
}

class WithdrawalMonth {
  const WithdrawalMonth({
    required this.month,
    required this.interestCents,
    required this.withdrawalCents,
    required this.balanceCents,
  });

  final int month;
  final int interestCents;
  final int withdrawalCents;
  final int balanceCents;
}

class WithdrawalSimulation {
  const WithdrawalSimulation({
    required this.startCents,
    required this.endCents,
    required this.totalWithdrawnCents,
    required this.totalInterestCents,
    required this.depleted,
    required this.lastsForever,
    required this.months,
  });

  final int startCents;
  final int endCents;
  final int totalWithdrawnCents;
  final int totalInterestCents;

  /// O saldo chegou a zero dentro do período simulado.
  final bool depleted;

  /// Sem período informado, os rendimentos cobrem a retirada indefinidamente.
  final bool lastsForever;
  final List<WithdrawalMonth> months;

  /// Meses com retirada completa ou parcial até o saldo acabar.
  int get monthsLasted => months.length;
}

/// Operações da calculadora básica.
enum CalculatorOperator { add, subtract, multiply, divide }

/// Estado imutável da calculadora básica.
class BasicCalculator {
  const BasicCalculator({
    this.display = '0',
    this.accumulator,
    this.pending,
    this.startNewEntry = false,
    this.error = false,
  });

  /// Texto do número atual, com vírgula decimal.
  final String display;
  final double? accumulator;
  final CalculatorOperator? pending;
  final bool startNewEntry;
  final bool error;

  static const _maxDigits = 15;

  double get value => double.tryParse(display.replaceAll(',', '.')) ?? 0;

  /// Expressão em andamento, por exemplo "12 +".
  String get expression {
    if (accumulator == null || pending == null) return '';
    return '${format(accumulator!)} ${symbol(pending!)}';
  }

  static String symbol(CalculatorOperator op) => switch (op) {
        CalculatorOperator.add => '+',
        CalculatorOperator.subtract => '−',
        CalculatorOperator.multiply => '×',
        CalculatorOperator.divide => '÷',
      };

  BasicCalculator inputDigit(String digit) {
    if (error) return const BasicCalculator().inputDigit(digit);
    if (startNewEntry) {
      return _copy(display: digit, startNewEntry: false);
    }
    if (display.replaceAll(RegExp(r'[^0-9]'), '').length >= _maxDigits) {
      return this;
    }
    if (display == '0') return _copy(display: digit);
    if (display == '-0') return _copy(display: '-$digit');
    return _copy(display: '$display$digit');
  }

  BasicCalculator inputDecimal() {
    if (error) return const BasicCalculator(display: '0,');
    if (startNewEntry) return _copy(display: '0,', startNewEntry: false);
    if (display.contains(',')) return this;
    return _copy(display: '$display,');
  }

  BasicCalculator setOperator(CalculatorOperator op) {
    if (error) return this;
    if (pending != null && !startNewEntry) {
      final next = equals();
      if (next.error) return next;
      return next._copy(
        accumulator: next.value,
        pending: op,
        startNewEntry: true,
      );
    }
    return _copy(accumulator: value, pending: op, startNewEntry: true);
  }

  BasicCalculator equals() {
    if (error || pending == null || accumulator == null) return this;
    final a = accumulator!;
    final b = value;
    final result = switch (pending!) {
      CalculatorOperator.add => a + b,
      CalculatorOperator.subtract => a - b,
      CalculatorOperator.multiply => a * b,
      CalculatorOperator.divide => b == 0 ? double.nan : a / b,
    };
    if (result.isNaN || result.isInfinite) {
      return const BasicCalculator(display: 'Erro', error: true);
    }
    return BasicCalculator(display: format(result), startNewEntry: true);
  }

  /// Porcentagem: com + ou − pendente, calcula x% do primeiro número;
  /// caso contrário, divide o número atual por 100.
  BasicCalculator percent() {
    if (error) return this;
    final current = value;
    final base = accumulator;
    final result = (pending == CalculatorOperator.add ||
                pending == CalculatorOperator.subtract) &&
            base != null
        ? base * current / 100
        : current / 100;
    return _copy(display: format(result), startNewEntry: false);
  }

  BasicCalculator toggleSign() {
    if (error || display == '0') return this;
    return _copy(
      display: display.startsWith('-') ? display.substring(1) : '-$display',
    );
  }

  BasicCalculator backspace() {
    if (error) return const BasicCalculator();
    if (startNewEntry) return this;
    final next = display.substring(0, display.length - 1);
    if (next.isEmpty || next == '-') return _copy(display: '0');
    return _copy(display: next);
  }

  BasicCalculator clear() => const BasicCalculator();

  /// Formata um resultado com vírgula decimal e até 10 casas.
  static String format(double number) {
    if (number == 0) return '0';
    final rounded = double.parse(number.toStringAsFixed(10));
    if (rounded.abs() >= 1e15) {
      return rounded.toStringAsExponential(6).replaceAll('.', ',');
    }
    var text = rounded.toStringAsFixed(10);
    text = text.replaceFirst(RegExp(r'\.?0+$'), '');
    if (text == '-0') text = '0';
    return text.replaceAll('.', ',');
  }

  BasicCalculator _copy({
    String? display,
    double? accumulator,
    CalculatorOperator? pending,
    bool? startNewEntry,
  }) =>
      BasicCalculator(
        display: display ?? this.display,
        accumulator: accumulator ?? this.accumulator,
        pending: pending ?? this.pending,
        startNewEntry: startNewEntry ?? this.startNewEntry,
      );
}
