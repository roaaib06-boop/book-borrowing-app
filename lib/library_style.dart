import 'package:flutter/material.dart';

const paper = Color(0xfffcf7ef);
const parchment = Color(0xfff1e5d5);
const olive = Color(0xff3f4c32);
const ink = Color(0xff342b22);
const brass = Color(0xff946638);
const binding = Color(0xffe3d4c0);

TextStyle editorial(double size) => TextStyle(
  fontFamily: 'Lora',
  fontFamilyFallback: const ['Amiri'],
  fontSize: size,
  height: 1.3,
  color: ink,
  fontWeight: FontWeight.w500,
);

final libraryTheme = ThemeData(
  fontFamily: 'Tajawal',
  colorScheme: ColorScheme.fromSeed(
    seedColor: olive,
    primary: olive,
    onPrimary: Colors.white,
    primaryContainer: parchment,
    onPrimaryContainer: ink,
    secondary: brass,
    secondaryContainer: parchment,
    onSecondaryContainer: olive,
    surface: paper,
    onSurface: ink,
    surfaceContainerLow: const Color(0xfff7efdf),
    surfaceContainerHighest: parchment,
    outlineVariant: binding,
  ),
  scaffoldBackgroundColor: paper,
  textTheme: TextTheme(
    headlineSmall: editorial(26),
    titleLarge: editorial(22),
    titleMedium: editorial(18),
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: paper,
    foregroundColor: olive,
    scrolledUnderElevation: 0,
    titleTextStyle: editorial(22),
  ),
  iconTheme: const IconThemeData(color: olive),
  cardTheme: CardThemeData(
    color: const Color(0xfffffcf7),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: binding),
    ),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: olive,
    foregroundColor: Colors.white,
    elevation: 2,
    shape: StadiumBorder(),
  ),
  searchBarTheme: const SearchBarThemeData(
    backgroundColor: WidgetStatePropertyAll(parchment),
    elevation: WidgetStatePropertyAll(0),
    constraints: BoxConstraints(minHeight: 48),
  ),
  chipTheme: const ChipThemeData(
    backgroundColor: paper,
    selectedColor: parchment,
    side: BorderSide(color: binding),
    shape: StadiumBorder(),
    checkmarkColor: olive,
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: const Color(0xfffffcf8),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: binding),
      borderRadius: BorderRadius.circular(14),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: olive, width: 1.5),
      borderRadius: BorderRadius.circular(14),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 50),
      textStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
  ),
  dividerTheme: const DividerThemeData(color: binding),
);

class LibraryBanner extends StatelessWidget {
  const LibraryBanner(this.title, {super.key, this.large = false});
  final String title;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(
            child: Transform.flip(
              flipX: !rtl,
              child: Image.asset('assets/library.png', fit: BoxFit.cover),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: const [
                    Color(0xfff6e9d6),
                    Color(0xe6f6e9d6),
                    Color(0x00f6e9d6),
                  ],
                  stops: const [0, .32, .65],
                ),
              ),
            ),
          ),
          Container(
            alignment: AlignmentDirectional.centerStart,
            constraints: BoxConstraints(minHeight: large ? 204 : 128),
            padding: const EdgeInsets.all(16),
            child: FractionallySizedBox(
              widthFactor: .52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_stories_outlined,
                    color: olive,
                    size: 24,
                  ),
                  const SizedBox(height: 6),
                  Text(title, style: editorial(large ? 26 : 22)),
                  const SizedBox(height: 10),
                  const SizedBox(
                    width: 40,
                    child: Divider(color: brass, thickness: 1.5, height: 2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Four original decorative bindings on a single sheet. Titles come from the catalog.
// [F2] تصميم غلاف الكتاب
class BookCover extends StatelessWidget {
  const BookCover(this.id, {super.key, required this.width});
  final int id;
  final double width;
  @override
  Widget build(BuildContext context) {
    final index = id % 4;
    return Container(
      width: width,
      height: width * 1.48,
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x402d2012),
            blurRadius: 9,
            offset: Offset(2, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            OverflowBox(
              maxWidth: width * 2.08,
              maxHeight: width * 1.48 * 2.08,
              alignment: Alignment(
                index.isEven ? -0.96 : 0.96,
                index < 2 ? -0.96 : 0.96,
              ),
              child: Image.asset(
                'assets/bindings.png',
                width: width * 2.08,
                height: width * 1.48 * 2.08,
                fit: BoxFit.fill,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black26,
                    Colors.white24,
                    Colors.black12,
                    Colors.transparent,
                  ],
                  stops: [0, .032, .053, .1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
