import 'dart:math';

import 'package:flutter/material.dart';

import 'l10n/l10n.dart';

export 'l10n/dates.dart';
export 'l10n/l10n.dart';
export 'l10n/material.dart';

// ── Palettes ────────────────────────────────────────────────────────────────
// Every screen draws from the current palette's few colours. The getters
// below read whichever palette is active, so switching themes is one call.

/// One colour theme for the whole suite.
@immutable
class ToolboxPalette {
  const ToolboxPalette({
    required this.id,
    this.dark = false,
    required this.paper,
    required this.card,
    required this.sand,
    required this.sandDeep,
    required this.line,
    required this.ink,
    required this.primary,
    required this.muted,
    required this.faint,
    required this.accent,
    required this.rose,
    required this.roseWash,
    required this.danger,
    required this.third,
    required this.ring,
    required this.off,
    required this.smallRow,
    required this.cardBorder,
    required this.panel,
  });

  /// Builds a palette from its five main colours; the quieter tints are
  /// mixed from them.
  factory ToolboxPalette.mix({
    required String id,
    bool dark = false,
    required Color paper,
    Color? card,
    required Color ink,
    required Color primary,
    required Color accent,
    required Color third,
    Color? danger,
  }) {
    final surface = card ?? (dark ? paper : Colors.white);
    Color mixIn(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final tint = dark ? ink : primary;
    return ToolboxPalette(
      id: id,
      dark: dark,
      paper: paper,
      card: surface,
      sand: mixIn(dark ? surface : paper, tint, dark ? .07 : .055),
      sandDeep: mixIn(dark ? surface : paper, tint, dark ? .16 : .14),
      line: mixIn(dark ? surface : paper, tint, dark ? .1 : .08),
      ink: ink,
      primary: primary,
      muted: mixIn(ink, paper, .42),
      faint: mixIn(ink, paper, .6),
      accent: accent,
      rose: mixIn(accent, surface, .4),
      roseWash: mixIn(dark ? surface : paper, accent, dark ? .2 : .11),
      danger:
          danger ?? (dark ? const Color(0xffe0786b) : const Color(0xffb3453a)),
      third: third,
      ring: mixIn(surface, primary, dark ? .45 : .3),
      off: mixIn(surface, ink, .32),
      smallRow: mixIn(surface, tint, dark ? .04 : .035),
      cardBorder: mixIn(surface, tint, dark ? .1 : .08),
      panel: mixIn(paper, tint, dark ? .04 : .03),
    );
  }

  final String id;

  /// Its name and what it looks like, for the theme picker.
  String get label => switch (id) {
    'lavender-haze' => tr.themeLavenderHaze,
    'desert-rose' => tr.themeDesertRose,
    'ocean-depths' => tr.themeOceanDepths,
    'sunset-boulevard' => tr.themeSunsetBoulevard,
    'forest-canopy' => tr.themeForestCanopy,
    'modern-minimalist' => tr.themeModernMinimalist,
    'golden-hour' => tr.themeGoldenHour,
    'arctic-frost' => tr.themeArcticFrost,
    'botanical-garden' => tr.themeBotanicalGarden,
    'tech-innovation' => tr.themeTechInnovation,
    'midnight-galaxy' => tr.themeMidnightGalaxy,
    'pebble-paper' => tr.themePebblePaper,
    'midnight-mocha' => tr.themeMidnightMocha,
    'sage-notebook' => tr.themeSageNotebook,
    'paper-ink' => tr.themePaperInk,
    'citrus-grove' => tr.themeCitrusGrove,
    'nordic-fjord' => tr.themeNordicFjord,
    _ => id,
  };

  String get blurb => switch (id) {
    'lavender-haze' => tr.themePaleLilacAndDeepVioletDreamy,
    'desert-rose' => tr.themeDustyRoseAndBurgundySoftAnd,
    'ocean-depths' => tr.themeCalmNavyAndTealSeriousFocused,
    'sunset-boulevard' => tr.themeWarmOrangeAndSandEnergetic,
    'forest-canopy' => tr.themeDeepGreensOnIvoryQuietEarthy,
    'modern-minimalist' => tr.themeGreysOnlyVeryCleanLittlePersonality,
    'golden-hour' => tr.themeMustardAndChocolateCosyAutumnal,
    'arctic-frost' => tr.themeIcyBlueAndSteelCrispClinical,
    'botanical-garden' => tr.themeFernMarigoldTerracottaLively,
    'tech-innovation' => tr.themeDarkWithElectricBlueBoldTechy,
    'midnight-galaxy' => tr.themeDeepPurpleDarkModeDramatic,
    'pebble-paper' => tr.themeCreamInkAndAWarmClay,
    'midnight-mocha' => tr.themeDesertRoseAfterDarkForNight,
    'sage-notebook' => tr.themeSoftGreensLikeAPaperPlanner,
    'paper-ink' => tr.themeBlackAndWhiteWithOneRed,
    'citrus-grove' => tr.themeSunnyCreamAndOrangeCheerful,
    'nordic-fjord' => tr.themeMistyBlueGreyAndSlateCool,
    _ => '',
  };

  /// Light text on dark surfaces.
  final bool dark;

  /// Page background.
  final Color paper;

  /// Cards, dialogs and menus.
  final Color card;

  /// Quiet fills: tab tracks, search boxes, empty blocks.
  final Color sand;

  /// Stronger fills and outlines.
  final Color sandDeep;

  /// Hairlines and dividers.
  final Color line;

  /// Body text.
  final Color ink;

  /// Headings, primary buttons, selection.
  final Color primary;

  /// Secondary text.
  final Color muted;

  /// Finished or disabled text.
  final Color faint;

  /// The accent, for "now", ticks and highlights.
  final Color accent;

  /// A soft version of the accent.
  final Color rose;

  /// A wash of the accent for selected and tinted surfaces.
  final Color roseWash;
  final Color danger;

  /// MochaList's own colour.
  final Color third;

  /// The ring of an open check circle.
  final Color ring;

  /// Paused and dropped states.
  final Color off;

  /// Background of compact task rows.
  final Color smallRow;

  /// Outline of task cards.
  final Color cardBorder;

  /// The wide layout's side panel.
  final Color panel;

  /// Text and icons on [primary].
  Color get onPrimary => _readableOn(primary);

  /// Text and icons on [accent].
  Color get onAccent => _readableOn(accent);

  /// White or near-black, whichever stands out more against [fill].
  static Color _readableOn(Color fill) {
    const darkText = Color(0xff1c1820);
    final l = fill.computeLuminance();
    final onWhite = 1.05 / (l + .05);
    final onDark = (l + .05) / (darkText.computeLuminance() + .05);
    return onWhite >= onDark ? Colors.white : darkText;
  }
}

/// The original Toolbox look, in pale lilac and deep violet. The default.
const lavenderHaze = ToolboxPalette(
  id: 'lavender-haze',
  paper: Color(0xfff8f6fc),
  card: Colors.white,
  sand: Color(0xffefeaf7),
  sandDeep: Color(0xffe6e0f2),
  line: Color(0xffebe5f4),
  ink: Color(0xff2a2140),
  primary: Color(0xff3b2f5c),
  muted: Color(0xff7d7491),
  faint: Color(0xffa59cb8),
  accent: Color(0xff9c88c9),
  rose: Color(0xffc3b4e3),
  roseWash: Color(0xffefeaf9),
  danger: Color(0xffa8433a),
  third: Color(0xffc9a0c8),
  ring: Color(0xffc9bfe0),
  off: Color(0xffbdb3d4),
  smallRow: Color(0xfff3eff9),
  cardBorder: Color(0xffece6f5),
  panel: Color(0xfff3f0fa),
);

const desertRose = ToolboxPalette(
  id: 'desert-rose',
  paper: Color(0xfffdf8f6),
  card: Colors.white,
  sand: Color(0xfff6ece5),
  sandDeep: Color(0xffe8d5c4),
  line: Color(0xffefe3db),
  ink: Color(0xff3d2330),
  primary: Color(0xff5d2e46),
  muted: Color(0xff8f7682),
  faint: Color(0xffa8919c),
  accent: Color(0xffb87d6d),
  rose: Color(0xffd4a5a5),
  roseWash: Color(0xfff7e9e7),
  danger: Color(0xffa8433a),
  third: Color(0xffc48a8a),
  ring: Color(0xffcfb6bd),
  off: Color(0xffc4adb5),
  smallRow: Color(0xfff9efeb),
  cardBorder: Color(0xfff1e4dd),
  panel: Color(0xfffaf1ed),
);

/// Every theme the picker offers, in the order it shows them.
final toolboxPalettes = <ToolboxPalette>[
  lavenderHaze,
  desertRose,
  ToolboxPalette.mix(
    id: 'ocean-depths',
    paper: const Color(0xfff3f9f8),
    ink: const Color(0xff1a2332),
    primary: const Color(0xff1f3a4d),
    accent: const Color(0xff2d8b8b),
    third: const Color(0xff5fa8ab),
  ),
  ToolboxPalette.mix(
    id: 'sunset-boulevard',
    paper: const Color(0xfffff8f0),
    ink: const Color(0xff1f2f36),
    primary: const Color(0xff264653),
    accent: const Color(0xffe76f51),
    third: const Color(0xffe9a04f),
  ),
  ToolboxPalette.mix(
    id: 'forest-canopy',
    paper: const Color(0xfffaf9f6),
    ink: const Color(0xff1f2e1e),
    primary: const Color(0xff2d4a2b),
    accent: const Color(0xff7d8471),
    third: const Color(0xff9aa37c),
  ),
  ToolboxPalette.mix(
    id: 'modern-minimalist',
    paper: const Color(0xfffafafa),
    ink: const Color(0xff222b31),
    primary: const Color(0xff36454f),
    accent: const Color(0xff708090),
    third: const Color(0xff9aa5ae),
  ),
  ToolboxPalette.mix(
    id: 'golden-hour',
    paper: const Color(0xfffbf6ee),
    ink: const Color(0xff33291f),
    primary: const Color(0xff4a403a),
    accent: const Color(0xffc1666b),
    third: const Color(0xffd9a21b),
  ),
  ToolboxPalette.mix(
    id: 'arctic-frost',
    paper: const Color(0xfff6f8fb),
    ink: const Color(0xff1e2a3a),
    primary: const Color(0xff2f4b73),
    accent: const Color(0xff4a6fa5),
    third: const Color(0xff8aa9d6),
  ),
  ToolboxPalette.mix(
    id: 'botanical-garden',
    paper: const Color(0xfff5f3ed),
    ink: const Color(0xff23362a),
    primary: const Color(0xff4a7c59),
    accent: const Color(0xffb7472a),
    third: const Color(0xffe0951a),
  ),
  ToolboxPalette.mix(
    id: 'tech-innovation',
    dark: true,
    paper: const Color(0xff141414),
    card: const Color(0xff1e1e1e),
    ink: const Color(0xfff2f5ff),
    primary: const Color(0xff3d8bff),
    accent: const Color(0xff00c8d8),
    third: const Color(0xff7aa8ff),
  ),
  ToolboxPalette.mix(
    id: 'midnight-galaxy',
    dark: true,
    paper: const Color(0xff1d1430),
    card: const Color(0xff2b1e3e),
    ink: const Color(0xffe6e6fa),
    primary: const Color(0xffa490c2),
    accent: const Color(0xff8a8fe0),
    third: const Color(0xffc7a8e0),
  ),
  ToolboxPalette.mix(
    id: 'pebble-paper',
    paper: const Color(0xfffffdf8),
    ink: const Color(0xff253530),
    primary: const Color(0xff29352f),
    accent: const Color(0xffd46b49),
    third: const Color(0xff7b9a6b),
  ),
  ToolboxPalette.mix(
    id: 'midnight-mocha',
    dark: true,
    paper: const Color(0xff1a1618),
    card: const Color(0xff2a2427),
    ink: const Color(0xffefe2d8),
    primary: const Color(0xffd9a7a0),
    accent: const Color(0xffc48a8a),
    third: const Color(0xffe8c39a),
  ),
  ToolboxPalette.mix(
    id: 'sage-notebook',
    paper: const Color(0xfff7f8f3),
    ink: const Color(0xff2a3b2f),
    primary: const Color(0xff3e5a47),
    accent: const Color(0xff7f9a72),
    third: const Color(0xffa3b38f),
  ),
  ToolboxPalette.mix(
    id: 'paper-ink',
    paper: const Color(0xfffafaf7),
    ink: const Color(0xff1c1c1c),
    primary: const Color(0xff1c1c1c),
    accent: const Color(0xffd24b2a),
    third: const Color(0xff8a8a80),
  ),
  ToolboxPalette.mix(
    id: 'citrus-grove',
    paper: const Color(0xfffffbf2),
    ink: const Color(0xff2a3324),
    primary: const Color(0xff2f3b2a),
    accent: const Color(0xffe08a2b),
    third: const Color(0xffd4ad35),
  ),
  ToolboxPalette.mix(
    id: 'nordic-fjord',
    paper: const Color(0xfff4f7f8),
    ink: const Color(0xff1d2a30),
    primary: const Color(0xff22333b),
    accent: const Color(0xff5b8a9a),
    third: const Color(0xff8fb0bc),
  ),
];

/// The palette every screen paints with. Change it with [setPalette].
final paletteNotifier = ValueNotifier<ToolboxPalette>(lavenderHaze);
ToolboxPalette get palette => paletteNotifier.value;

ToolboxPalette paletteById(String? id) =>
    toolboxPalettes.firstWhere((p) => p.id == id, orElse: () => lavenderHaze);

/// Switches the whole suite to [next] and repaints every screen, including
/// the ones underneath the current one.
void setPalette(ToolboxPalette next) {
  if (next == paletteNotifier.value) return;
  paletteNotifier.value = next;
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
}

Color get paper => palette.paper;
Color get card => palette.card;
Color get sand => palette.sand;
Color get sandDeep => palette.sandDeep;
Color get line => palette.line;
Color get ink => palette.ink;

/// The primary colour. Named for Desert Rose, where it began.
Color get burgundy => palette.primary;
Color get muted => palette.muted;
Color get faint => palette.faint;
Color get accent => palette.accent;
Color get rose => palette.rose;
Color get roseWash => palette.roseWash;
Color get danger => palette.danger;
Color get onPrimary => palette.onPrimary;

/// Text on a light tag colour, whatever the theme.
Color get inkOnLight => palette.dark ? const Color(0xff1c1820) : palette.ink;

/// Each app's own colour, used for its icon and tinted surfaces.
Color get kronoblokColor => palette.accent;
Color get tasksColor => palette.primary;
Color get mochaColor => palette.third;
Color get daymarkColor => Color.lerp(palette.accent, palette.primary, .5)!;
Color get tallyColor => Color.lerp(palette.third, palette.primary, .45)!;
Color get meigenColor => Color.lerp(palette.accent, palette.danger, .4)!;

/// Soft shadow for cards, tinted with the primary colour so it reads warm.
List<BoxShadow> get cardShadow => [
  BoxShadow(
    color: (palette.dark ? Colors.black : palette.primary).withValues(
      alpha: palette.dark ? .3 : .047,
    ),
    blurRadius: 24,
    offset: const Offset(0, 8),
  ),
  BoxShadow(
    color: (palette.dark ? Colors.black : palette.primary).withValues(
      alpha: palette.dark ? .2 : .031,
    ),
    blurRadius: 3,
    offset: const Offset(0, 1),
  ),
];

const fontFamily = 'Nunito';

/// The one look shared by every app in the suite.
ThemeData toolboxTheme({Color? primary}) {
  primary ??= burgundy;
  final dark = palette.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: primary,
        brightness: dark ? Brightness.dark : Brightness.light,
        primary: primary,
        secondary: accent,
        surface: paper,
      ).copyWith(
        onPrimary: onPrimary,
        onSurface: ink,
        onSurfaceVariant: muted,
        surfaceTint: Colors.transparent,
        surfaceContainerLowest: card,
        surfaceContainerLow: card,
        surfaceContainer: card,
        surfaceContainerHigh: card,
        surfaceContainerHighest: sand,
        primaryContainer: roseWash,
        onPrimaryContainer: burgundy,
        secondaryContainer: roseWash,
        onSecondaryContainer: burgundy,
        outline: sandDeep,
        outlineVariant: line,
        error: danger,
      );
  OutlineInputBorder field(Color color, [double width = 0]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: width == 0
            ? BorderSide.none
            : BorderSide(color: color, width: width),
      );
  const pill = StadiumBorder();
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: fontFamily,
    fontFamilyFallback: cjkFonts(),
  ).textTheme;
  TextStyle? weight(TextStyle? style, FontWeight w, {double? spacing}) =>
      style?.copyWith(
        fontWeight: w,
        color: ink,
        letterSpacing: spacing ?? style.letterSpacing,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: paper,
    fontFamily: fontFamily,
    fontFamilyFallback: cjkFonts(),
    splashFactory: InkSparkle.splashFactory,
    textTheme: base.copyWith(
      displaySmall: weight(base.displaySmall, FontWeight.w800, spacing: -1),
      headlineMedium: weight(
        base.headlineMedium,
        FontWeight.w800,
        spacing: -0.6,
      ),
      headlineSmall: weight(base.headlineSmall, FontWeight.w800, spacing: -0.4),
      titleLarge: weight(base.titleLarge, FontWeight.w800, spacing: -0.3),
      titleMedium: weight(base.titleMedium, FontWeight.w700),
      titleSmall: weight(base.titleSmall, FontWeight.w700),
      bodyLarge: weight(base.bodyLarge, FontWeight.w500),
      bodyMedium: weight(base.bodyMedium, FontWeight.w500),
      bodySmall: base.bodySmall?.copyWith(
        fontWeight: FontWeight.w500,
        color: muted,
      ),
      labelLarge: weight(base.labelLarge, FontWeight.w700),
      labelMedium: weight(base.labelMedium, FontWeight.w700),
    ),
    iconTheme: IconThemeData(color: ink),
    dividerColor: line,
    dividerTheme: DividerThemeData(color: line, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 24,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: ink,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: ink,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      modalBackgroundColor: paper,
      dragHandleColor: sandDeep,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: card,
      elevation: 6,
      shadowColor: burgundy.withValues(alpha: .2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(28)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: pill,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: cjkFonts(),
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: pill,
        minimumSize: const Size(0, 44),
        side: BorderSide(color: sandDeep),
        foregroundColor: ink,
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: cjkFonts(),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: pill,
        foregroundColor: burgundy,
        textStyle: TextStyle(
          fontFamily: fontFamily,
          fontFamilyFallback: cjkFonts(),
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: ink),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: burgundy,
      foregroundColor: onPrimary,
      elevation: 3,
      highlightElevation: 5,
      shape: StadiumBorder(),
      extendedTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: sand,
      selectedColor: roseWash,
      labelStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: ink,
      shape: StadiumBorder(),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const CircleBorder(),
      side: BorderSide(color: sandDeep, width: 1.6),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? accent : Colors.transparent,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: burgundy,
      actionTextColor: rose,
      contentTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontFamilyFallback: cjkFonts(),
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: onPrimary,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(10),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: sand,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: sand,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      labelStyle: TextStyle(color: muted, fontWeight: FontWeight.w600),
      floatingLabelStyle: TextStyle(
        color: burgundy,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: TextStyle(color: muted, fontWeight: FontWeight.w500),
      border: field(line),
      enabledBorder: field(line),
      focusedBorder: field(primary, 1.6),
      errorBorder: field(danger, 1.2),
      focusedErrorBorder: field(danger, 1.6),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      todayForegroundColor: WidgetStatePropertyAll(accent),
      todayBorder: BorderSide(color: accent),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}

ThemeData get appTheme => toolboxTheme();

// ── Shared pieces ───────────────────────────────────────────────────────────

/// The Toolbox mark: four pebbles, one in clay.
class ToolboxMark extends StatelessWidget {
  const ToolboxMark({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) {
    final tile = size * 0.42, gap = size * 0.16;
    return SizedBox(
      width: size,
      height: size,
      child: Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              width: tile,
              height: tile,
              decoration: BoxDecoration(
                color: i == 1 ? accent : burgundy,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

/// A round icon button on a sand pebble: the header's buttons.
class PebbleButton extends StatelessWidget {
  const PebbleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// A burgundy pebble for the screen's main action.
  final bool filled;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: filled ? burgundy : sand,
        foregroundColor: filled ? onPrimary : ink,
        disabledBackgroundColor: sand.withValues(alpha: .6),
        fixedSize: const Size(42, 42),
        minimumSize: const Size(42, 42),
      ),
      icon: Icon(icon, size: 21),
    ),
  );
}

/// The way back to the Home screen. Every app puts it in the same place: the
/// top-right corner.
class HomeButton extends StatelessWidget {
  const HomeButton({super.key, required this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => PebbleButton(
    tooltip: tr.homeHome,
    onPressed: onPressed,
    icon: Icons.home_rounded,
  );
}

/// Every screen's top bar: an optional leading control, the title, then the
/// screen's actions, with Home always last on the right.
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    this.onHome,
    this.fitTitle = false,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 16, 8),
  });
  final String title;

  /// Shrinks a short title on a narrow phone rather than cutting it off.
  final bool fitTitle;
  final Widget? leading;
  final List<Widget> actions;
  final VoidCallback? onHome;
  final EdgeInsets padding;

  Widget _title() => Text(
    title,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.7,
      color: ink,
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Row(
      children: [
        if (leading != null) ...[leading!, const SizedBox(width: 10)],
        Expanded(
          child: fitTitle
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: _title(),
                )
              : _title(),
        ),
        ...actions,
        if (onHome != null) HomeButton(onPressed: onHome),
      ],
    ),
  );
}

/// A row of pill tabs on a sand track: large, and clear about which is on.
class PillTabs extends StatelessWidget {
  const PillTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.height = 48,
    this.fontSize = 15,
  });
  final double fontSize;
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final double height;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: sand,
      borderRadius: BorderRadius.circular(height / 2),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? card : Colors.transparent,
                    borderRadius: BorderRadius.circular(height / 2 - 4),
                    boxShadow: i == selected ? cardShadow : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: fontSize,
                        color: i == selected ? burgundy : muted,
                        fontWeight: i == selected
                            ? FontWeight.w800
                            : FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A white card with soft rounded corners and a warm shadow.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.radius = 22,
    this.padding = const EdgeInsets.all(16),
    this.shadow = true,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final EdgeInsets padding;
  final bool shadow;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow ? cardShadow : null,
    ),
    child: Material(
      color: color ?? card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// A small heading above a group of items.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing, this.padding});
  final String text;
  final String? trailing;
  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => Padding(
    padding: padding ?? const EdgeInsets.fromLTRB(4, 22, 4, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: ink,
            ),
          ),
        ),
        if (trailing != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: ShapeDecoration(color: sand, shape: StadiumBorder()),
            child: Text(
              trailing!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: muted,
              ),
            ),
          ),
      ],
    ),
  );
}

