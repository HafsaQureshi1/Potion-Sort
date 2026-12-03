# Potion Sort

A water colour-sort puzzle built with Flutter.
Pour bright liquids between bottles until every colour fills a bottle of its own and gets capped.

<p align="center">
  <img src="screenshots/menu.png" width="260" alt="Potion Sort menu">
  <img src="screenshots/level_1.png" width="260" alt="Level 1: six colours in eight bottles">
  <img src="screenshots/level_60.png" width="260" alt="Level 60: fifteen colours in seventeen cups">
</p>

## What makes it different

- **New glassware every level**: bottles, flasks, beakers, tubes, jars and cups take turns. All the glasses in one level are the same.
- **Pour without waiting**: start a new pour between two other bottles while one is still running.
- **Bright liquids**: high-contrast colours that fill the glass wall to wall, with rising bubbles and a 3D surface, under a night-blue sky.
- **Real pours**: the bottle lifts, tips over the target and pours a stream; a finished colour gets a cap in its own colour.

## Features

- **60 levels**: 6 colours and 8 bottles at level 1, rising to 15 colours with 6 layers each by level 60.
- **Always solvable**: every level is generated ahead of time and solved by a built-in solver before it ships.
- **Undo** without limit, **restart**, and **one extra empty bottle** per level (it costs a star).
- **Stars** by how close you get to the solver's move count.
- **Continue where you left off**: the board is saved after every pour.
- **Sound and haptics**: pours, cork pops, chimes, with an on/off switch.

## How to play

1. Tap a bottle, then tap another to pour.
2. Liquid only pours onto the same colour or into an empty bottle, and as much as fits.
3. A bottle full of one colour gets a cap.
4. Cap every colour to finish the level.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.38 or newer.

```bash
flutter pub get
flutter run
```

## Build an Android APK

```bash
flutter build apk --release
```

The file is written to `build/app/outputs/flutter-apk/app-release.apk`.
It is signed with Flutter's default debug key, which is fine for installing on your own phone.
Publishing to the Play Store needs your own release key.

## Levels

`lib/puzzle.dart` holds the rules, a depth-first solver and the level generator.
`tool/generate_levels.dart` deals several random candidates per level, keeps only the ones the solver can finish, picks the middle one by solver effort, and writes them to `assets/levels.json`:

```bash
dart run tool/generate_levels.dart
```

## Project layout

| Path | What it holds |
|---|---|
| `lib/main.dart` | Theme, vial drawing, pour animation, and the game screen |
| `lib/menu.dart` | Splash screen, menu, level map, and how-to-play sheet |
| `lib/puzzle.dart` | Rules, solver, and level generator (pure Dart) |
| `lib/progress.dart` | Level loading, stars, unlocked levels, and the saved game |
| `lib/sound.dart` | Sound effects and haptics |
| `tool/generate_levels.dart` | Builds and checks `assets/levels.json` |
| `assets/` | Levels, sounds and app icon |
| `test/` | Tests for the rules, levels, saving, and screenshots |

## Built with

Flutter, Dart, `shared_preferences`, `audioplayers`, `google_fonts` (Archivo, Martian Mono), `flutter_launcher_icons`, `flutter_native_splash`.
The app icon and most sound effects were made for this game.
The pour sound is ["Water Glass Pour"](https://budgetpixel.com/sfx/water-glass-pour-10ccbe19) by BudgetPixel AI, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
