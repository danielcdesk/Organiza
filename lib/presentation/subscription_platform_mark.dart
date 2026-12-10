import 'package:flutter/material.dart';
import 'package:simple_icons/simple_icons.dart';

import 'icon_gallery.dart';

/// Plataforma de assinatura conhecida. O logotipo vem do pacote Simple Icons
/// (CC0, embutido no app; nada é baixado). Marcas fora do pacote usam letra
/// e cor da marca.
class SubscriptionPlatform {
  const SubscriptionPlatform({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    this.logo,
    this.label = '',
    this.aliases = const [],
  });

  /// Gravado em `Subscription.iconKey`; não renomeie um id existente.
  final String id;

  /// Nome sugerido ao escolher a plataforma.
  final String name;

  /// Categoria sugerida (usada se existir na lista do usuário).
  final String category;
  final Color color;
  final IconData? logo;

  /// Letras usadas quando não há logotipo no pacote.
  final String label;

  /// Trechos de nome que identificam a plataforma em assinaturas antigas.
  final List<String> aliases;
}

const _lazer = 'Lazer';
const _servicos = 'Contas e serviços';
const _educacao = 'Educação';

/// Principais plataformas do mercado, na ordem em que aparecem no seletor.
const subscriptionPlatforms = <SubscriptionPlatform>[
  SubscriptionPlatform(
      id: 'netflix',
      name: 'Netflix',
      category: _lazer,
      color: SimpleIconColors.netflix,
      logo: SimpleIcons.netflix),
  SubscriptionPlatform(
      id: 'spotify',
      name: 'Spotify',
      category: _lazer,
      color: SimpleIconColors.spotify,
      logo: SimpleIcons.spotify),
  SubscriptionPlatform(
      id: 'youtube',
      name: 'YouTube Premium',
      category: _lazer,
      color: SimpleIconColors.youtube,
      logo: SimpleIcons.youtube,
      aliases: ['youtube premium', 'youtube']),
  SubscriptionPlatform(
      id: 'primevideo',
      name: 'Amazon Prime',
      category: _lazer,
      color: Color(0xFF00A8E1),
      label: 'prime',
      aliases: ['prime video', 'amazon prime']),
  SubscriptionPlatform(
      id: 'disneyplus',
      name: 'Disney+',
      category: _lazer,
      color: Color(0xFF113CCF),
      label: 'D+',
      aliases: ['disney']),
  SubscriptionPlatform(
      id: 'max',
      name: 'Max',
      category: _lazer,
      color: Color(0xFF002BE7),
      logo: SimpleIcons.max,
      aliases: ['hbo']),
  SubscriptionPlatform(
      id: 'globoplay',
      name: 'Globoplay',
      category: _lazer,
      color: Color(0xFFE64A3C),
      label: 'g',
      aliases: ['globoplay']),
  SubscriptionPlatform(
      id: 'appletv',
      name: 'Apple TV+',
      category: _lazer,
      color: Color(0xFF111111),
      logo: SimpleIcons.appletv,
      aliases: ['apple tv']),
  SubscriptionPlatform(
      id: 'paramountplus',
      name: 'Paramount+',
      category: _lazer,
      color: SimpleIconColors.paramountplus,
      logo: SimpleIcons.paramountplus,
      aliases: ['paramount']),
  SubscriptionPlatform(
      id: 'crunchyroll',
      name: 'Crunchyroll',
      category: _lazer,
      color: SimpleIconColors.crunchyroll,
      logo: SimpleIcons.crunchyroll),
  SubscriptionPlatform(
      id: 'mubi',
      name: 'MUBI',
      category: _lazer,
      color: Color(0xFF111111),
      logo: SimpleIcons.mubi),
  SubscriptionPlatform(
      id: 'dazn',
      name: 'DAZN',
      category: _lazer,
      color: Color(0xFF111111),
      logo: SimpleIcons.dazn),
  SubscriptionPlatform(
      id: 'youtubemusic',
      name: 'YouTube Music',
      category: _lazer,
      color: SimpleIconColors.youtubemusic,
      logo: SimpleIcons.youtubemusic),
  SubscriptionPlatform(
      id: 'applemusic',
      name: 'Apple Music',
      category: _lazer,
      color: SimpleIconColors.applemusic,
      logo: SimpleIcons.applemusic),
  SubscriptionPlatform(
      id: 'deezer',
      name: 'Deezer',
      category: _lazer,
      color: SimpleIconColors.deezer,
      logo: SimpleIcons.deezer),
  SubscriptionPlatform(
      id: 'tidal',
      name: 'TIDAL',
      category: _lazer,
      color: Color(0xFF111111),
      logo: SimpleIcons.tidal),
  SubscriptionPlatform(
      id: 'amazonmusic',
      name: 'Amazon Music',
      category: _lazer,
      color: Color(0xFF25D1DA),
      label: 'a',
      aliases: ['amazon music']),
  SubscriptionPlatform(
      id: 'audible',
      name: 'Audible',
      category: _lazer,
      color: SimpleIconColors.audible,
      logo: SimpleIcons.audible),
  SubscriptionPlatform(
      id: 'playstation',
      name: 'PlayStation Plus',
      category: _lazer,
      color: SimpleIconColors.playstation,
      logo: SimpleIcons.playstation,
      aliases: ['playstation', 'ps plus']),
  SubscriptionPlatform(
      id: 'xbox',
      name: 'Xbox Game Pass',
      category: _lazer,
      color: Color(0xFF107C10),
      label: 'X',
      aliases: ['xbox', 'game pass']),
  SubscriptionPlatform(
      id: 'nintendo',
      name: 'Nintendo Switch Online',
      category: _lazer,
      color: Color(0xFFE60012),
      label: 'N',
      aliases: ['nintendo']),
  SubscriptionPlatform(
      id: 'ea',
      name: 'EA Play',
      category: _lazer,
      color: SimpleIconColors.ea,
      logo: SimpleIcons.ea,
      aliases: ['ea play']),
  SubscriptionPlatform(
      id: 'discord',
      name: 'Discord Nitro',
      category: _lazer,
      color: SimpleIconColors.discord,
      logo: SimpleIcons.discord,
      aliases: ['discord']),
  SubscriptionPlatform(
      id: 'tinder',
      name: 'Tinder',
      category: _lazer,
      color: SimpleIconColors.tinder,
      logo: SimpleIcons.tinder),
  SubscriptionPlatform(
      id: 'chatgpt',
      name: 'ChatGPT Plus',
      category: _servicos,
      color: Color(0xFF10A37F),
      label: 'GPT',
      aliases: ['chatgpt', 'openai']),
  SubscriptionPlatform(
      id: 'claude',
      name: 'Claude Pro',
      category: _servicos,
      color: SimpleIconColors.claude,
      logo: SimpleIcons.claude,
      aliases: ['claude']),
  SubscriptionPlatform(
      id: 'gemini',
      name: 'Google Gemini',
      category: _servicos,
      color: SimpleIconColors.googlegemini,
      logo: SimpleIcons.googlegemini,
      aliases: ['gemini']),
  SubscriptionPlatform(
      id: 'perplexity',
      name: 'Perplexity Pro',
      category: _servicos,
      color: SimpleIconColors.perplexity,
      logo: SimpleIcons.perplexity,
      aliases: ['perplexity']),
  SubscriptionPlatform(
      id: 'githubcopilot',
      name: 'GitHub Copilot',
      category: _servicos,
      color: Color(0xFF111111),
      logo: SimpleIcons.githubcopilot,
      aliases: ['copilot']),
  SubscriptionPlatform(
      id: 'cursor',
      name: 'Cursor Pro',
      category: _servicos,
      color: Color(0xFF111111),
      logo: SimpleIcons.cursor,
      aliases: ['cursor']),
  SubscriptionPlatform(
      id: 'icloud',
      name: 'iCloud+',
      category: _servicos,
      color: SimpleIconColors.icloud,
      logo: SimpleIcons.icloud,
      aliases: ['icloud']),
  SubscriptionPlatform(
      id: 'googleone',
      name: 'Google One',
      category: _servicos,
      color: Color(0xFF4285F4),
      logo: SimpleIcons.google,
      aliases: ['google one']),
  SubscriptionPlatform(
      id: 'dropbox',
      name: 'Dropbox',
      category: _servicos,
      color: SimpleIconColors.dropbox,
      logo: SimpleIcons.dropbox),
  SubscriptionPlatform(
      id: 'microsoft365',
      name: 'Microsoft 365',
      category: _servicos,
      color: Color(0xFFD83B01),
      label: 'M',
      aliases: ['microsoft 365', 'office 365']),
  SubscriptionPlatform(
      id: 'notion',
      name: 'Notion',
      category: _servicos,
      color: Color(0xFF111111),
      logo: SimpleIcons.notion),
  SubscriptionPlatform(
      id: 'canva',
      name: 'Canva Pro',
      category: _servicos,
      color: Color(0xFF00C4CC),
      label: 'C',
      aliases: ['canva']),
  SubscriptionPlatform(
      id: 'figma',
      name: 'Figma',
      category: _servicos,
      color: Color(0xFF111111),
      logo: SimpleIcons.figma),
  SubscriptionPlatform(
      id: 'adobe',
      name: 'Adobe Creative Cloud',
      category: _servicos,
      color: Color(0xFFDA1F26),
      label: 'A',
      aliases: ['adobe']),
  SubscriptionPlatform(
      id: 'proton',
      name: 'Proton',
      category: _servicos,
      color: SimpleIconColors.proton,
      logo: SimpleIcons.proton),
  SubscriptionPlatform(
      id: 'nordvpn',
      name: 'NordVPN',
      category: _servicos,
      color: SimpleIconColors.nordvpn,
      logo: SimpleIcons.nordvpn),
  SubscriptionPlatform(
      id: 'bitwarden',
      name: 'Bitwarden',
      category: _servicos,
      color: SimpleIconColors.bitwarden,
      logo: SimpleIcons.bitwarden),
  SubscriptionPlatform(
      id: 'zoom',
      name: 'Zoom',
      category: _servicos,
      color: SimpleIconColors.zoom,
      logo: SimpleIcons.zoom),
  SubscriptionPlatform(
      id: 'telegram',
      name: 'Telegram Premium',
      category: _servicos,
      color: SimpleIconColors.telegram,
      logo: SimpleIcons.telegram,
      aliases: ['telegram']),
  SubscriptionPlatform(
      id: 'linkedin',
      name: 'LinkedIn Premium',
      category: _servicos,
      color: Color(0xFF0A66C2),
      label: 'in',
      aliases: ['linkedin']),
  SubscriptionPlatform(
      id: 'duolingo',
      name: 'Duolingo',
      category: _educacao,
      color: SimpleIconColors.duolingo,
      logo: SimpleIcons.duolingo),
  SubscriptionPlatform(
      id: 'coursera',
      name: 'Coursera',
      category: _educacao,
      color: SimpleIconColors.coursera,
      logo: SimpleIcons.coursera),
  SubscriptionPlatform(
      id: 'udemy',
      name: 'Udemy',
      category: _educacao,
      color: SimpleIconColors.udemy,
      logo: SimpleIcons.udemy),
  SubscriptionPlatform(
      id: 'ifood',
      name: 'iFood Clube',
      category: 'Alimentação',
      color: SimpleIconColors.ifood,
      logo: SimpleIcons.ifood,
      aliases: ['ifood']),
  SubscriptionPlatform(
      id: 'uber',
      name: 'Uber One',
      category: 'Transporte',
      color: Color(0xFF111111),
      logo: SimpleIcons.uber,
      aliases: ['uber']),
  SubscriptionPlatform(
      id: 'strava',
      name: 'Strava',
      category: 'Saúde',
      color: SimpleIconColors.strava,
      logo: SimpleIcons.strava),
  SubscriptionPlatform(
      id: 'headspace',
      name: 'Headspace',
      category: 'Saúde',
      color: SimpleIconColors.headspace,
      logo: SimpleIcons.headspace),
];

