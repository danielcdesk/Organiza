import 'package:flutter/material.dart';

@immutable
class OrganizaDesignTokens extends ThemeExtension<OrganizaDesignTokens> {
  const OrganizaDesignTokens({
    required this.spaceXs,
    required this.spaceSm,
    required this.spaceMd,
    required this.spaceLg,
    required this.spaceXl,
    required this.radiusSm,
    required this.radiusMd,
    required this.radiusLg,
    required this.minTapTarget,
    required this.quickActionDiameter,
    required this.hairlineThickness,
    required this.navHeight,
    required this.heroSurface,
    required this.heroSurfaceStrong,
    required this.positive,
    required this.warning,
    required this.neutral,
  });

  final double spaceXs;
  final double spaceSm;
  final double spaceMd;
  final double spaceLg;
  final double spaceXl;
  final double radiusSm;
  final double radiusMd;
  final double radiusLg;
  final double minTapTarget;
  final double quickActionDiameter;
  final double hairlineThickness;
  final double navHeight;
  final Color heroSurface;
  final Color heroSurfaceStrong;
  final Color positive;
  final Color warning;
  final Color neutral;

  static OrganizaDesignTokens of(BuildContext context) =>
      Theme.of(context).extension<OrganizaDesignTokens>() ??
      OrganizaDesignTokens.fallback(Theme.of(context).colorScheme);

  factory OrganizaDesignTokens.fallback(ColorScheme scheme) =>
      OrganizaDesignTokens(
        spaceXs: 4,
        spaceSm: 8,
        spaceMd: 16,
        spaceLg: 24,
        spaceXl: 32,
        radiusSm: 10,
        radiusMd: 16,
        radiusLg: 24,
        minTapTarget: 48,
        quickActionDiameter: 56,
        hairlineThickness: 1,
        navHeight: 76,
        heroSurface: scheme.surfaceContainer,
        heroSurfaceStrong: scheme.surfaceContainerHigh,
        positive: scheme.secondary,
        warning: scheme.tertiary,
        neutral: scheme.onSurfaceVariant,
      );

  @override
  OrganizaDesignTokens copyWith({
    double? spaceXs,
    double? spaceSm,
    double? spaceMd,
    double? spaceLg,
    double? spaceXl,
    double? radiusSm,
    double? radiusMd,
    double? radiusLg,
    double? minTapTarget,
    double? quickActionDiameter,
    double? hairlineThickness,
    double? navHeight,
    Color? heroSurface,
    Color? heroSurfaceStrong,
    Color? positive,
    Color? warning,
    Color? neutral,
  }) =>
      OrganizaDesignTokens(
        spaceXs: spaceXs ?? this.spaceXs,
        spaceSm: spaceSm ?? this.spaceSm,
        spaceMd: spaceMd ?? this.spaceMd,
        spaceLg: spaceLg ?? this.spaceLg,
        spaceXl: spaceXl ?? this.spaceXl,
        radiusSm: radiusSm ?? this.radiusSm,
        radiusMd: radiusMd ?? this.radiusMd,
        radiusLg: radiusLg ?? this.radiusLg,
        minTapTarget: minTapTarget ?? this.minTapTarget,
        quickActionDiameter: quickActionDiameter ?? this.quickActionDiameter,
        hairlineThickness: hairlineThickness ?? this.hairlineThickness,
        navHeight: navHeight ?? this.navHeight,
        heroSurface: heroSurface ?? this.heroSurface,
        heroSurfaceStrong: heroSurfaceStrong ?? this.heroSurfaceStrong,
        positive: positive ?? this.positive,
        warning: warning ?? this.warning,
        neutral: neutral ?? this.neutral,
      );

