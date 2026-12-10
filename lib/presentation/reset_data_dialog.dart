import 'package:flutter/material.dart';

/// Palavra que o usuário precisa digitar para liberar o botão de apagar.
const resetConfirmationWord = 'APAGAR';

/// Pede a confirmação para apagar os dados financeiros.
///
/// Devolve a senha escolhida para a cópia de segurança, ou `null` se o
/// usuário cancelar. O botão só é liberado com [resetConfirmationWord]
/// digitado exatamente e uma senha de pelo menos 8 caracteres confirmada.
Future<String?> showResetFinancialDataDialog(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _ResetFinancialDataDialog(),
    );

class _ResetFinancialDataDialog extends StatefulWidget {
  const _ResetFinancialDataDialog();

  @override
  State<_ResetFinancialDataDialog> createState() =>
      _ResetFinancialDataDialogState();
}

class _ResetFinancialDataDialogState extends State<_ResetFinancialDataDialog> {
  final _word = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();

  @override
  void initState() {
    super.initState();
    for (final controller in [_word, _password, _passwordConfirmation]) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _word.dispose();
    _password.dispose();
    _passwordConfirmation.dispose();
    super.dispose();
  }

  bool get _wordOk => _word.text.trim() == resetConfirmationWord;
  bool get _passwordLongEnough => _password.text.length >= 8;
  bool get _passwordsMatch => _password.text == _passwordConfirmation.text;
  bool get _canConfirm => _wordOk && _passwordLongEnough && _passwordsMatch;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: Icon(Icons.warning_amber_rounded, color: scheme.error),
      title: const Text('Apagar dados financeiros?'),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Serão apagados contas, lançamentos, cartões e faturas, '
              'investimentos, assinaturas, metas, lista de desejos, tarefas, '
              'limites, divisões da renda e categorias criadas por você.',
            ),
            const SizedBox(height: 8),
            const Text(
              'Seu perfil, o pet, o tema e o layout continuam iguais.',
            ),
            const SizedBox(height: 8),
            const Text(
              'Antes de apagar, o Organiza salva uma cópia protegida pela '
              'senha abaixo. Com ela você pode restaurar tudo em '
              '"Restaurar backup".',
            ),
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('reset-confirm-word'),
              controller: _word,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Digite $resetConfirmationWord para confirmar',
                errorText: _word.text.isNotEmpty && !_wordOk
                    ? 'Digite exatamente $resetConfirmationWord'
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('reset-password'),
              controller: _password,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Senha da cópia de segurança',
                helperText: 'Use pelo menos 8 caracteres.',
                errorText: _password.text.isNotEmpty && !_passwordLongEnough
                    ? 'A senha deve ter pelo menos 8 caracteres.'
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('reset-password-confirm'),
              controller: _passwordConfirmation,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Confirmar senha',
                errorText:
                    _passwordConfirmation.text.isNotEmpty && !_passwordsMatch
                        ? 'As senhas não conferem.'
                        : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const ValueKey('reset-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed:
              _canConfirm ? () => Navigator.pop(context, _password.text) : null,
          child: const Text('Apagar dados'),
        ),
      ],
    );
  }
}
