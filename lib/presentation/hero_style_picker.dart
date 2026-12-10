import 'package:flutter/material.dart';

/// Estilos do card "Disponível no mês", na ordem exibida.
const heroStyleOptions = [
  ('minimal', 'Grafite'),
  ('solid', 'Sólido'),
  ('glass', 'Vidro'),
  ('aura', 'Aura'),
];

/// Abre a escolha de estilo direto do card de saldo. A troca é aplicada na
/// hora, para o usuário ver o card mudar atrás do diálogo.
Future<void> showHeroStylePicker(
  BuildContext context, {
  required String selected,
  required ValueChanged<String> onChanged,
}) {
  var current = selected;
  return showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Personalizar card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Escolha como o saldo do mês aparece na Visão geral.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (value, label) in heroStyleOptions)
                  HeroStyleOption(
                    key: ValueKey('hero-style-$value'),
                    value: value,
                    label: label,
                    selected: current == value,
                    onTap: () {
                      setState(() => current = value);
                      onChanged(value);
                    },
                  ),
              ],
            ),
          ],
        ),
        actions: [
          FilledButton(
            key: const Key('hero-style-done'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Concluir'),
          ),
        ],
      ),
    ),
  );
}

/// Miniatura de um estilo do card de saldo.
class HeroStyleOption extends StatelessWidget {
  const HeroStyleOption({
    super.key,
    required this.value,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String value;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final BoxDecoration preview = switch (value) {
      'glass' => BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(scheme.primary, Colors.white, dark ? .55 : .75)!,
              Color.lerp(scheme.primary, scheme.surface, .8)!,
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .6)),
        ),
      'aura' => BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: scheme.surfaceContainerLow,
          border: Border.all(color: theme.dividerColor),
          gradient: const RadialGradient(
            center: Alignment(.75, 0),
            radius: .9,
            colors: [
              Color(0xFF4F8FD8),
              Color(0xFF6A5BE2),
              Color(0x00B8A6F0),
            ],
            stops: [0, .35, .8],
          ),
        ),
      'minimal' => BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: scheme.surfaceContainerLow,
          border: Border.all(color: theme.dividerColor),
        ),
      _ => BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Color.lerp(scheme.primary, Colors.black, dark ? .2 : .1),
        ),
    };
    final lines = value == 'solid'
        ? Colors.white
        : scheme.onSurface.withValues(alpha: .7);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Estilo $label',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 128,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? scheme.primary : theme.dividerColor,
              width: selected ? 2 : 1,
            ),
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 54,
                  decoration: preview,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(width: 38, height: 5, color: lines),
                      const SizedBox(height: 8),
                      Container(width: 64, height: 10, color: lines),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: Text(label, style: theme.textTheme.labelLarge)),
                    if (selected)
                      Icon(Icons.check_circle_rounded,
                          size: 18, color: scheme.primary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
