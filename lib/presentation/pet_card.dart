import 'package:flutter/material.dart';

import '../application/organiza_store.dart';
import '../domain/pet_rules.dart';
import 'bank_widgets.dart';
import 'motion.dart';
import 'pet_avatar.dart';
import 'shared_widgets.dart';

String petMoodName(PetMood mood) => switch (mood) {
      PetMood.happy => 'Feliz',
      PetMood.calm => 'Tranquilo',
      PetMood.worried => 'Preocupado',
      PetMood.tired => 'Cansado',
    };

/// Card do pet na Visão geral: o humor reflete o mês e os visuais são
/// liberados com conquistas.
class PetCard extends StatelessWidget {
  const PetCard({super.key, required this.store});

  final OrganizaStore store;

  PetState _state() => PetRules.evaluate(
        transactions: store.transactions,
        budgets: store.budgets,
        goals: store.financialGoals,
        investments: store.investments,
        today: store.clock.now(),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = _state();
    final chosen = store.petSkinPreference;
    final skin =
        PetRules.skin(state.unlocked.contains(chosen) ? chosen : 'classic');
    final moodColor = switch (state.mood) {
      PetMood.happy => const Color(0xFF3DD68C),
      PetMood.calm => scheme.primary,
      PetMood.worried => scheme.error,
      PetMood.tired => const Color(0xFFF5A524),
    };
    return HairlineSection(
      title: store.petName,
      trailing: ExpandingIconButton(
        icon: Icons.palette_outlined,
        label: 'Personalizar pet',
        onPressed: () => showPetDialog(context, store),
      ),
      child: Semantics(
        container: true,
        label: '${store.petName}, ${petMoodName(state.mood)}. '
            '${state.message}',
        child: ExcludeSemantics(
          child: Row(
            key: const Key('pet-card'),
            children: [
              PetAvatar(
                key: ValueKey('pet-${skin.id}-${state.mood.name}'),
                color: Color(skin.colorValue),
                mood: state.mood,
                size: 112,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: moodColor.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        petMoodName(state.mood),
                        key: const Key('pet-mood'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: moodColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeThroughSwitcher(
                      child: Text(
                        state.message,
                        key: ValueKey(state.message),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Visuais: ${state.unlocked.length} de '
                      '${PetRules.skins.length}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Janela para dar nome ao pet e escolher entre os visuais liberados.
Future<void> showPetDialog(BuildContext context, OrganizaStore store) =>
    showDialog<void>(
      context: context,
      builder: (context) => _PetDialog(store: store),
    );

class _PetDialog extends StatefulWidget {
  const _PetDialog({required this.store});

  final OrganizaStore store;

  @override
  State<_PetDialog> createState() => _PetDialogState();
}

class _PetDialogState extends State<_PetDialog> {
  late final OrganizaStore store = widget.store;
  late final PetState state = PetRules.evaluate(
    transactions: store.transactions,
    budgets: store.budgets,
    goals: store.financialGoals,
    investments: store.investments,
    today: store.clock.now(),
  );
  late final TextEditingController name =
      TextEditingController(text: store.petName);
  late String selected = store.petSkinPreference;
  String? error;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      title: const Text('Seu pet'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('pet-name'),
                controller: name,
                maxLength: 24,
                decoration: InputDecoration(
                  labelText: 'Nome',
                  errorText: error,
                ),
              ),
              const SizedBox(height: 8),
              Text('Visual', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(
                'Novos visuais aparecem quando você cumpre conquistas.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final skin in PetRules.skins)
                    Builder(builder: (context) {
                      final open = state.unlocked.contains(skin.id);
                      final active = selected == skin.id && open;
                      return Tooltip(
                        message: open ? skin.name : skin.howToUnlock,
                        child: Semantics(
                          button: open,
                          selected: active,
                          label: open
                              ? 'Visual ${skin.name}'
                              : 'Visual ${skin.name} bloqueado. '
                                  '${skin.howToUnlock}',
                          child: ExcludeSemantics(
                            child: InkWell(
                              key: Key('pet-skin-${skin.id}'),
                              borderRadius: BorderRadius.circular(16),
                              onTap: open
                                  ? () => setState(() => selected = skin.id)
                                  : null,
                              child: Container(
                                width: 128,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: active
                                        ? scheme.primary
                                        : scheme.outlineVariant,
                                    width: active ? 2 : 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    PetAvatar(
                                      color: Color(skin.colorValue),
                                      mood: PetMood.happy,
                                      size: 72,
                                      locked: !open,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(skin.name,
                                        style: theme.textTheme.labelLarge),
                                    Text(
                                      open ? 'Liberado' : skin.howToUnlock,
                                      maxLines: 3,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('pet-save'),
          onPressed: () {
            try {
              store.savePetName(name.text);
            } on ArgumentError catch (e) {
              setState(() => error = e.message as String?);
              return;
            }
            store.savePetSkinPreference(selected);
            Navigator.of(context).pop();
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
