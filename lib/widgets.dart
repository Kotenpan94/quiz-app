import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Pixel eyebrow over a serif title, with optional icon buttons on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actions = const [],
  });

  final String eyebrow, title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(eyebrow, style: Night.eyebrow()),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontFamily: Night.display,
                fontVariations: Night.bold,
                fontSize: 30,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
      ...actions,
    ],
  );
}

/// A rounded card on the night sky.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Night.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Night.line),
    ),
    child: child,
  );
}

final bigButton = FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  textStyle: const TextStyle(
    fontFamily: Night.body,
    fontVariations: Night.semibold,
    fontSize: 16,
  ),
  disabledBackgroundColor: Night.surface2,
  disabledForegroundColor: Night.muted,
);

/// Widest the app's content gets. On a desktop browser the app fills the
/// page and its content sits in a centred column of this width.
const contentWidth = 640.0;

class Centered extends StatelessWidget {
  const Centered({super.key, required this.child, this.fitHeight = false});
  final Widget child;

  /// Take only the child's height, as the bottom bar must.
  final bool fitHeight;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: fitHeight ? 1 : null,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: contentWidth),
      child: child,
    ),
  );
}
