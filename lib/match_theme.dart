import 'package:flutter/material.dart';

/// MatchU palettes and semantic colors. Pastels are surfaces, never white-text fills.
abstract final class MatchColors {
  static const selected = Color(0xFF78356F);
  static const onSelected = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF3E243C);
  static const darkText = Color(0xFFFCECF8);
  static const lilac = Color(0xFFE8DAF5), pink = Color(0xFFF5DCE9);
  static const vividLilac = Color(0xFFC99BE0), vividPink = Color(0xFFF095BE);
  static const vividFuchsia = Color(0xFFE987BC), warmGlow = Color(0xFFF2B477);
  static const white = Color(0xFFFFFFFF),
      purple = Color(0xFFA13BAA),
      rose = Color(0xFFC33278);
  static const night = Color(0xFF181024),
      nightSurface = Color(0xFF251B36),
      nightCard = Color(0xFF38214F);
  static const plum = Color(0xFF78265C),
      nightPurple = Color(0xFF963AB5),
      nightRose = Color(0xFFC52C79),
      luminous = Color(0xFFF68CC3);
  static const success = Color(0xFF238653),
      warning = Color(0xFF9A6200),
      alert = Color(0xFFB3264D);
  static List<Color> actions(bool dark) =>
      dark ? [nightPurple, nightRose] : [selected, purple, rose];
  static List<Color> background(bool dark, {bool vivid = false}) => dark
      ? [
          Color.lerp(night, nightCard, vivid ? .6 : .32)!,
          night,
          Color.lerp(night, plum, .18)!,
        ]
      : vivid
      ? [
          vividPink,
          vividFuchsia,
          vividLilac,
          warmGlow,
        ]
      : [
          Color.lerp(white, lilac, .72)!,
          Color.lerp(white, pink, .34)!,
          Color.lerp(white, pink, .62)!,
        ];
  static Color sessionExit(bool dark) => dark ? nightPurple : plum;

  static Color outgoingMessage(bool dark) =>
      dark ? Color.lerp(nightCard, plum, .45)! : pink;
}

