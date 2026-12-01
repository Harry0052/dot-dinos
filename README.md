# Dot Dinos

**[Play it in your browser](https://harry0052.github.io/dot-dinos/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original join-the-dots game for young children, for phones, built with
**Godot 4.7** and GDScript.

Drag a finger from dot to dot, in number order, and the outline hatches into a
friendly dinosaur. It fills with colour, spins round and dances. Then it
chooses a home in the park: the Sunny Meadow, the Lagoon or Volcano Hill.
There are eight dinosaurs to find, from Pebble (5 dots) to Honk (13 dots).
Each one has a sticker, can be given a name from a safe list, and can move
home.

There is no losing, no timer and no score. A wrong dot never undoes anything:
it gently says which number comes next. Portrait only, and fully offline.
There are no accounts, ads, analytics, purchases, links or chat. The settings
sit behind a grown-ups gate.

| Join the dots | Drag dot to dot | Watch it hatch | Every number in order | Eight to find | A park of your own | Three places | Name them | Stickers |
|---|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_join_the_dots.png) | ![](store/screenshots/02_drag_from_dot_to_dot.png) | ![](store/screenshots/03_watch_it_hatch.png) | ![](store/screenshots/04_every_number_in_order.png) | ![](store/screenshots/05_eight_dinosaurs_to_find.png) | ![](store/screenshots/06_a_park_of_your_own.png) | ![](store/screenshots/07_meadow_lagoon_and_volcano.png) | ![](store/screenshots/08_name_them_move_them.png) | ![](store/screenshots/09_a_sticker_for_each.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the rules:
    - a finger up to 25 px off the next dot always reaches it, at five canvas sizes;
    - the dots are joined only in order: a resting finger never skips a number, and a tap on another dot joins nothing;
    - a drawing comes back exactly after an interruption;
    - completing a picture fires once, and a dinosaur is collected once;
    - nothing in the child's screens leads outside the game;
    - every sound can be switched off;
    - habitats, preset names, save repair, random touches.
  - A content report that checks every picture on canvases from 300 to 700 px. It checks spacing, the 25 px reach, the numbering order and completion.
  - An automated play-through with real touch input, at four portrait screen sizes, with larger text and on a simulated notched phone. It covers:
    - dragging along the dots;
    - taps 20 px off;
    - a wrong dot;
    - the app sent to the background mid-drawing;
    - all eight pictures;
    - the park, a name and the sticker book;
    - the grown-ups gate, and "All sound off".

    On every child-facing screen it checks that no text is smaller than 16 px, that all text has enough contrast, and that nothing leads outside the game.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play by real children on a physical phone or tablet.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **PLAY** opens the pictures. Each card shows how many dots it has, or the dinosaur once it's found.
- **Join the dots.**
  - The next dot glows, and its number is shown big at the top.
  - Drag a finger along, or tap the dots one by one. Near misses count.
  - A finger resting on a dot never jumps ahead.
  - Tapping the wrong dot says "Try 5!" and nothing is lost.
- **The hatching** takes about two seconds; any tap moves on. Then the new dinosaur chooses a home. More homes open as the park grows: the Lagoon at three dinosaurs, Volcano Hill at six.
- **The park.** Tap a dinosaur to say hello: it dances. Give it a new name from the list, or move it home.
- **The sticker book** shows every dinosaur found, and a grey outline for each one still hidden.
- **Settings** (behind a simple grown-ups question):
  - music and sound volumes;
  - "All sound off";
  - vibration;
  - reduce motion, which stops the spin, the dancing and the confetti;
  - larger text;
  - reset progress.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/dino-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, picture select, drawing, park, sticker book
scripts/core/           boot, palette, content loading, the save model
scripts/game/           a picture in progress (DotBoard), the park's collection (Park)
scripts/ui/             screens, the dinosaur drawings and poses
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   dinos.json (outlines, dots, habitats, names), tuning.json
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (audio, icons, dots report, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

`scripts/game/dot_board.gd` holds every rule about touching dots: the reach,
the order and the gentle nudge. The drawing screen only feeds it finger
positions, so the tests, the content report and the bots all use exactly the
rules a child meets.

## Making pictures

- Each dinosaur in `data/dinos.json` has an `outline`, drawn when it hatches, and `dots`, numbered in order along it. Both use 0 to 100 coordinates, with the feet at y = 92.
- After changing a picture, check that its dots are still well spaced and can be joined only in order:

```bash
godot --headless --path . --script res://tools/dots_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, code, art and audio in this repository are original to this
project. See [LICENSE.md](LICENSE.md) for terms and third-party notices: the
Godot Engine and the bundled fonts under the SIL Open Font License. The design
brief this was built from is kept as [GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
