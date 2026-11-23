import 'package:flutter/material.dart';

/// MatchU palettes and semantic colors. Pastels are surfaces, never white-text fills.
abstract final class MatchColors {
  static const selected = Color(0xFF78356F);
  static const onSelected = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF3E243C);
  static const darkText = Color(0xFFFCECF8);
  static const lilac = Color(0xFFE8DAF5),
      pink = Color(0xFFF5DCE9),
      peach = Color(0xFFFFDED1);
  static const white = Color(0xFFFFFFFF),
      purple = Color(0xFFA13BAA),
      rose = Color(0xFFC33278),
      coral = Color(0xFFB94E40);
  static const night = Color(0xFF181024),
      nightSurface = Color(0xFF251B36),
      nightCard = Color(0xFF38214F);
  static const plum = Color(0xFF78265C),
      nightPurple = Color(0xFF963AB5),
      nightRose = Color(0xFFC52C79),
      luminous = Color(0xFFF68CC3);
  static List<Color> actions(bool dark) =>
      dark ? [nightPurple, nightRose] : [purple, rose, coral];
  static List<Color> background(bool dark, {bool vivid = false}) => dark
      ? [night, night]
      : vivid
      ? [
          Color.alphaBlend(purple.withValues(alpha: .20), lilac),
          Color.alphaBlend(rose.withValues(alpha: .18), pink),
          peach,
        ]
      : [lilac, pink, peach];
  static List<Color> hero(bool dark) =>
      dark ? [nightCard, plum] : [lilac, pink, peach];
}

ThemeData matchTheme(bool dark, {bool administration = false}) {
  final ink = dark ? MatchColors.darkText : MatchColors.lightText;
  final surface = dark ? MatchColors.nightSurface : MatchColors.white;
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
    tertiary: dark
        ? MatchColors.nightPurple
        : administration
        ? MatchColors.selected
        : MatchColors.coral,
    onTertiary: MatchColors.white,
    tertiaryContainer: MatchColors.selected,
    onTertiaryContainer: MatchColors.onSelected,
    error: dark
        ? MatchColors.luminous
        : administration
        ? MatchColors.rose
        : MatchColors.coral,
    onError: dark ? MatchColors.night : MatchColors.white,
    errorContainer: dark
        ? MatchColors.nightCard
        : administration
        ? MatchColors.pink
        : MatchColors.peach,
    onErrorContainer: ink,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: ink,
    surfaceContainerLowest: dark ? MatchColors.night : MatchColors.white,
    surfaceContainerLow: surface,
    surfaceContainer: dark ? MatchColors.nightCard : MatchColors.pink,
    surfaceContainerHigh: dark ? MatchColors.nightCard : MatchColors.lilac,
    surfaceContainerHighest: dark ? MatchColors.nightCard : MatchColors.lilac,
    surfaceDim: dark ? MatchColors.night : MatchColors.pink,
    surfaceBright: surface,
    outline: ink,
    outlineVariant: ink.withValues(alpha: .35),
    surfaceTint: Colors.transparent,
    inverseSurface: dark ? MatchColors.white : MatchColors.lightText,
    onInverseSurface: dark ? MatchColors.lightText : MatchColors.white,
    inversePrimary: dark ? MatchColors.selected : MatchColors.luminous,
    primaryFixed: MatchColors.lilac,
    primaryFixedDim: MatchColors.pink,
    onPrimaryFixed: MatchColors.lightText,
    onPrimaryFixedVariant: MatchColors.lightText,
    secondaryFixed: MatchColors.pink,
    secondaryFixedDim: administration ? MatchColors.lilac : MatchColors.peach,
    onSecondaryFixed: MatchColors.lightText,
    onSecondaryFixedVariant: MatchColors.lightText,
    tertiaryFixed: administration ? MatchColors.pink : MatchColors.peach,
    tertiaryFixedDim: MatchColors.lilac,
    onTertiaryFixed: MatchColors.lightText,
    onTertiaryFixedVariant: MatchColors.lightText,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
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
    minimumSize: const Size(44, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  );
  final outlineStyle = OutlinedButton.styleFrom(
    foregroundColor: ink,
    backgroundColor: surface,
    disabledForegroundColor: ink,
    minimumSize: const Size(44, 48),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    primaryTextTheme: base.primaryTextTheme.apply(
      bodyColor: MatchColors.onSelected,
      displayColor: MatchColors.onSelected,
    ),
    scaffoldBackgroundColor: dark ? MatchColors.night : MatchColors.pink,
    iconTheme: IconThemeData(color: ink),
    disabledColor: ink,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      labelStyle: TextStyle(color: ink),
      floatingLabelStyle: TextStyle(color: ink),
      hintStyle: TextStyle(color: ink),
      helperStyle: TextStyle(color: ink),
      errorStyle: TextStyle(color: ink),
      prefixIconColor: ink,
      suffixIconColor: ink,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: ink.withValues(alpha: .35)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: MatchColors.selected, width: 2),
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
      textStyle: TextStyle(color: ink),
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
      titleTextStyle: base.textTheme.titleLarge?.copyWith(color: ink),
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(color: ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? MatchColors.night : MatchColors.lilac,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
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
