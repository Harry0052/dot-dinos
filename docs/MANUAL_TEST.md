# Manual test plan (physical devices)

Automated tests cover the rules, the save file and a scripted play-through.
They cannot judge feel, sound or real (small) fingers. Run this list on real
hardware before publishing. Mark each line PASS / FAIL and note the device.

## First launch

- [ ] A fresh install starts with no network connection and reaches the home screen, in portrait.
- [ ] Nothing important sits under the notch, the camera hole or the rounded corners.
- [ ] Give the phone to three children aged 3 to 6, with a grown-up nearby, and say nothing. Note whether each one finds PLAY, picks a picture and joins the first dots without help.

## Drawing (the blueprint's top risks)

- [ ] Small fingers reach the dots easily. A slightly-off tap still counts.
- [ ] Dragging fast along the dots joins them in order and never jumps a number.
- [ ] A finger resting on a dot doesn't join the next one.
- [ ] The numbers are easy to read on a small phone, and on a tablet at arm's length.
- [ ] Tapping the wrong dot is gentle: "Try 5!", a soft sound, and nothing is undone.
- [ ] With two fingers on the screen at once, nothing strange happens.
- [ ] The hatching is fun and not too much. Check with Reduce motion on too: no spin, no dancing, no confetti.
- [ ] Any tap during the hatching moves on; nothing is lost.

## Park and stickers

- [ ] The new dinosaur appears in the home it was given.
- [ ] The Lagoon opens at the third dinosaur, and Volcano Hill at the sixth; the message says so.
- [ ] Tapping a dinosaur makes it dance. New name and Move home work, and both survive a restart.
- [ ] The sticker book shows found dinosaurs in colour and hidden ones in grey.

## Interruptions

- [ ] Halfway through a picture, press the home button, then come back: the picture is exactly where it was.
- [ ] Halfway through a picture, swipe the app away completely and open it again: the dots joined are kept.
- [ ] Take a phone call (or set an alarm) mid-picture: no stuck finger afterwards.
- [ ] Android back button: it leaves the picture (dots kept), skips the hatching, and closes dialogs.

## Grown-ups

- [ ] The settings cog asks a grown-ups question first; a wrong answer goes nowhere.
- [ ] "All sound off" silences everything, music included, even after a restart.
- [ ] Music and sound volumes are separate. Vibration can be switched off.
- [ ] Reset progress asks to confirm, empties the park and keeps the settings.
- [ ] There is no link, store page, share sheet, web view or ad anywhere.

## Sound

- [ ] Listen to every sound on a phone speaker and on headphones: none is harsh or too loud. The rising notes while drawing are pleasant.
- [ ] The music loops without a click.

## Performance

- [ ] Smooth on a low-end Android phone (2 GB RAM) during the hatching.
- [ ] Twenty minutes of play: the phone doesn't get warm, and memory stays flat (Godot profiler, or Android Studio).
