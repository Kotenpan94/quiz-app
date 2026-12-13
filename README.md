# Quiz Time!

A trivia game that doubles as a study tool, by Gabe Goldsteen. Pick a deck, answer four-choice questions, see the right answer when you miss, and make your own decks to study from. Built with Flutter.

First made for RIT IGME 340 (spring 2023). Remade in 2026 for my portfolio.

- Live: https://kotenpan94.github.io/quiz-app/
- Case study: https://claude.ai/artifact/TUFobWo6T9AKzLRi2RygnE

![Playing the About Gabe deck, then making a Spanish deck with one question and playing it](media/demo.gif)

## Features
- Decks: Gabe's Trivia (the original 2023 questions), About Gabe, and Math Sprint, which makes 10 new problems every round that get harder as you go.
- Your own decks: create, rename and delete decks; add, edit and delete questions. Everything is saved on your device, and deletes can be undone.
- Answers are shuffled every round. You get one pick per question: the right answer lights up green and a wrong pick red.
- Optional timer: 20 seconds per question, from the original pitch. Running out counts as a miss.
- Results screen with your score, last and best score per deck, and a review of every question you missed.
- Sound effects with a mute button, and an About sheet with the original sketch and sources.
- Night-sky design that matches my portfolio, made for phones first. On desktop the app fills the page in a centred column.

## What changed from the 2023 version
- It could not run on the web: it saved with `dart:io` files and froze on start with `sleep()`. It now saves with shared_preferences, which works on the web and on phones.
- The Create tab never saved. It wrote `toString()` output instead of JSON and deleted the file every time it loaded. Questions now save, and they actually appear in the quiz.
- Tapping the right answer again and again added a point each time. Each question now takes one answer.
- After the last question the quiz silently restarted, and "Score from last session" showed the running score. There is now a results screen with real last and best scores.
- Switching tabs threw away quiz progress, the form validators never ran, and answers were always in the same order.
- Typos in the questions were fixed, and fixed-height text boxes that overflowed on phones were removed.
- Upgraded to Dart 3 and current packages, with real tests instead of the counter template.

## Run it
```sh
flutter pub get
flutter run -d chrome        # or any device
flutter test
flutter build web --no-web-resources-cdn
```
Pushing to `main` builds, tests and deploys the site to GitHub Pages (`.github/workflows/pages.yml`).

## Code
- `lib/quiz_page.dart`: deck picker, questions, timer and results
- `lib/decks_page.dart`, `lib/question_form.dart`: your decks, the deck editor and the question form
- `lib/question_store.dart`: built-in and saved decks, scores and settings (shared_preferences)
- `lib/question.dart`: the `Question` and `Deck` models
- `lib/math.dart`: the Math Sprint question generator
- `lib/about_sheet.dart`: the About sheet
- `lib/theme.dart`, `lib/widgets.dart`: portfolio colours, fonts, the starfield and shared widgets
- `assets/json/decks.json`: the built-in decks
- `web/`: the page around the app (portfolio header and phone frame)

## Credits
Fonts: Inter, Libre Baskerville and Silkscreen, all under the SIL Open Font License (see `assets/fonts/`).
