import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

Future<void> showAbout(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (context, scroll) => _About(scroll: scroll),
    ),
  );
}

// From the 2023 app's Documentation tab.
const _sources = [
  ('Source code on GitHub', 'https://github.com/Kotenpan94/quiz-app'),
  (
    'Using SharedPreferences in Flutter',
    'https://medium.flutterdevs.com/using-sharedpreferences-in-flutter-251755f07127',
  ),
  (
    'How to read/write text, JSON, and image files in Flutter (video)',
    'https://www.youtube.com/watch?v=oZNvRd96iIs',
  ),
  ('IGME 340 Week 9B lecture', 'https://www.youtube.com/watch?v=j457fm7pYLQ'),
  ('IGME 340 Week 11B lecture', 'https://www.youtube.com/watch?v=BpndPTnhiDQ'),
  (
    'Flutter quiz game tutorial (playlist)',
    'https://www.youtube.com/watch?v=PIN32X8gPQU&list=PLowRfKz1qoIII96X_sz7KyXoD9tgnDIyv',
  ),
  (
    'Flutter complete quiz tutorial',
    'https://www.youtube.com/watch?v=tlFTC5Vznb8',
  ),
  (
    'Stack Overflow: writing to a local JSON file',
    'https://stackoverflow.com/questions/51807228/writing-to-a-local-json-file-dart-flutter',
  ),
];

class _About extends StatelessWidget {
  const _About({required this.scroll});
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    const p = TextStyle(color: Night.muted, height: 1.55, fontSize: 15);
    const h = TextStyle(
      fontFamily: Night.display,
      fontVariations: Night.bold,
      fontSize: 18,
    );
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      children: [
        Text('ABOUT', style: Night.eyebrow()),
        const SizedBox(height: 6),
        const Text(
          'Quiz Time!',
          style: TextStyle(
            fontFamily: Night.display,
            fontVariations: Night.bold,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 4),
        const Text('By Gabe Goldsteen', style: TextStyle(color: Night.text)),
        const SizedBox(height: 16),
        const Text(
          'A trivia game that doubles as a study tool. Answer multiple-choice '
          'questions, see the right answer when you miss, and write your own '
          'questions to study from. Your questions and scores stay on this device.',
          style: p,
        ),
        const SizedBox(height: 8),
        const Text(
          'Built with Flutter · IGME 340 at RIT, spring 2023, remade in 2026',
          style: TextStyle(color: Night.muted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        const Text('How it started', style: h),
        const SizedBox(height: 8),
        const Text(
          'I built this in Flutter for IGME 340 at RIT in spring 2023. The first '
          'pitch was two quizzes, trivia and math, each with a timer. After the '
          'prototype feedback I turned it into more of a study tool, with a '
          'Create tab for writing your own questions.',
          style: p,
        ),
        const SizedBox(height: 8),
        const Text(
          'Saving those questions back to a JSON file beat me at the time, so '
          'I turned it in with the Create tab unfinished, with my professor\'s '
          'OK. In 2026 I came back to finish it: questions now save, the bugs '
          'are fixed, and it runs on the web in my portfolio\'s style.',
          style: p,
        ),
        const SizedBox(height: 24),
        const Text('Original sketch', style: h),
        const SizedBox(height: 8),
        const Text(
          'From my 2023 proposal: a menu to choose a quiz, a trivia screen with '
          'A to D answers, and a math screen with a number pad.',
          style: p,
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/sketch.jpg',
            fit: BoxFit.cover,
            semanticLabel: 'Pencil sketch of the quiz app screens',
          ),
        ),
        const SizedBox(height: 24),
        const Text('Sources', style: h),
        const SizedBox(height: 4),
        for (final (label, url) in _sources)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Night.sky,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 40),
                alignment: Alignment.centerLeft,
              ),
              onPressed: () => launchUrl(Uri.parse(url)),
              child: Text(label, textAlign: TextAlign.left),
            ),
          ),
      ],
    );
  }
}
