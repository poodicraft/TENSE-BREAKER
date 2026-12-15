# TENSE BREAKER

*A Grammar Adventure Through Time* — a 2D pixel-art platformer for 8th graders that
teaches **Present Simple, Present Progressive, Past Simple and Future Simple**.

PARADOX, the Tense Breaker, has shattered the Timeline. Play as Tempo, the last Time
Keeper, and travel through four worlds — answering grammar challenges to open gates,
build bridges, defeat guardians and break the bosses' power.

## Play on Windows

**Website:** https://tense-breaker.vercel.app

1. Download **TenseBreaker-Setup.exe** from the website (also in `release/`).
2. Run it and click *Next* and *Install*. No admin rights needed; it adds a desktop
   and Start menu shortcut and can be removed from *Settings > Apps*.

No installer wanted? Unzip `release/TenseBreaker-Windows.zip` anywhere and run
**TenseBreaker.exe**.

Progress is saved automatically (in `%APPDATA%\Godot\app_userdata\Tense Breaker`).

## Play in the browser

Open **https://tense-breaker.vercel.app/play/** and click *PLAY*. It is the same game
(same engine, same files) built for the web: press **F11** or the *FULLSCREEN* button
for fullscreen. In Chrome and Edge, Esc stays the pause key (hold Esc to leave
fullscreen); in Firefox and Safari, Esc leaves fullscreen and pauses the game. Progress
is saved in the browser. It needs a recent Chrome, Edge, Firefox or Safari.

**Phones and tablets:** turn the device sideways and tap *PLAY* (Android goes
fullscreen and locks landscape by itself). Buttons on the screen appear as soon as the
screen is touched: the arrows on the left move (slide your thumb between them; the
down arrow + JUMP drops through thin platforms), **JUMP** and **USE** sit on the right
and **II** at the top pauses. Answers, chat replies and hints are tapped. Pressing a
key on a keyboard hides the buttons again.

The page must be served with the
`Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`
headers (set in `website/vercel.json`).

## Controls

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Move | A / D or Left / Right | D-pad / left stick |
| Jump (hold for higher) | Space, W, Up, Z or K | A |
| Drop through a platform | Down + Jump | |
| Interact (gates, switches, chests) | E, F or Enter | X / Y |
| Answer a question | 1 – 4 or mouse | |
| Use a hint token | H | |
| Pause | Esc or P | Start |

## What's in the game

- **4 worlds + a final stage**, 13 stages in total, each world with its own look,
  music, enemies and level design:
  - The Daily World (Present Simple) — streets, parks and school
  - The Now Zone (Present Progressive) — a neon city that is happening *right now*
  - The Lost Kingdom (Past Simple) — ruined castles and dark caves
  - Tomorrow's World (Future Simple) — space stations with low gravity
  - The Timeline Core — the final battle against PARADOX, using all four tenses
- **208 questions** (52 per tense, three difficulty levels): multiple choice, complete
  the sentence, verb forms, fix the mistake, negatives and questions, plus real
  **Wh- and Yes / No questions** (fill the gap in the question or its short answer,
  pick the question that fits an answer, put the words in order). Order and answer
  positions are randomised, repeats are avoided, and every wrong answer explains the
  rule.
- **Tempo's House and the TimeTalk group chat** (new in 1.2): in every world, after
  the second stage, Tempo goes home, walks to the computer and opens TimeTalk, a group
  chat with friends Mia, Leo, Zoe and Max. They chat about weekends, games, a school
  trip, a party and a grammar test, and you choose how to reply: three options, only
  one uses the tense correctly. Wrong replies get a private tip from GrammarBot. The
  final chat mixes all four tenses. Chats can be replayed from the house on the map.
- **Grammar is the gameplay**: Grammar Gates and timed gates, bridge crystals that
  build platforms, bonus chests, Golden Scroll speed challenges and Grammar Guardians
  that can only be beaten with a correct answer.
- **Five bosses** (Mr. Routine, Glitch the Livestreamer, King Yesterday, Commander Will
  and PARADOX) with health bars and attack patterns. A "How to win" card explains the
  rules first. After every attack the boss rests and a Grammar Crystal appears (with a
  TOUCH! arrow); answer correctly to land a hit and win back a heart, while wrong
  answers make the boss a little faster. Every attack is announced by a warning flash.
- **Progression**: XP and player levels, coins, an upgrade shop (extra hearts, double
  jump, coin magnet, more time, extra lives, hint tokens), seven skins, 3 Time Shards
  hidden in every stage, 25 achievements and autosave.
- Tense Tip cards, a Grammar Guide with rules, examples and common mistakes, settings
  for volume, fullscreen, screen shake and relaxed timers.

## Building from source

The game is made with **Godot 4.5** (GDScript, Compatibility renderer).

```sh
godot --headless --import                              # first time only
godot --headless --export-release "Windows Desktop" build/windows/TenseBreaker.exe
godot --headless --export-release "Web" website/play/index.html   # browser version
```

The browser version uses the Web export templates (threads on) and the page shell in
`web/shell.html` (loader, PLAY button, fullscreen, quit screen).

Installer (needs NSIS) and website:

```sh
cd installer && makensis setup.nsi                     # -> release/TenseBreaker-Setup.exe
godot res://tests/shots_main.tscn -- <out_dir> site     # fresh website screenshots
```

The download site lives in `website/` (static HTML, deployed to Vercel).

Tests and tools:

```sh
godot --headless res://tests/test_main.tscn            # automated test suite
godot --headless --fixed-fps 60 res://tests/bot_main.tscn   # auto-play bot report
python3 tools/gen_levels.py                            # rebuild + validate levels
python3 tools/gen_questions.py                         # rebuild + validate questions
```

All art (`tools/gen_characters.py`, `gen_world.py`, `gen_objects.py`) and audio
(`tools/gen_audio.py`) is generated by the Python scripts in `tools/`.

## Project layout

```
scenes/        entry scenes (main menu, world map, level, shop, ...)
scripts/       autoload/ (Game, Audio, Questions, Transition), level/, entities/,
               bosses/, ui/, screens/
data/          questions.json and the level files
assets/        sprites, tiles, backgrounds, UI, fonts, music and sound effects
tools/         Python generators for art, audio, questions and levels
tests/         automated tests, screenshot tour and auto-play bot
installer/     NSIS script for the Windows setup file
website/       download website (tense-breaker.vercel.app)
release/       ready-to-share setup file and zip
```

## Credits

Fonts: Lexend (The Lexend Project Authors) and Press Start 2P (CodeMan38), both under the
SIL Open Font License 1.1 (see `assets/fonts/`). Made with the Godot Engine (MIT).
