import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/calculators.dart';
import '../domain/financial_rules.dart';
import 'dialogs.dart' show parseMoney;
import 'organiza_theme.dart';
import 'shared_widgets.dart';

enum CalculatorKind {
  basic('Calculadora'),
  compound('Juros compostos'),
  savings('Poupança'),
  withdrawals('Retiradas');

  const CalculatorKind(this.label);
  final String label;

  @override
  String toString() => label;
}

/// Calculadoras locais: básica, juros compostos, poupança e retiradas.
///
/// Nada é salvo nem enviado; as taxas são informadas pelo usuário.
class CalculatorsPage extends StatefulWidget {
  const CalculatorsPage({super.key});

  @override
  State<CalculatorsPage> createState() => _CalculatorsPageState();
}

class _CalculatorsPageState extends State<CalculatorsPage> {
  var _kind = CalculatorKind.compound;

  @override
  Widget build(BuildContext context) => ListView(
        padding: pagePadding(context),
        children: [
          const PageHeading(
            eyebrow: 'Ferramentas',
            title: 'Calculadoras',
            description:
                'Simule juros compostos, poupança e retiradas mensais. Os cálculos ficam só neste aparelho.',
          ),
          const SizedBox(height: 20),
          SegmentedRange<CalculatorKind>(
            key: const Key('calculator-kind'),
            label: 'Tipo de calculadora',
            options: CalculatorKind.values,
            selected: _kind,
            onChanged: (kind) => setState(() => _kind = kind),
          ),
          const SizedBox(height: 18),
          switch (_kind) {
            CalculatorKind.basic => const _BasicCalculatorPanel(),
            CalculatorKind.compound =>
              const _GrowthCalculator(key: ValueKey('compound')),
            CalculatorKind.savings =>
              const _GrowthCalculator(key: ValueKey('savings'), savings: true),
            CalculatorKind.withdrawals => const _WithdrawalCalculator(),
          },
        ],
      );
}

// ---------------------------------------------------------------------------
// Calculadora básica

class _BasicCalculatorPanel extends StatefulWidget {
  const _BasicCalculatorPanel();

  @override
  State<_BasicCalculatorPanel> createState() => _BasicCalculatorPanelState();
}

