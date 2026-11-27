# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never played by a child. | The blueprint's top risks are tiny targets, hard-to-read numerals and overstimulation. The dots are at least 36 px across (5% of the canvas on bigger screens), and a finger 25 px off still counts. The numbers on the dots are at least 20 px, white on a strong colour (dark on the glowing next dot). But only scripted touches have tested this. | Run `docs/MANUAL_TEST.md` with real children (with their grown-ups), on a small phone and a tablet. |
| 2 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. A rising note plays for every dot, as a sound cue for counting. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 3 | Bundle identifier is a placeholder (`com.harry0052.dotdinos`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 4 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |
| 5 | Kids-category compliance is not certified. | The game has no ads, analytics, network use, links or purchases, and its settings are behind a grown-ups gate. Even so, Apple's Kids category and Google's Designed for Families each have their own review. | Answer the store questionnaires from `docs/STORE_LISTING.md`, and keep any future SDK out of the child's screens. |

## P2

| # | Issue | Notes |
|---|---|---|
| 6 | The "3D reveal" is a 2D turntable. | The outline fills with colour, then the dinosaur turns round (its width folds through zero and back) and dances. There are no 3D models. This keeps the APK small and avoids a 3D asset pipeline. |
| 7 | There is no voice. | The blueprint asks for an optional voice-free number cue. The next dot glows, its number is shown big at the top, and each dot plays a rising note. Recorded number voices (in several languages) would help pre-readers. |
| 8 | No pause menu while drawing. | There is no timer or physics to freeze. The back button leaves the picture with every dot kept; it is saved on every dot and when the app goes to the background. During the hatching, back (or any tap) skips to the end. |
| 9 | A finished picture can be drawn again, but the park doesn't change. | This is deliberate: a dinosaur is collected once. Drawing it again still hatches and dances. |
| 10 | The dinosaurs' drawings are not checked by the text audit. | Only labels and buttons are audited for size and contrast. |
| 11 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 12 | English only. | All text is in data or the screen scripts; the numbers themselves need no translation. |
| 13 | The grown-ups gate is a times-table question. | It's a common pattern, but not proof of age. It guards only the settings, which hold nothing harmful. |