/// How long a message at the bottom that says what was done stays up.
const noticeTime = Duration(seconds: 2);

/// A search box with a clear button that appears once something is typed.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: text,
    textInputAction: TextInputAction.search,
    onChanged: (value) {
      setState(() {});
      widget.onChanged(value);
    },
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    decoration: InputDecoration(
      hintText: widget.hint,
      prefixIcon: Icon(Icons.search_rounded, size: 21, color: muted),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        borderSide: BorderSide.none,
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        borderSide: BorderSide(color: rose, width: 1.6),
      ),
      suffixIcon: text.text.isEmpty
          ? null
          : IconButton(
              tooltip: tr.sharedClearSearch,
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () {
                text.clear();
                setState(() {});
                widget.onChanged('');
              },
            ),
    ),
  );
}

/// A centred message for a screen or list with nothing in it yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: roseWash, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: accent),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          if (detail != null) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.45, color: muted),
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

/// An inline error with an optional way out, used instead of bare red text.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 10),
    padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
    decoration: BoxDecoration(
      color: const Color(0xfffbeceb),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Icon(Icons.error_outline_rounded, size: 19, color: danger),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              message,
              style: TextStyle(fontSize: 13, height: 1.35, color: ink),
            ),
          ),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel ?? tr.sharedRetry),
          ),
      ],
    ),
  );
}

/// The height of a row of filter chips: enough for large text too.
double chipRowHeight(BuildContext context) =>
    max(40, MediaQuery.textScalerOf(context).scale(13.5) * 1.4 + 18);

/// A switch with its label: a tap anywhere on the row turns it on or off, and
/// a screen reader takes the two as one control.
class SwitchRow extends StatelessWidget {
  const SwitchRow({super.key, required this.onTap, required this.child});
  final VoidCallback? onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: child,
    ),
  );
}