final _byId = {for (final item in subscriptionPlatforms) item.id: item};

SubscriptionPlatform? platformById(String? id) => id == null ? null : _byId[id];

/// Reconhece a plataforma pelo nome, para assinaturas sem ícone escolhido.
SubscriptionPlatform? platformForName(String name) {
  final value = name.trim().toLowerCase();
  if (value.isEmpty) return null;
  for (final item in subscriptionPlatforms) {
    final keys = [item.name.toLowerCase(), item.id, ...item.aliases];
    if (keys.any((key) => value == key || value.contains(key))) return item;
  }
  return null;
}

/// Marca de uma assinatura: imagem própria, logotipo da plataforma, ícone da
/// galeria ou ícone genérico pela categoria.
class SubscriptionPlatformMark extends StatelessWidget {
  const SubscriptionPlatformMark({
    super.key,
    required this.name,
    required this.category,
    this.iconKey,
    this.customIconPath,
    this.size = 36,
  });

  final String name;
  final String category;
  final String? iconKey;
  final String? customIconPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    final platform = platformById(iconKey) ??
        (iconGallery.containsKey(iconKey) ? null : platformForName(name));
    if (customIconPath != null || platform == null) {
      final categoryName = category.trim().toLowerCase();
      final fallback = categoryName.contains('lazer')
          ? Icons.subscriptions_outlined
          : categoryName.contains('saúde')
              ? Icons.favorite_outline_rounded
              : Icons.autorenew_rounded;
      return ExcludeSemantics(
        child: IconBadge(
          iconKey: iconKey,
          customIconPath: customIconPath,
          fallback: fallback,
          color: Theme.of(context).colorScheme.primary,
          size: size * .55,
        ),
      );
    }
    return ExcludeSemantics(
        child: PlatformLogo(platform: platform, size: size));
  }
}

/// Logotipo da plataforma em branco sobre a cor da marca.
class PlatformLogo extends StatelessWidget {
  const PlatformLogo({super.key, required this.platform, this.size = 36});

  final SubscriptionPlatform platform;
  final double size;

  @override
  Widget build(BuildContext context) {
    final background = platform.color;
    final foreground = background.computeLuminance() > .6
        ? const Color(0xFF111111)
        : Colors.white;
    return Container(
      key: ValueKey('platform-logo-${platform.id}'),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * .28),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: platform.logo != null
          ? Icon(platform.logo, size: size * .56, color: foreground)
          : FittedBox(
              child: Padding(
                padding: EdgeInsets.all(size * .14),
                child: Text(
                  platform.label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: size * .5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  ),
                ),
              ),
            ),
    );
  }
}
