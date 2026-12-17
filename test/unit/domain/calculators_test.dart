import 'package:flutter_test/flutter_test.dart';
import 'package:organiza/domain/calculators.dart';

void main() {
  group('CompoundInterestRules', () {
    test('converte taxa anual em mensal equivalente', () {
      final monthly = CompoundInterestRules.monthlyFromAnnual(0.1268250301);
      expect(monthly, closeTo(0.01, 1e-9));
    });

    test('R\$ 10.000 a 1% a.m. por 12 meses rende R\$ 1.268,25', () {
      final result = CompoundInterestRules.simulate(
        initialCents: 1000000,
        monthlyContributionCents: 0,
        monthlyRate: 0.01,
        months: 12,
      );
      expect(result.totalCents, 1126825);
      expect(result.investedCents, 1000000);
      expect(result.interestCents, 126825);
      expect(result.months, hasLength(12));
      expect(result.months.first.interestCents, 10000);
    });

    test('aporte entra no fim do mês, depois dos juros', () {
      final result = CompoundInterestRules.simulate(
        initialCents: 100000,
        monthlyContributionCents: 10000,
        monthlyRate: 0.01,
        months: 2,
      );
      // Mês 1: 1.000 * 1,01 + 100 = 1.110; mês 2: 1.110 * 1,01 + 100 = 1.221,10
      expect(result.months[0].totalCents, 111000);
      expect(result.months[0].interestCents, 1000);
      expect(result.months[1].totalCents, 122110);
      expect(result.months[1].interestCents, 1110);
      expect(result.investedCents, 120000);
      expect(result.interestCents, 2110);
    });

    test('aporte para R\$ 500 mil em 15 anos a 9% a.a. ≈ R\$ 1.363,74', () {
      final rate = CompoundInterestRules.monthlyFromAnnual(0.09);
      final result = CompoundInterestRules.simulate(
        initialCents: 0,
        monthlyContributionCents: 136374,
        monthlyRate: rate,
        months: 180,
      );
      expect(result.totalCents, closeTo(50000000, 100));
    });

    test('taxa zero só soma os aportes', () {
      final result = CompoundInterestRules.simulate(
        initialCents: 5000,
        monthlyContributionCents: 1000,
        monthlyRate: 0,
        months: 10,
      );
      expect(result.totalCents, 15000);
      expect(result.interestCents, 0);
    });

    test('rejeita valores negativos', () {
      expect(
        () => CompoundInterestRules.simulate(
          initialCents: -1,
          monthlyContributionCents: 0,
          monthlyRate: 0.01,
          months: 1,
        ),
        throwsArgumentError,
      );
    });
  });

  group('SavingsRules', () {
    test('Selic acima de 8,5% paga 0,5% a.m. + TR', () {
      expect(SavingsRules.monthlyRate(selicAnnualRate: 0.15), 0.005);
      expect(
        SavingsRules.monthlyRate(selicAnnualRate: 0.15, trMonthlyRate: 0.001),
        closeTo(0.006, 1e-12),
      );
    });

    test('Selic de até 8,5% paga 70% da Selic mensalizada', () {
      final rate = SavingsRules.monthlyRate(selicAnnualRate: 0.065);
      final expected = CompoundInterestRules.monthlyFromAnnual(0.0455);
      expect(rate, closeTo(expected, 1e-12));
      expect(rate, lessThan(0.005));
    });

    test('exatamente 8,5% usa a regra dos 70%', () {
      final rate = SavingsRules.monthlyRate(selicAnnualRate: 0.085);
      expect(
        rate,
        closeTo(CompoundInterestRules.monthlyFromAnnual(0.0595), 1e-12),
      );
    });
  });

  group('WithdrawalRules', () {
    test('sem rendimento, R\$ 1.000 com R\$ 300/mês dura 4 meses', () {
      final result = WithdrawalRules.simulate(
        balanceCents: 100000,
        monthlyWithdrawalCents: 30000,
        monthlyRate: 0,
      );
      expect(result.monthsLasted, 4);
      expect(result.depleted, isTrue);
      expect(result.lastsForever, isFalse);
      expect(result.months.last.withdrawalCents, 10000);
      expect(result.totalWithdrawnCents, 100000);
      expect(result.endCents, 0);
    });

    test('retirada igual ao rendimento preserva o saldo', () {
      final sustainable = WithdrawalRules.sustainableWithdrawal(
        balanceCents: 100000000,
        monthlyRate: 0.01,
      );
      expect(sustainable, 1000000);
      final result = WithdrawalRules.simulate(
        balanceCents: 100000000,
        monthlyWithdrawalCents: sustainable,
        monthlyRate: 0.01,
        months: 24,
      );
      expect(result.depleted, isFalse);
      expect(result.endCents, 100000000);
      expect(result.monthsLasted, 24);
    });

    test('sem período, retirada sustentável dura para sempre', () {
      final result = WithdrawalRules.simulate(
        balanceCents: 100000000,
        monthlyWithdrawalCents: 500000,
        monthlyRate: 0.01,
      );
      expect(result.lastsForever, isTrue);
      expect(result.depleted, isFalse);
      expect(result.monthsLasted, WithdrawalRules.maxMonths);
    });

    test('retirada para durar N meses esgota o saldo no prazo', () {
      final withdrawal = WithdrawalRules.withdrawalForDuration(
        balanceCents: 10000000,
        monthlyRate: 0.005,
        months: 120,
      );
      // Anuidade: 100.000 * 0,005 / (1 - 1,005^-120) ≈ 1.110,21
      expect(withdrawal, 111020);
      final result = WithdrawalRules.simulate(
        balanceCents: 10000000,
        monthlyWithdrawalCents: withdrawal,
        monthlyRate: 0.005,
      );
      expect(result.monthsLasted, inInclusiveRange(120, 121));
    });

    test('retirada para durar N meses sem juros divide o saldo', () {
      expect(
        WithdrawalRules.withdrawalForDuration(
          balanceCents: 120000,
          monthlyRate: 0,
          months: 12,
        ),
        10000,
      );
    });
  });

  group('BasicCalculator', () {
    BasicCalculator press(BasicCalculator calc, String keys) {
      for (final key in keys.split(' ')) {
        calc = switch (key) {
          '+' => calc.setOperator(CalculatorOperator.add),
          '-' => calc.setOperator(CalculatorOperator.subtract),
          '*' => calc.setOperator(CalculatorOperator.multiply),
          '/' => calc.setOperator(CalculatorOperator.divide),
          '=' => calc.equals(),
          '%' => calc.percent(),
          ',' => calc.inputDecimal(),
          'C' => calc.clear(),
          '<' => calc.backspace(),
          '±' => calc.toggleSign(),
          _ => key.split('').fold(calc, (c, d) => c.inputDigit(d)),
        };
      }
      return calc;
    }

    test('soma, subtrai, multiplica e divide', () {
      expect(press(const BasicCalculator(), '12 + 30 =').display, '42');
      expect(press(const BasicCalculator(), '10 - 25 =').display, '-15');
      expect(press(const BasicCalculator(), '6 * 7 =').display, '42');
      expect(press(const BasicCalculator(), '1 / 3 =').display, '0,3333333333');
    });

    test('encadeia operações', () {
      expect(press(const BasicCalculator(), '2 + 3 * 4 =').display, '20');
    });

    test('decimais usam vírgula e evitam erro de ponto flutuante', () {
      expect(press(const BasicCalculator(), '0 , 1 + 0 , 2 =').display, '0,3');
    });

    test('porcentagem sobre o primeiro número em soma', () {
      expect(press(const BasicCalculator(), '200 + 10 % =').display, '220');
      expect(press(const BasicCalculator(), '50 %').display, '0,5');
      expect(press(const BasicCalculator(), '200 * 10 % =').display, '20');
    });

    test('divisão por zero mostra erro e o próximo dígito recomeça', () {
      final error = press(const BasicCalculator(), '5 / 0 =');
      expect(error.display, 'Erro');
      expect(error.inputDigit('7').display, '7');
    });

    test('apagar e limpar', () {
      expect(press(const BasicCalculator(), '123 <').display, '12');
      expect(press(const BasicCalculator(), '1 < <').display, '0');
      final cleared = press(const BasicCalculator(), '9 + 1 C');
      expect(cleared.display, '0');
      expect(cleared.expression, '');
    });

    test('troca de sinal e expressão pendente', () {
      final calc = press(const BasicCalculator(), '8 ± +');
      expect(calc.display, '-8');
      expect(calc.expression, '-8 +');
    });
  });
}
