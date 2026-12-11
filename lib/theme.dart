import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// Night-sky palette shared with Gabe's portfolio site.
class Night {
  static const bg = Color(0xFF121019);
  static const surface = Color(0xFF1B1826);
  static const surface2 = Color(0xFF242034);
  static const line = Color(0xFF2F2A43);
  static const text = Color(0xFFEBE7F5);
  static const muted = Color(0xFFA9A2BF);
  static const accent = Color(0xFFB7A2FF);
  static const accentInk = Color(0xFF15101F);
  static const sky = Color(0xFF8CCBF5);
  static const good = Color(0xFF7EE0A8);
  static const bad = Color(0xFFFF8A9A);

  static const display = 'LibreBaskerville';
  static const body = 'Inter';
  static const pixel = 'Silkscreen';

  static const bold = [FontVariation('wght', 700)];
  static const semibold = [FontVariation('wght', 600)];

  static TextStyle eyebrow([Color color = accent]) => TextStyle(
    fontFamily: pixel,
    fontSize: 12,
    letterSpacing: 1,
    color: color,
  );

  static ThemeData theme() {
    final scheme = const ColorScheme.dark(
      primary: accent,
      onPrimary: accentInk,
      secondary: sky,
      surface: surface,
      onSurface: text,
      outline: line,
      outlineVariant: line,
    );
    final base = ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: body,
      splashFactory: InkSparkle.splashFactory,
      // Web defaults to compact density on desktop; keep phone-sized targets.
      visualDensity: VisualDensity.standard,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      dividerColor: line,
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: surface2,
        contentTextStyle: TextStyle(color: text, fontFamily: body),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        showDragHandle: true,
        dragHandleColor: line,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: const TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accent, width: 1.5),
        ),
      ),
    );
  }
}

/// A quiet field of stars painted behind the app.
class Starfield extends StatelessWidget {
  const Starfield({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
    child: CustomPaint(painter: _StarPainter(), size: Size.infinite),
  );
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // A soft violet glow near the top, like the portfolio's hero.
    final glow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              Night.accent.withValues(alpha: 0.10),
              Night.bg.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.8, 0),
              radius: size.width,
            ),
          );
    canvas.drawRect(Offset.zero & size, glow);

    final rng = Random(3403); // fixed seed: same sky every time
    final p = Paint();
    final count = (size.width * size.height / 3500).clamp(40, 400).toInt();
    for (var i = 0; i < count; i++) {
      final o = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      final r = rng.nextDouble() < 0.08 ? 1.4 : 0.7;
      p.color = (rng.nextDouble() < 0.2 ? Night.sky : Night.text).withValues(
        alpha: 0.15 + rng.nextDouble() * 0.45,
      );
      canvas.drawCircle(o, r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