  @override
  OrganizaDesignTokens lerp(
      covariant ThemeExtension<OrganizaDesignTokens>? other, double t) {
    if (other is! OrganizaDesignTokens) return this;
    return OrganizaDesignTokens(
      spaceXs: _lerp(spaceXs, other.spaceXs, t),
      spaceSm: _lerp(spaceSm, other.spaceSm, t),
      spaceMd: _lerp(spaceMd, other.spaceMd, t),
      spaceLg: _lerp(spaceLg, other.spaceLg, t),
      spaceXl: _lerp(spaceXl, other.spaceXl, t),
      radiusSm: _lerp(radiusSm, other.radiusSm, t),
      radiusMd: _lerp(radiusMd, other.radiusMd, t),
      radiusLg: _lerp(radiusLg, other.radiusLg, t),
      minTapTarget: _lerp(minTapTarget, other.minTapTarget, t),
      quickActionDiameter:
          _lerp(quickActionDiameter, other.quickActionDiameter, t),
      hairlineThickness: _lerp(hairlineThickness, other.hairlineThickness, t),
      navHeight: _lerp(navHeight, other.navHeight, t),
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroSurfaceStrong:
          Color.lerp(heroSurfaceStrong, other.heroSurfaceStrong, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

/// Paleta de um tema do Organiza. O app tem três: Grafite (escuro, padrão),
/// Claro e Dourado.
@immutable
class OrganizaPalette {
  const OrganizaPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.card,
    required this.containerLow,
    required this.container,
    required this.containerHigh,
    required this.containerHighest,
    required this.hairline,
    required this.outline,
    required this.text,
    required this.textMuted,
    required this.positive,
    required this.error,
    required this.warning,
    required this.tertiary,
    required this.inverse,
    required this.onInverse,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color card;
  final Color containerLow;
  final Color container;
  final Color containerHigh;
  final Color containerHighest;

  /// Borda decorativa fina de cards e divisórias.
  final Color hairline;

  /// Borda de controles (campos, botões contornados): contraste ≥ 3:1.
  final Color outline;
  final Color text;
  final Color textMuted;
  final Color positive;
  final Color error;
  final Color warning;
  final Color tertiary;

  /// Botão principal: claro sobre escuro no Grafite, escuro sobre claro nos
  /// demais.
  final Color inverse;
  final Color onInverse;

  bool get isDark => brightness == Brightness.dark;

  static const graphite = OrganizaPalette(
    brightness: Brightness.dark,
    background: Color(0xFF09090A),
    surface: Color(0xFF151517),
    card: Color(0xFF151517),
    containerLow: Color(0xFF1B1B1E),
    container: Color(0xFF1E1E21),
    containerHigh: Color(0xFF242428),
    containerHighest: Color(0xFF2D2D32),
    hairline: Color(0xFF26262A),
    outline: Color(0xFF686871),
    text: Color(0xFFF4F4F5),
    textMuted: Color(0xFF9D9DA6),
    positive: Color(0xFF3DD68C),
    error: Color(0xFFFF6B78),
    warning: Color(0xFFF5B83D),
    tertiary: Color(0xFF9B8CFF),
    inverse: Color(0xFFF4F4F5),
    onInverse: Color(0xFF0A0A0B),
  );

  static const light = OrganizaPalette(
    brightness: Brightness.light,
    background: Color(0xFFF4F4F5),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    containerLow: Color(0xFFFAFAFA),
    container: Color(0xFFF2F2F3),
    containerHigh: Color(0xFFEBEBED),
    containerHighest: Color(0xFFE3E3E6),
    hairline: Color(0xFFE4E4E7),
    outline: Color(0xFF8A8A93),
    text: Color(0xFF18181B),
    textMuted: Color(0xFF5F5F68),
    positive: Color(0xFF16794A),
    error: Color(0xFFB3261E),
    warning: Color(0xFF8A5A00),
    tertiary: Color(0xFF6152D0),
    inverse: Color(0xFF18181B),
    onInverse: Color(0xFFFFFFFF),
  );

  /// Crepúsculo: paleta enviada pelo usuário (#F2C230, #F2921D, #F24F13,
  /// #8082A6, #46334F) sobre fundo ameixa escuro.
  static const twilight = OrganizaPalette(
    brightness: Brightness.dark,
    background: Color(0xFF1C1420),
    surface: Color(0xFF281E2E),
    card: Color(0xFF281E2E),
    containerLow: Color(0xFF30243A),
    container: Color(0xFF34283D),
    containerHigh: Color(0xFF3D2F47),
    containerHighest: Color(0xFF46334F),
    hairline: Color(0xFF3E3047),
    outline: Color(0xFF8082A6),
    text: Color(0xFFF7F0E8),
    textMuted: Color(0xFFB4B5CF),
    positive: Color(0xFF6FD9A3),
    error: Color(0xFFFF7A8C),
    warning: Color(0xFFF2C230),
    tertiary: Color(0xFF8082A6),
    inverse: Color(0xFFF2C230),
    onInverse: Color(0xFF281E2E),
  );

  static const gold = OrganizaPalette(
    brightness: Brightness.light,
    background: Color(0xFFEBDDBB),
    surface: Color(0xFFFBF5E7),
    card: Color(0xFFFBF5E7),
    containerLow: Color(0xFFF8F0DC),
    container: Color(0xFFF3E7CB),
    containerHigh: Color(0xFFEDDFBD),
    containerHighest: Color(0xFFE5D4AC),
    hairline: Color(0xFFE3D0A4),
    outline: Color(0xFF94804F),
    text: Color(0xFF2A2011),
    textMuted: Color(0xFF66563A),
    positive: Color(0xFF1F6E3F),
    error: Color(0xFFA8281F),
    warning: Color(0xFF7A4E00),
    tertiary: Color(0xFF5E4BB8),
    inverse: Color(0xFF2A2011),
    onInverse: Color(0xFFFBF5E7),
  );
}

abstract final class OrganizaTheme {
  static const lime = Color(0xFFB64F21);
  static const green = Color(0xFF1B7548);
  static const red = Color(0xFFB3261E);
  static const orange = Color(0xFFB64F21);
  static const espresso = Color(0xFF231816);
  static const paper = Color(0xFFF8F7F5);

  static const accentColors = <String, Color>{
    'organiza': orange,
    'blue': Color(0xFF3B6EDB),
    'green': Color(0xFF287D59),
    'purple': Color(0xFF7454C8),
    'pink': Color(0xFFB64D76),
    'red': Color(0xFFB94A48),
    'teal': Color(0xFF157A78),
    'neutral': Color(0xFF5E625F),
  };

  /// Temas que o usuário escolhe em Aparência. `system` segue o Windows entre
  /// Grafite e Claro.
  static const themeIds = ['dark', 'light', 'gold', 'twilight', 'system'];

  /// Estilo para horários, datas curtas e códigos: monoespaçada do sistema,
  /// sem baixar fontes.
  static const mono = TextStyle(
    fontFamily: 'Cascadia Mono',
    fontFamilyFallback: ['Consolas', 'Roboto Mono', 'monospace'],
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData light([String accent = 'organiza']) =>
      _build(OrganizaPalette.light, accent);
  static ThemeData dark([String accent = 'organiza']) =>
      _build(OrganizaPalette.graphite, accent);
  static ThemeData gold([String accent = 'organiza']) =>
      _build(OrganizaPalette.gold, accent);
  static ThemeData twilight([String accent = 'organiza']) =>
      _build(OrganizaPalette.twilight, accent);

  /// Converte a preferência salva em modo e temas para o MaterialApp.
  static (ThemeMode, ThemeData, ThemeData) themeFor(
    String preference,
    String accent,
  ) =>
      switch (preference) {
        'light' => (ThemeMode.light, light(accent), dark(accent)),
        'gold' => (ThemeMode.light, gold(accent), dark(accent)),
        'twilight' => (ThemeMode.dark, light(accent), twilight(accent)),
        'system' => (ThemeMode.system, light(accent), dark(accent)),
        _ => (ThemeMode.dark, light(accent), dark(accent)),
      };

  /// Escurece (fundo claro) ou clareia (fundo escuro) [color] até atingir
  /// [ratio] de contraste contra [background].
  static Color ensureContrast(Color color, Color background, double ratio) {
    final towards =
        background.computeLuminance() > .4 ? Colors.black : Colors.white;
    var result = color;
    for (var i = 0; i < 20 && contrast(result, background) < ratio; i++) {
      result = Color.lerp(result, towards, .1)!;
    }
    return result;
  }

  static double contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + .05) / (lo + .05);
  }

  /// Ajustes de densidade e navegação para o fluxo móvel.
  static ThemeData mobile(ThemeData base) {
    final scheme = base.colorScheme;
    final hairline = scheme.outlineVariant;
    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(
        toolbarHeight: 58,
        shape: Border(bottom: BorderSide(color: hairline)),
      ),
      navigationBarTheme: base.navigationBarTheme.copyWith(
        height: 68,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      ),
      chipTheme: base.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      ),
    );
  }

  static ThemeData _build(OrganizaPalette p, String accent) {
    final dark = p.isDark;
    final rawAccent = accentColors[accent] ?? orange;
    final lifted = dark
        ? accent == 'organiza'
            ? p == OrganizaPalette.twilight
                ? const Color(0xFFF2921D)
                : const Color(0xFFFF8A3D)
            : Color.alphaBlend(Colors.white.withValues(alpha: .25), rawAccent)
        : p == OrganizaPalette.gold && accent == 'organiza'
            ? const Color(0xFF8F5F10)
            : rawAccent;
    final primary = ensureContrast(lifted, p.surface, 4.6);
    final onPrimary = contrast(Colors.white, primary) >= 4.5
        ? Colors.white
        : const Color(0xFF111111);
    final positive = ensureContrast(p.positive, p.surface, 4.6);
    final error = ensureContrast(p.error, p.surface, 4.6);
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: p.brightness,
      surface: p.surface,
      error: error,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: Color.alphaBlend(
          primary.withValues(alpha: dark ? .18 : .14), p.surface),
      onPrimaryContainer: p.text,
      secondary: positive,
      onSecondary: contrast(Colors.white, positive) >= 4.5
          ? Colors.white
          : const Color(0xFF08170F),
      tertiary: p.tertiary,
      onSurface: p.text,
      onSurfaceVariant: p.textMuted,
      outline: p.outline,
      outlineVariant: p.hairline,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.containerLow,
      surfaceContainer: p.container,
      surfaceContainerHigh: p.containerHigh,
      surfaceContainerHighest: p.containerHighest,
      inverseSurface: p.inverse,
      onInverseSurface: p.onInverse,
      surfaceTint: Colors.transparent,
    );
    final focusSide = WidgetStateProperty.resolveWith<BorderSide?>((states) {
      if (states.contains(WidgetState.focused)) {
        return BorderSide(color: primary, width: 2);
      }
      return null;
    });
    const pill = StadiumBorder();

    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.hairline,
      focusColor: primary.withValues(alpha: .22),
      hoverColor: p.text.withValues(alpha: dark ? .05 : .04),
      splashFactory: InkSparkle.splashFactory,
      fontFamily: 'Segoe UI Variable',
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );

