import 'dart:io';

import 'package:flutter/material.dart';

import 'bank_widgets.dart';

import '../domain/models.dart';
import '../services/local_image_service.dart';

/// Galeria de ícones prontos, usada por categorias e assinaturas.
/// As chaves ficam gravadas no banco; não renomeie uma chave existente.
const iconGallery = <String, IconData>{
  'restaurant': Icons.restaurant_outlined,
  'grocery': Icons.local_grocery_store_outlined,
  'coffee': Icons.local_cafe_outlined,
  'delivery': Icons.delivery_dining_outlined,
  'home': Icons.home_outlined,
  'bolt': Icons.bolt_outlined,
  'water': Icons.water_drop_outlined,
  'wifi': Icons.wifi_rounded,
  'phone': Icons.smartphone_outlined,
  'car': Icons.directions_car_outlined,
  'fuel': Icons.local_gas_station_outlined,
  'bus': Icons.directions_bus_outlined,
  'flight': Icons.flight_outlined,
  'health': Icons.favorite_outline_rounded,
  'pharmacy': Icons.local_pharmacy_outlined,
  'fitness': Icons.fitness_center_outlined,
  'school': Icons.school_outlined,
  'book': Icons.menu_book_outlined,
  'work': Icons.work_outline_rounded,
  'payments': Icons.payments_outlined,
  'savings': Icons.savings_outlined,
  'trending': Icons.trending_up_rounded,
  'card': Icons.credit_card_outlined,
  'bank': Icons.account_balance_outlined,
  'shopping': Icons.shopping_bag_outlined,
  'clothes': Icons.checkroom_outlined,
  'gift': Icons.card_giftcard_outlined,
  'beauty': Icons.spa_outlined,
  'pets': Icons.pets_outlined,
  'baby': Icons.child_friendly_outlined,
  'games': Icons.sports_esports_outlined,
  'movie': Icons.movie_outlined,
  'music': Icons.music_note_outlined,
  'tv': Icons.live_tv_outlined,
  'party': Icons.local_activity_outlined,
  'travel': Icons.luggage_outlined,
  'sports': Icons.sports_soccer_outlined,
  'tools': Icons.build_outlined,
  'cloud': Icons.cloud_outlined,
  'computer': Icons.computer_outlined,
  'subscription': Icons.autorenew_rounded,
  'tax': Icons.receipt_long_outlined,
  'insurance': Icons.shield_outlined,
  'charity': Icons.volunteer_activism_outlined,
  'transfer': Icons.swap_horiz_rounded,
  'other': Icons.category_outlined,
};

/// Ícone padrão a partir do nome, para categorias sem escolha do usuário.
IconData defaultCategoryIcon(String name) {
  final value = name.toLowerCase();
  bool has(List<String> words) => words.any(value.contains);
  if (has(['aliment', 'mercado', 'restaur', 'comida'])) {
    return iconGallery['restaurant']!;
  }
  if (has(['moradia', 'casa', 'aluguel'])) return iconGallery['home']!;
  if (has(['transport', 'combust', 'uber', 'carro'])) {
    return iconGallery['car']!;
  }
  if (has(['saúde', 'saude', 'farm', 'médic'])) return iconGallery['health']!;
  if (has(['salário', 'salario', 'renda', 'freela'])) {
    return iconGallery['payments']!;
  }
  if (has(['rendimento', 'invest'])) return iconGallery['trending']!;
  if (has(['educ', 'curso'])) return iconGallery['school']!;
  if (has(['lazer', 'evento', 'diversão'])) return iconGallery['party']!;
  if (has(['pet'])) return iconGallery['pets']!;
  if (has(['compra', 'loja'])) return iconGallery['shopping']!;
  if (has(['conta', 'serviço', 'servico'])) return iconGallery['bolt']!;
  if (has(['assinatura'])) return iconGallery['subscription']!;
  if (has(['cartão', 'cartao', 'fatura'])) return iconGallery['card']!;
  if (has(['viagem'])) return iconGallery['travel']!;
  if (has(['presente'])) return iconGallery['gift']!;
  if (has(['transfer'])) return iconGallery['transfer']!;
  if (has(['vestu', 'roupa'])) return iconGallery['clothes']!;
  if (has(['imposto', 'taxa'])) return iconGallery['tax']!;
  if (has(['família', 'familia', 'filho'])) return iconGallery['baby']!;
  if (has(['doaç', 'doac'])) return iconGallery['charity']!;
  if (has(['trabalho'])) return iconGallery['work']!;
  return iconGallery['other']!;
}

/// Disponibiliza os ícones escolhidos para as categorias em todo o app.
class CategoryIconScope extends InheritedWidget {
  CategoryIconScope({
    super.key,
    required List<FinanceCategory> categories,
    required super.child,
  }) : _byName = {
          for (final item in categories) item.name.toLowerCase(): item,
        };

  final Map<String, FinanceCategory> _byName;

  static FinanceCategory? lookup(BuildContext context, String name) => context
      .dependOnInheritedWidgetOfExactType<CategoryIconScope>()
      ?._byName[name.toLowerCase()];

  @override
  bool updateShouldNotify(CategoryIconScope old) {
    if (old._byName.length != _byName.length) return true;
    for (final entry in _byName.entries) {
      final other = old._byName[entry.key];
      if (other == null ||
          other.iconKey != entry.value.iconKey ||
          other.customIconPath != entry.value.customIconPath) {
        return true;
      }
    }
    return false;
  }
}

