"""Renders every sound in assets/audio for Dot Dinos.

All audio is synthesised from scratch by tools/audiokit.py (no samples, no
third-party recordings, no voices), so it is original and reproducible:

    python3 tools/make_audio.py          # needs numpy, scipy, soundfile

Sound effects are 16-bit mono WAV; the music loop is stereo Ogg Vorbis. The
four layers, kept soft for young ears: tap (interface), success (a dot joined -
its pitch rises with the count - a dinosaur hatching, a cheer), failure (a
gentle "boop", never harsh) and ambience (a calm, bouncy tune).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np

import audiokit as ak

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
KEY = 60  # C4
fx = ak.SFX(key=KEY, voice="marimba", scale="major")
hi = ak.SFX(key=KEY + 12, voice="kalimba", scale="major")
low = ak.SFX(key=KEY - 12, voice="pluck", scale="major")
bell = ak.SFX(key=KEY + 12, voice="bell", scale="major")


def mono(parts):
    return ak._mono(parts)


SOUNDS = {
    "tap": (low.tap(), dict(loud_db=-22)),
    "back": (low.back(), dict(loud_db=-22)),
    "toggle_on": (low.toggle(True), dict(loud_db=-22, max_len=0.25)),
    "toggle_off": (low.toggle(False), dict(loud_db=-22, max_len=0.25)),
    "dot": (hi.pop(0), dict(loud_db=-20, max_len=0.35, verb=0.15)),
    "boop": (low.boing(), dict(loud_db=-24, max_len=0.4)),
    "hatch": (mono([(fx.pickup(0), 0.0, 0.0), (fx.pickup(2), 0.1, -1.0), (fx.pickup(4), 0.2, -2.0), (bell.chime(7), 0.32, -4.0)]), dict(loud_db=-17, max_len=1.2, verb=0.3)),
    "cheer": (bell.win(), dict(loud_db=-18, verb=0.3)),
    "giggle": (mono([(hi.pop(4), 0.0, 0.0), (hi.pop(2), 0.09, -1.0), (hi.pop(4), 0.18, -2.0)]), dict(loud_db=-21, max_len=0.5)),
}

THEME = dict(
    bpm=96, root=48, mode="major", bars=16, seed=1919, prog=[0, 3, 4, 0, 5, 3, 4, 4],
    reverb=dict(decay=1.0, bright=0.5, wet_db=-14), peak_db=-7.0,
    tracks=[
        dict(type="pad", gain=-30, send=0.4, kw=dict(cutoff=1200.0)),
        dict(type="bass", pattern="half", gain=-18),
        dict(type="arp", inst="kalimba", pattern="sparse", gain=-23, oct=1, send=0.25),
        dict(type="melody", inst="marimba", style="sing", gain=-20, oct=1, send=0.25),
        dict(type="drums", pattern="bounce", gain=-28),
    ],
)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (raw, opts) in SOUNDS.items():
        x = ak.finish_sfx(raw, **opts)
        assert np.isfinite(x).all() and len(x) > 200, name
        ak.save_wav(os.path.join(OUT, name + ".wav"), x)
        st = ak.stats(x)
        print(f"{name:16s} {st['sec']:5.2f} {st['peak_db']:7.1f} {st['rms_db']:7.1f}")
    song = ak.Song(THEME).render()
    assert np.isfinite(song).all()
    ak.save_ogg(os.path.join(OUT, "theme.ogg"), song)
    print("theme", ak.stats(song))


if __name__ == "__main__":
    main()