    return base.copyWith(
      extensions: [
        OrganizaDesignTokens.fallback(scheme).copyWith(
          radiusSm: 12,
          radiusMd: 16,
          radiusLg: 22,
          heroSurface: p.container,
          heroSurfaceStrong: p.containerHigh,
          positive: positive,
          warning: ensureContrast(p.warning, p.surface, 4.6),
        ),
      ],
      textTheme: base.textTheme
          .copyWith(
            displaySmall: base.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1.6,
            ),
            headlineMedium: base.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -1.0,
            ),
            headlineSmall: base.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -.6,
            ),
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -.3,
            ),
            titleMedium: base.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
            labelMedium: base.textTheme.labelMedium?.copyWith(
              color: p.textMuted,
              letterSpacing: .2,
            ),
            bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.45),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.4),
            bodySmall: base.textTheme.bodySmall?.copyWith(color: p.textMuted),
          )
          .apply(
            bodyColor: p.text,
            displayColor: p.text,
          ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.hairline),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.hairline, thickness: 1, space: 1),
      listTileTheme: ListTileThemeData(
        iconColor: p.textMuted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.containerLow,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: TextStyle(color: p.textMuted),
        hintStyle: TextStyle(color: p.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.inverse,
          foregroundColor: p.onInverse,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: pill,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ).copyWith(side: focusSide),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: p.containerHigh,
          foregroundColor: p.text,
          minimumSize: const Size(0, 48),
          shape: pill,
        ).copyWith(side: focusSide),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: pill,
        ).copyWith(side: focusSide),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          backgroundColor: p.containerLow,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: pill,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ).copyWith(side: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.focused)) {
            return BorderSide(color: primary, width: 2);
          }
          if (states.contains(WidgetState.hovered)) {
            return BorderSide(color: p.outline);
          }
          return BorderSide(color: p.hairline);
        })),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: p.text,
          shape: const CircleBorder(),
        ).copyWith(side: focusSide),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.inverse,
        foregroundColor: p.onInverse,
        shape: pill,
        elevation: 0,
      ),
      chipTheme: base.chipTheme.copyWith(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: const StadiumBorder(),
        side: BorderSide(color: p.hairline),
        backgroundColor: p.containerLow,
        selectedColor: Color.alphaBlend(
            primary.withValues(alpha: dark ? .22 : .16), p.surface),
        labelStyle: TextStyle(fontWeight: FontWeight.w600, color: p.text),
        checkmarkColor: p.text,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? p.containerHighest
                : p.containerLow,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? p.text : p.textMuted,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: p.hairline)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? p.onInverse : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.inverse
              : p.containerHigh,
        ),
        trackOutlineColor: WidgetStatePropertyAll(p.hairline),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: p.hairline),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: p.containerHighest,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(99),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.text,
        inactiveTrackColor: p.containerHighest,
        thumbColor: p.text,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        thumbColor: WidgetStatePropertyAll(p.containerHighest),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.inverse,
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: TextStyle(color: p.onInverse),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.inverse,
        contentTextStyle: TextStyle(color: p.onInverse),
        shape: const StadiumBorder(),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: p.hairline)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 74,
        backgroundColor: p.containerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.containerHighest,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w600, color: p.text),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        modalBackgroundColor: p.card,
        showDragHandle: true,
        dragHandleColor: p.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: p.containerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.containerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.hairline),
        ),
      ),
    );
  }
}