/// Ícone de uma categoria: imagem própria, ícone da galeria ou o padrão.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    super.key,
    required this.name,
    this.color,
    this.size = 20,
    this.boxed = true,
  });

  final String name;
  final Color? color;
  final double size;

  /// Desenha o fundo arredondado em volta do ícone.
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final category = CategoryIconScope.lookup(context, name);
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: IconBadge(
        iconKey: category?.iconKey,
        customIconPath: category?.customIconPath,
        fallback: defaultCategoryIcon(name),
        color: tint,
        size: size,
        boxed: boxed,
      ),
    );
  }
}

/// Mostra uma imagem própria (se o arquivo existir), um ícone da galeria ou
/// o [fallback], com fundo opcional.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.fallback,
    required this.color,
    this.iconKey,
    this.customIconPath,
    this.size = 20,
    this.boxed = true,
  });

  final String? iconKey;
  final String? customIconPath;
  final IconData fallback;
  final Color color;
  final double size;
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final box = size * 1.8;
    if (LocalImageService.exists(customIconPath)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(box * .3),
        child: Image.file(
          File(customIconPath!),
          width: boxed ? box : size,
          height: boxed ? box : size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(fallback, size: size),
        ),
      );
    }
    final icon =
        Icon(iconGallery[iconKey] ?? fallback, size: size, color: color);
    if (!boxed) return icon;
    return Container(
      width: box,
      height: box,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(box * .3),
      ),
      child: icon,
    );
  }
}

/// Resultado do seletor: ícone da galeria, imagem própria ou padrão.
class IconChoice {
  const IconChoice({this.iconKey, this.customIconPath});

  /// Voltar ao ícone padrão.
  const IconChoice.reset()
      : iconKey = null,
        customIconPath = null;

  final String? iconKey;
  final String? customIconPath;
}

/// Abre a galeria de ícones. [pickImage] pode ser trocado em testes.
Future<IconChoice?> showIconPicker(
  BuildContext context, {
  required String title,
  String? selectedKey,
  Future<String?> Function()? pickImage,
}) =>
    showDialog<IconChoice>(
      context: context,
      builder: (context) => IconPickerDialog(
        title: title,
        selectedKey: selectedKey,
        pickImage: pickImage ?? LocalImageService.pickAndStore,
      ),
    );

class IconPickerDialog extends StatefulWidget {
  const IconPickerDialog({
    super.key,
    required this.title,
    required this.pickImage,
    this.selectedKey,
  });

  final String title;
  final String? selectedKey;
  final Future<String?> Function() pickImage;

  @override
  State<IconPickerDialog> createState() => _IconPickerDialogState();
}

class _IconPickerDialogState extends State<IconPickerDialog> {
  String? _error;

  Future<void> _pickOwn() async {
    final path = await widget.pickImage();
    if (!mounted) return;
    if (path == null) {
      setState(() => _error =
          'Nenhuma imagem usada. Escolha PNG, JPG, WEBP ou GIF de até 10 MB.');
      return;
    }
    Navigator.pop(context, IconChoice(customIconPath: path));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in iconGallery.entries)
                      Tooltip(
                        message: entry.key,
                        child: InkWell(
                          key: ValueKey('icon-option-${entry.key}'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.pop(
                              context, IconChoice(iconKey: entry.key)),
                          child: Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: entry.key == widget.selectedKey
                                  ? scheme.primary.withValues(alpha: .18)
                                  : scheme.surfaceContainerHigh,
                              border: Border.all(
                                color: entry.key == widget.selectedKey
                                    ? scheme.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Icon(entry.value, color: scheme.onSurface),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            UploadDropzone(
              onPick: _pickOwn,
              title: 'Imagem própria',
              icon: Icons.image_outlined,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: scheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, const IconChoice.reset()),
          child: const Text('Usar padrão'),
        ),
      ],
    );
  }
}

/// Lista as categorias com seus ícones; tocar numa abre a galeria.
class CategoryIconsDialog extends StatelessWidget {
  const CategoryIconsDialog({
    super.key,
    required this.listenable,
    required this.categories,
    required this.onChanged,
    this.pickImage,
  });

  /// Reconstrói a lista quando os ícones mudam.
  final Listenable listenable;
  final List<FinanceCategory> Function() categories;
  final void Function(FinanceCategory category, IconChoice choice) onChanged;
  final Future<String?> Function()? pickImage;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Ícones das categorias'),
        content: SizedBox(
          width: 460,
          height: 460,
          child: ListenableBuilder(
            listenable: listenable,
            builder: (context, _) {
              final all = categories();
              Widget section(String title, TransactionType type) {
                final items = all.where((item) => item.type == type).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                      child: Text(title,
                          style: Theme.of(context).textTheme.labelLarge),
                    ),
                    for (final item in items)
                      ListTile(
                        key: ValueKey('category-icon-${item.id}'),
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        leading: CategoryIcon(name: item.name),
                        title: Text(item.name),
                        trailing: const Icon(Icons.edit_outlined, size: 18),
                        onTap: () async {
                          final choice = await showIconPicker(
                            context,
                            title: 'Ícone de ${item.name}',
                            selectedKey: item.iconKey,
                            pickImage: pickImage,
                          );
                          if (choice != null) onChanged(item, choice);
                        },
                      ),
                  ],
                );
              }

              return ListView(children: [
                section('Despesas', TransactionType.expense),
                section('Receitas', TransactionType.income),
              ]);
            },
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Concluir'),
          ),
        ],
      );
}