class _BasicCalculatorPanelState extends State<_BasicCalculatorPanel> {
  var _calc = const BasicCalculator();
  final _focus = FocusNode(debugLabel: 'calculadora');

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _apply(BasicCalculator Function(BasicCalculator) action) =>
      setState(() => _calc = action(_calc));

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final char = event.character;
    final key = event.logicalKey;
    BasicCalculator Function(BasicCalculator)? action;
    if (char != null && RegExp(r'^[0-9]$').hasMatch(char)) {
      action = (c) => c.inputDigit(char);
    } else if (char == ',' || char == '.') {
      action = (c) => c.inputDecimal();
    } else if (char == '+') {
      action = (c) => c.setOperator(CalculatorOperator.add);
    } else if (char == '-') {
      action = (c) => c.setOperator(CalculatorOperator.subtract);
    } else if (char == '*' || char == 'x') {
      action = (c) => c.setOperator(CalculatorOperator.multiply);
    } else if (char == '/') {
      action = (c) => c.setOperator(CalculatorOperator.divide);
    } else if (char == '%') {
      action = (c) => c.percent();
    } else if (char == '=' ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      action = (c) => c.equals();
    } else if (key == LogicalKeyboardKey.backspace) {
      action = (c) => c.backspace();
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.delete) {
      action = (c) => c.clear();
    }
    if (action == null) return KeyEventResult.ignored;
    _apply(action);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget key(
      String label,
      BasicCalculator Function(BasicCalculator) action, {
      String? semantics,
      bool accent = false,
      bool muted = false,
    }) {
      final style = accent
          ? FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
            )
          : FilledButton.styleFrom(
              backgroundColor: muted
                  ? scheme.surfaceContainerHighest
                  : scheme.surfaceContainerHigh,
              foregroundColor: scheme.onSurface,
            );
      return Padding(
        padding: const EdgeInsets.all(4),
        child: SizedBox(
          height: 56,
          child: Semantics(
            button: true,
            label: semantics ?? label,
            excludeSemantics: true,
            child: FilledButton(
              key: Key('calc-key-$label'),
              style: style.copyWith(
                padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                shape: WidgetStatePropertyAll(RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
              ),
              onPressed: () {
                _focus.requestFocus();
                _apply(action);
              },
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
    }

    Widget row(List<Widget> keys) =>
        Row(children: [for (final k in keys) Expanded(child: k)]);
    BasicCalculator Function(BasicCalculator) digit(String d) =>
        (c) => c.inputDigit(d);
    BasicCalculator Function(BasicCalculator) op(CalculatorOperator o) =>
        (c) => c.setOperator(o);

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Panel(
          title: 'Calculadora',
          subtitle: 'Também funciona pelo teclado.',
          child: Focus(
            focusNode: _focus,
            autofocus: true,
            onKeyEvent: _onKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _calc.expression.isEmpty ? ' ' : _calc.expression,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          _calc.display,
                          key: const Key('calc-display'),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                row([
                  key('C', (c) => c.clear(), semantics: 'Limpar', muted: true),
                  key('⌫', (c) => c.backspace(),
                      semantics: 'Apagar', muted: true),
                  key('%', (c) => c.percent(),
                      semantics: 'Porcentagem', muted: true),
                  key('÷', op(CalculatorOperator.divide),
                      semantics: 'Dividir', muted: true),
                ]),
                row([
                  key('7', digit('7')),
                  key('8', digit('8')),
                  key('9', digit('9')),
                  key('×', op(CalculatorOperator.multiply),
                      semantics: 'Multiplicar', muted: true),
                ]),
                row([
                  key('4', digit('4')),
                  key('5', digit('5')),
                  key('6', digit('6')),
                  key('−', op(CalculatorOperator.subtract),
                      semantics: 'Subtrair', muted: true),
                ]),
                row([
                  key('1', digit('1')),
                  key('2', digit('2')),
                  key('3', digit('3')),
                  key('+', op(CalculatorOperator.add),
                      semantics: 'Somar', muted: true),
                ]),
                row([
                  key('±', (c) => c.toggleSign(), semantics: 'Trocar sinal'),
                  key('0', digit('0')),
                  key(',', (c) => c.inputDecimal(), semantics: 'Vírgula'),
                  key('=', (c) => c.equals(), semantics: 'Igual', accent: true),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Entradas compartilhadas

final _decimalInput = FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'));

/// Lê um número digitado em português ("1.234,5" ou "1,5").
double? _parseDecimal(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final normalized = text.contains(',')
      ? text.replaceAll('.', '').replaceAll(',', '.')
      : text;
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite || value.isNegative) return null;
  return value;
}

int _parseCents(TextEditingController controller) =>
    controller.text.trim().isEmpty ? 0 : (parseMoney(controller.text) ?? 0);

String _money(int cents) => FinancialRules.formatBrl(cents);

String _percent(double fraction, {int digits = 2}) =>
    '${(fraction * 100).toStringAsFixed(digits).replaceAll('.', ',')}%';

String _duration(int months) {
  final years = months ~/ 12;
  final rest = months % 12;
  final parts = <String>[
    if (years > 0) years == 1 ? '1 ano' : '$years anos',
    if (rest > 0) rest == 1 ? '1 mês' : '$rest meses',
  ];
  return parts.isEmpty ? '0 meses' : parts.join(' e ');
}

class _MoneyField extends StatelessWidget {
  const _MoneyField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.onChanged,
    this.helper,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final String? helper;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        key: fieldKey,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [_decimalInput],
        decoration: InputDecoration(
          labelText: label,
          prefixText: 'R\$ ',
          hintText: '0,00',
          helperText: helper,
        ),
        onChanged: (_) => onChanged(),
      );
}

class _NumberWithUnitField<T> extends StatelessWidget {
  const _NumberWithUnitField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.units,
    required this.unit,
    required this.onUnitChanged,
    required this.onChanged,
    this.suffix,
    this.helper,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final Map<T, String> units;
  final T unit;
  final ValueChanged<T> onUnitChanged;
  final VoidCallback onChanged;
  final String? suffix;
  final String? helper;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_decimalInput],
              decoration: InputDecoration(
                labelText: label,
                suffixText: suffix,
                helperText: helper,
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 118,
            child: DropdownButtonFormField<T>(
              key: Key('${(fieldKey as ValueKey).value}-unit'),
              initialValue: unit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Em'),
              items: [
                for (final entry in units.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) {
                if (value != null) onUnitChanged(value);
              },
            ),
          ),
        ],
      );
}

enum _RateUnit { monthly, annual }

enum _PeriodUnit { months, years }

const _rateUnits = {_RateUnit.annual: 'ao ano', _RateUnit.monthly: 'ao mês'};
const _periodUnits = {_PeriodUnit.years: 'anos', _PeriodUnit.months: 'meses'};

/// Formulário à esquerda e resultado à direita em telas largas.
class _CalculatorLayout extends StatelessWidget {
  const _CalculatorLayout({required this.form, required this.results});

  final Widget form;
  final List<Widget> results;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 860) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                form,
                for (final result in results) ...[
                  const SizedBox(height: 14),
                  result,
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 360, child: form),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < results.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      results[i],
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      );
}

class _ResultMetric {
  const _ResultMetric(this.label, this.value, {this.key, this.color});

  final String label;
  final String value;
  final Key? key;
  final Color? color;
}

class _MetricsCard extends StatelessWidget {
  const _MetricsCard({required this.metrics, this.note});

  final List<_ResultMetric> metrics;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget metric(_ResultMetric m) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.label,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                m.value,
                key: m.key,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: m.color,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ],
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(builder: (context, constraints) {
              final perRow = constraints.maxWidth < 460 ? 1 : metrics.length;
              final width = perRow == 1
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 16 * (perRow - 1)) / perRow;
              return Wrap(
                spacing: 16,
                runSpacing: 14,
                children: [
                  for (final m in metrics)
                    SizedBox(width: width, child: metric(m)),
                ],
              );
            }),
            if (note != null) ...[
              const SizedBox(height: 14),
              Text(note!,
                  style:
                      TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant)),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Juros compostos e poupança

class _GrowthCalculator extends StatefulWidget {
  const _GrowthCalculator({super.key, this.savings = false});

  final bool savings;

  @override
  State<_GrowthCalculator> createState() => _GrowthCalculatorState();
}

class _GrowthCalculatorState extends State<_GrowthCalculator> {
  final _initial = TextEditingController();
  final _monthly = TextEditingController();
  final _rate = TextEditingController();
  final _tr = TextEditingController();
  final _period = TextEditingController();
  var _rateUnit = _RateUnit.annual;
  var _periodUnit = _PeriodUnit.years;

  @override
  void dispose() {
    for (final c in [_initial, _monthly, _rate, _tr, _period]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _clear() {
    for (final c in [_initial, _monthly, _rate, _tr, _period]) {
      c.clear();
    }
    setState(() {});
  }

  /// Taxa mensal em fração, ou null se ainda não informada.
  double? get _monthlyRate {
    final rate = _parseDecimal(_rate.text);
    if (rate == null) return null;
    if (widget.savings) {
      return SavingsRules.monthlyRate(
        selicAnnualRate: rate / 100,
        trMonthlyRate: (_parseDecimal(_tr.text) ?? 0) / 100,
      );
    }
    return _rateUnit == _RateUnit.monthly
        ? rate / 100
        : CompoundInterestRules.monthlyFromAnnual(rate / 100);
  }

  int get _months {
    final value = _parseDecimal(_period.text) ?? 0;
    final months =
        _periodUnit == _PeriodUnit.years ? (value * 12).round() : value.round();
    return months.clamp(0, WithdrawalRules.maxMonths);
  }

  @override
  Widget build(BuildContext context) {
    final rate = _monthlyRate;
    final months = _months;
    final ready = rate != null && months > 0;
    final result = ready
        ? CompoundInterestRules.simulate(
            initialCents: _parseCents(_initial),
            monthlyContributionCents: _parseCents(_monthly),
            monthlyRate: rate,
            months: months,
          )
        : null;
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrganizaDesignTokens.of(context);
    final prefix = widget.savings ? 'savings' : 'compound';

    final form = Panel(
      title: widget.savings ? 'Poupança' : 'Juros compostos',
      subtitle: widget.savings
          ? 'Informe a Selic atual; o Organiza não busca taxas na internet.'
          : 'Aportes entram no fim de cada mês, depois dos juros.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MoneyField(
            fieldKey: Key('$prefix-initial'),
            controller: _initial,
            label: 'Valor inicial',
            onChanged: _refresh,
          ),
          const SizedBox(height: 12),
          _MoneyField(
            fieldKey: Key('$prefix-monthly'),
            controller: _monthly,
            label: 'Aporte mensal',
            onChanged: _refresh,
          ),
          const SizedBox(height: 12),
          if (widget.savings) ...[
            TextField(
              key: const Key('savings-selic'),
              controller: _rate,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_decimalInput],
              decoration: const InputDecoration(
                labelText: 'Selic',
                suffixText: '% ao ano',
                hintText: '15,00',
              ),
              onChanged: (_) => _refresh(),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('savings-tr'),
              controller: _tr,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_decimalInput],
              decoration: const InputDecoration(
                labelText: 'TR (opcional)',
                suffixText: '% ao mês',
                hintText: '0,00',
              ),
              onChanged: (_) => _refresh(),
            ),
          ] else
            _NumberWithUnitField<_RateUnit>(
              fieldKey: const Key('compound-rate'),
              controller: _rate,
              label: 'Taxa de juros',
              suffix: '%',
              units: _rateUnits,
              unit: _rateUnit,
              onUnitChanged: (unit) => setState(() => _rateUnit = unit),
              onChanged: _refresh,
            ),
          const SizedBox(height: 12),
          _NumberWithUnitField<_PeriodUnit>(
            fieldKey: Key('$prefix-period'),
            controller: _period,
            label: 'Período',
            units: _periodUnits,
            unit: _periodUnit,
            onUnitChanged: (unit) => setState(() => _periodUnit = unit),
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Limpar'),
            ),
          ),
        ],
      ),
    );

    if (result == null || rate == null) {
      return _CalculatorLayout(form: form, results: [
        Card(
          child: EmptyState(
            icon: Icons.calculate_outlined,
            title: 'Preencha a simulação',
            description: widget.savings
                ? 'Informe a Selic e o período para ver quanto a poupança rende.'
                : 'Informe a taxa de juros e o período para ver o resultado.',
          ),
        ),
      ]);
    }

    String? note;
    if (widget.savings) {
      final selic = (_parseDecimal(_rate.text) ?? 0) / 100;
      final rule = selic > SavingsRules.selicThreshold
          ? 'Selic acima de 8,5%: 0,5% ao mês + TR.'
          : 'Selic de até 8,5%: 70% da Selic + TR.';
      final annual = math.pow(1 + rate, 12).toDouble() - 1;
      note = '$rule Rendimento de ${_percent(rate, digits: 4)} ao mês '
          '(${_percent(annual)} ao ano). Poupança é isenta de IR.';
    } else if (_rateUnit == _RateUnit.annual) {
      note = 'Taxa equivalente: ${_percent(rate, digits: 4)} ao mês.';
    }

    return _CalculatorLayout(form: form, results: [
      _MetricsCard(
        metrics: [
          _ResultMetric('Valor total final', _money(result.totalCents),
              key: Key('$prefix-total'), color: scheme.primary),
          _ResultMetric('Total investido', _money(result.investedCents),
              key: Key('$prefix-invested')),
          _ResultMetric('Total em juros', _money(result.interestCents),
              key: Key('$prefix-interest'), color: tokens.positive),
        ],
        note: note,
      ),
      Panel(
        title: 'Investido x juros',
        subtitle: 'Evolução em ${_duration(result.months.length)}',
        child: _LineChart(
          semanticLabel:
              'Gráfico: total final de ${_money(result.totalCents)}, dos quais ${_money(result.investedCents)} investidos.',
          series: [
            _ChartSeries('Valor total', scheme.primary,
                [for (final m in result.months) m.totalCents]),
            _ChartSeries('Valor investido', scheme.onSurfaceVariant,
                [for (final m in result.months) m.investedCents]),
          ],
          startValues: [_parseCents(_initial), _parseCents(_initial)],
        ),
      ),
      _MonthTable(
        columns: const ['Mês', 'Juros', 'Total investido', 'Total juros', 'Total'],
        rows: [
          for (final m in result.months)
            [
              '${m.month}',
              _money(m.interestCents),
              _money(m.investedCents),
              _money(m.totalInterestCents),
              _money(m.totalCents),
            ],
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Retiradas mensais

class _WithdrawalCalculator extends StatefulWidget {
  const _WithdrawalCalculator();

  @override
  State<_WithdrawalCalculator> createState() => _WithdrawalCalculatorState();
}

class _WithdrawalCalculatorState extends State<_WithdrawalCalculator> {
  final _balance = TextEditingController();
  final _withdrawal = TextEditingController();
  final _rate = TextEditingController();
  final _period = TextEditingController();
  var _rateUnit = _RateUnit.annual;
  var _periodUnit = _PeriodUnit.years;

  @override
  void dispose() {
    for (final c in [_balance, _withdrawal, _rate, _period]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _clear() {
    for (final c in [_balance, _withdrawal, _rate, _period]) {
      c.clear();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = OrganizaDesignTokens.of(context);
    final balance = _parseCents(_balance);
    final withdrawal = _parseCents(_withdrawal);
    final rateValue = _parseDecimal(_rate.text) ?? 0;
    final rate = _rateUnit == _RateUnit.monthly
        ? rateValue / 100
        : CompoundInterestRules.monthlyFromAnnual(rateValue / 100);
    final periodValue = _parseDecimal(_period.text);
    final int? months = periodValue == null
        ? null
        : (_periodUnit == _PeriodUnit.years
                ? (periodValue * 12).round()
                : periodValue.round())
            .clamp(1, WithdrawalRules.maxMonths);

    final form = Panel(
      title: 'Retiradas mensais',
      subtitle: 'O saldo continua rendendo; a retirada sai no fim de cada mês.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MoneyField(
            fieldKey: const Key('withdrawal-balance'),
            controller: _balance,
            label: 'Saldo acumulado',
            onChanged: _refresh,
          ),
          const SizedBox(height: 12),
          _MoneyField(
            fieldKey: const Key('withdrawal-amount'),
            controller: _withdrawal,
            label: 'Retirada mensal',
            helper: 'Deixe em branco para ver quanto dá para retirar.',
            onChanged: _refresh,
          ),
          const SizedBox(height: 12),
          _NumberWithUnitField<_RateUnit>(
            fieldKey: const Key('withdrawal-rate'),
            controller: _rate,
            label: 'Rendimento',
            suffix: '%',
            units: _rateUnits,
            unit: _rateUnit,
            onUnitChanged: (unit) => setState(() => _rateUnit = unit),
            onChanged: _refresh,
          ),
          const SizedBox(height: 12),
          _NumberWithUnitField<_PeriodUnit>(
            fieldKey: const Key('withdrawal-period'),
            controller: _period,
            label: 'Por quanto tempo (opcional)',
            units: _periodUnits,
            unit: _periodUnit,
            onUnitChanged: (unit) => setState(() => _periodUnit = unit),
            onChanged: _refresh,
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Limpar'),
            ),
          ),
        ],
      ),
    );

    if (balance <= 0) {
      return _CalculatorLayout(form: form, results: const [
        Card(
          child: EmptyState(
            icon: Icons.savings_outlined,
            title: 'Informe o saldo',
            description:
                'Veja quanto tempo o dinheiro dura com uma retirada mensal ou quanto dá para retirar para viver de renda.',
          ),
        ),
      ]);
    }

    final sustainable = WithdrawalRules.sustainableWithdrawal(
      balanceCents: balance,
      monthlyRate: rate,
    );
    final forDuration = months == null
        ? null
        : WithdrawalRules.withdrawalForDuration(
            balanceCents: balance,
            monthlyRate: rate,
            months: months,
          );
    final capacity = _MetricsCard(
      metrics: [
        _ResultMetric('Renda mensal sem consumir o saldo', _money(sustainable),
            key: const Key('withdrawal-sustainable'), color: tokens.positive),
        if (forDuration != null)
          _ResultMetric('Retirada para zerar em ${_duration(months!)}',
              _money(forDuration),
              key: const Key('withdrawal-for-duration')),
      ],
      note: rate > 0
          ? 'Rendimento de ${_percent(rate, digits: 4)} ao mês. Valores sem imposto e sem inflação.'
          : 'Sem rendimento informado, o saldo só diminui.',
    );

    if (withdrawal <= 0) {
      return _CalculatorLayout(form: form, results: [capacity]);
    }

    final simulation = WithdrawalRules.simulate(
      balanceCents: balance,
      monthlyWithdrawalCents: withdrawal,
      monthlyRate: rate,
      months: months,
    );
    final String durationText;
    if (simulation.lastsForever) {
      durationText = 'Para sempre';
    } else if (simulation.depleted) {
      durationText = _duration(simulation.monthsLasted);
    } else if (months == null) {
      durationText = 'Mais de 100 anos';
    } else {
      durationText = 'Sobra saldo';
    }
    final shown = simulation.months.take(months ?? 600).toList();

    return _CalculatorLayout(form: form, results: [
      _MetricsCard(
        metrics: [
          _ResultMetric('Quanto tempo dura', durationText,
              key: const Key('withdrawal-duration'),
              color: simulation.depleted ? scheme.error : tokens.positive),
          _ResultMetric(
              simulation.depleted
                  ? 'Saldo final'
                  : months == null
                      ? 'Saldo após 100 anos'
                      : 'Saldo após ${_duration(months)}',
              _money(simulation.endCents),
              key: const Key('withdrawal-end')),
          _ResultMetric('Total retirado', _money(simulation.totalWithdrawnCents),
              key: const Key('withdrawal-total')),
        ],
        note: simulation.lastsForever
            ? 'Os rendimentos cobrem a retirada; o saldo não diminui.'
            : 'Juros recebidos no período: ${_money(simulation.totalInterestCents)}.',
      ),
      capacity,
      Panel(
        title: 'Saldo ao longo do tempo',
        subtitle: shown.length < simulation.months.length
            ? 'Primeiros ${_duration(shown.length)}'
            : 'Evolução em ${_duration(shown.length)}',
        child: _LineChart(
          semanticLabel:
              'Gráfico do saldo: começa em ${_money(balance)} e termina em ${_money(shown.isEmpty ? balance : shown.last.balanceCents)}.',
          series: [
            _ChartSeries('Saldo', scheme.primary,
                [for (final m in shown) m.balanceCents]),
          ],
          startValues: [balance],
        ),
      ),
      _MonthTable(
        columns: const ['Mês', 'Juros', 'Retirada', 'Saldo'],
        rows: [
          for (final m in shown)
            [
              '${m.month}',
              _money(m.interestCents),
              _money(m.withdrawalCents),
              _money(m.balanceCents),
            ],
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Gráfico e tabela

class _ChartSeries {
  const _ChartSeries(this.label, this.color, this.values);

  final String label;
  final Color color;
  final List<int> values;
}

class _LineChart extends StatelessWidget {
  const _LineChart({
    required this.series,
    required this.semanticLabel,
    required this.startValues,
  });

  final List<_ChartSeries> series;

  /// Valor de cada série no mês zero.
  final List<int> startValues;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: semanticLabel,
          image: true,
          child: SizedBox(
            height: 200,
            width: double.infinity,
            child: CustomPaint(
              painter: _LineChartPainter(
                series: series,
                startValues: startValues,
                gridColor: scheme.outlineVariant.withValues(alpha: .5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 16, runSpacing: 6, children: [
          for (final s in series)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                    color: s.color, borderRadius: BorderRadius.circular(3)),
              ),
              const SizedBox(width: 6),
              Text(s.label, style: Theme.of(context).textTheme.bodySmall),
            ]),
        ]),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  _LineChartPainter({
    required this.series,
    required this.startValues,
    required this.gridColor,
  });

  final List<_ChartSeries> series;
  final List<int> startValues;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    var maxValue = 1;
    for (var i = 0; i < series.length; i++) {
      final start = i < startValues.length ? startValues[i] : 0;
      maxValue = math.max(maxValue, start);
      for (final v in series[i].values) {
        maxValue = math.max(maxValue, v);
      }
    }
    for (var i = series.length - 1; i >= 0; i--) {
      final s = series[i];
      final points = [
        i < startValues.length ? startValues[i] : 0,
        ...s.values,
      ];
      if (points.length < 2) continue;
      final path = Path();
      for (var p = 0; p < points.length; p++) {
        final x = size.width * p / (points.length - 1);
        final y = size.height - size.height * points[p] / maxValue;
        if (p == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final area = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()..color = s.color.withValues(alpha: .14));
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) =>
      old.series != series ||
      old.startValues != startValues ||
      old.gridColor != gridColor;
}

class _MonthTable extends StatelessWidget {
  const _MonthTable({required this.columns, required this.rows});

  final List<String> columns;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const monthWidth = 56.0;
    const valueWidth = 138.0;
    Widget line(List<String> cells, {bool header = false}) => Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              SizedBox(
                width: i == 0 ? monthWidth : valueWidth,
                child: Text(
                  cells[i],
                  textAlign: i == 0 ? TextAlign.left : TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: header ? FontWeight.w600 : null,
                    color: header ? scheme.onSurfaceVariant : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        );
    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('calculator-table'),
          title: const Text('Tabela mês a mês'),
          subtitle: Text(rows.length == 1 ? '1 mês' : '${rows.length} meses'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(columns, header: true),
                  const SizedBox(height: 6),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: line(row),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