ThemeData matchTheme(bool dark, {bool administration = false}) {
  final ink = dark ? MatchColors.darkText : MatchColors.lightText;
  final surface = dark
      ? MatchColors.nightSurface
      : Color.lerp(MatchColors.white, MatchColors.lilac, .12)!;
  final colors = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? MatchColors.luminous : MatchColors.purple,
    onPrimary: dark ? MatchColors.night : MatchColors.white,
    primaryContainer: MatchColors.selected,
    onPrimaryContainer: MatchColors.onSelected,
    secondary: dark ? MatchColors.nightRose : MatchColors.rose,
    onSecondary: MatchColors.white,
    secondaryContainer: MatchColors.selected,
    onSecondaryContainer: MatchColors.onSelected,
    tertiary: dark ? MatchColors.nightPurple : MatchColors.plum,
    onTertiary: MatchColors.white,
    tertiaryContainer: MatchColors.selected,
    onTertiaryContainer: MatchColors.onSelected,
    error: dark ? MatchColors.luminous : MatchColors.rose,
    onError: dark ? MatchColors.night : MatchColors.white,
    errorContainer: dark ? MatchColors.nightCard : MatchColors.pink,
    onErrorContainer: ink,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: ink,
    surfaceContainerLowest: dark ? MatchColors.night : MatchColors.white,
    surfaceContainerLow: dark
        ? MatchColors.nightSurface
        : Color.lerp(MatchColors.white, MatchColors.lilac, .34),
    surfaceContainer: dark ? MatchColors.nightCard : MatchColors.pink,
    surfaceContainerHigh: dark ? MatchColors.nightCard : MatchColors.lilac,
    surfaceContainerHighest: dark ? MatchColors.nightCard : MatchColors.lilac,
    surfaceDim: dark ? MatchColors.night : MatchColors.pink,
    surfaceBright: surface,
    outline: dark ? MatchColors.luminous : MatchColors.selected,
    outlineVariant: ink.withValues(alpha: .22),
    surfaceTint: Colors.transparent,
    inverseSurface: dark ? MatchColors.white : MatchColors.lightText,
    onInverseSurface: dark ? MatchColors.lightText : MatchColors.white,
    inversePrimary: dark ? MatchColors.selected : MatchColors.luminous,
    primaryFixed: MatchColors.lilac,
    primaryFixedDim: MatchColors.pink,
    onPrimaryFixed: MatchColors.lightText,
    onPrimaryFixedVariant: MatchColors.lightText,
    secondaryFixed: MatchColors.pink,
    secondaryFixedDim: MatchColors.lilac,
    onSecondaryFixed: MatchColors.lightText,
    onSecondaryFixedVariant: MatchColors.lightText,
    tertiaryFixed: MatchColors.pink,
    tertiaryFixedDim: MatchColors.lilac,
    onTertiaryFixed: MatchColors.lightText,
    onTertiaryFixedVariant: MatchColors.lightText,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  final titles = text.copyWith(
    headlineLarge: text.headlineLarge?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: -1,
      height: 1.12,
    ),
    headlineSmall: text.headlineSmall?.copyWith(
      fontWeight: FontWeight.w700,
      letterSpacing: -.4,
    ),
    titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    bodyMedium: text.bodyMedium?.copyWith(height: 1.42),
    labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );
  final fieldRadius = BorderRadius.circular(13);
  final fieldOutline = Color.lerp(surface, colors.outline, .75)!;
  Color selectedInk(Set<WidgetState> s) => s.contains(WidgetState.disabled)
      ? ink
      : s.contains(WidgetState.selected)
      ? MatchColors.onSelected
      : ink;
  Color selectedFill(Set<WidgetState> s) => s.contains(WidgetState.disabled)
      ? colors.surfaceContainerHighest
      : s.contains(WidgetState.selected)
      ? MatchColors.selected
      : surface;
  final selectedStyle = ButtonStyle(
    foregroundColor: WidgetStateProperty.resolveWith(selectedInk),
    backgroundColor: WidgetStateProperty.resolveWith(selectedFill),
    iconColor: WidgetStateProperty.resolveWith(selectedInk),
  );
  final filledStyle = FilledButton.styleFrom(
    backgroundColor: MatchColors.selected,
    foregroundColor: MatchColors.onSelected,
    disabledBackgroundColor: colors.surfaceContainerHighest,
    disabledForegroundColor: ink,
    minimumSize: const Size(44, 44),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );
  final outlineStyle = OutlinedButton.styleFrom(
    foregroundColor: ink,
    backgroundColor: surface,
    disabledForegroundColor: ink,
    minimumSize: const Size(44, 44),
    side: BorderSide(color: fieldOutline),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );
  return base.copyWith(
    textTheme: titles,
    primaryTextTheme: base.primaryTextTheme.apply(
      bodyColor: MatchColors.onSelected,
      displayColor: MatchColors.onSelected,
    ),
    scaffoldBackgroundColor: dark
        ? MatchColors.night
        : colors.surfaceContainerLow,
    iconTheme: IconThemeData(color: ink),
    disabledColor: ink,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      labelStyle: TextStyle(color: ink),
      floatingLabelStyle: TextStyle(color: ink),
      hintStyle: TextStyle(color: ink),
      helperStyle: TextStyle(color: ink),
      errorStyle: TextStyle(color: colors.error),
      prefixIconColor: ink,
      suffixIconColor: ink,
      contentPadding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: administration ? 12 : 15,
      ),
      border: OutlineInputBorder(borderRadius: fieldRadius),
      enabledBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: fieldOutline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: filledStyle),
    elevatedButtonTheme: ElevatedButtonThemeData(style: filledStyle),
    outlinedButtonTheme: OutlinedButtonThemeData(style: outlineStyle),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ink,
        disabledForegroundColor: ink,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? MatchColors.onSelected : null,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? MatchColors.selected : null,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: selectedStyle),
    chipTheme: ChipThemeData(
      backgroundColor: colors.surfaceContainerHighest,
      disabledColor: colors.surfaceContainerHighest,
      selectedColor: MatchColors.selected,
      secondarySelectedColor: MatchColors.selected,
      labelStyle: TextStyle(color: WidgetStateColor.resolveWith(selectedInk)),
      secondaryLabelStyle: TextStyle(
        color: WidgetStateColor.resolveWith(selectedInk),
      ),
      checkmarkColor: MatchColors.onSelected,
      deleteIconColor: WidgetStateColor.resolveWith(selectedInk),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      backgroundColor: surface,
      indicatorColor: MatchColors.selected,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: selectedInk(s)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          color: ink,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w400,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: MatchColors.selected,
      selectedIconTheme: const IconThemeData(color: MatchColors.onSelected),
      unselectedIconTheme: IconThemeData(color: ink),
      selectedLabelTextStyle: TextStyle(color: ink),
      unselectedLabelTextStyle: TextStyle(color: ink),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: MatchColors.onSelected,
      unselectedLabelColor: ink,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        color: MatchColors.selected,
        borderRadius: BorderRadius.circular(16),
      ),
    ),
    listTileTheme: ListTileThemeData(
      textColor: ink,
      iconColor: ink,
      selectedColor: MatchColors.onSelected,
      selectedTileColor: MatchColors.selected,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      textStyle: titles.bodyMedium,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(style: selectedStyle),
    dropdownMenuTheme: DropdownMenuThemeData(
      textStyle: TextStyle(color: ink),
      menuStyle: MenuStyle(backgroundColor: WidgetStatePropertyAll(surface)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: titles.titleLarge,
      contentTextStyle: titles.bodyMedium,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? MatchColors.night : MatchColors.lilac,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: titles.titleLarge,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: MatchColors.selected,
      contentTextStyle: TextStyle(color: MatchColors.onSelected),
      actionTextColor: MatchColors.onSelected,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: MatchColors.selected,
        borderRadius: BorderRadius.circular(8),
      ),
      textStyle: const TextStyle(color: MatchColors.onSelected),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? MatchColors.selected : surface,
      ),
      checkColor: const WidgetStatePropertyAll(MatchColors.onSelected),
    ),
    radioTheme: const RadioThemeData(
      fillColor: WidgetStatePropertyAll(MatchColors.selected),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MatchColors.selected
            : colors.surfaceContainerHighest,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? MatchColors.onSelected : ink,
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.primary,
      selectionColor: dark ? MatchColors.selected : MatchColors.lilac,
      selectionHandleColor: colors.primary,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: MatchColors.selected,
      headerForegroundColor: MatchColors.onSelected,
      weekdayStyle: TextStyle(color: ink),
      dayForegroundColor: WidgetStateProperty.resolveWith(selectedInk),
      dayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MatchColors.selected
            : Colors.transparent,
      ),
      yearForegroundColor: WidgetStateProperty.resolveWith(selectedInk),
      yearBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MatchColors.selected
            : Colors.transparent,
      ),
      todayForegroundColor: WidgetStateProperty.resolveWith(selectedInk),
      todayBackgroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? MatchColors.selected
            : Colors.transparent,
      ),
      rangeSelectionBackgroundColor: colors.surfaceContainerHighest,
    ),
  );
}
