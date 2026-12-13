import os
import struct
import subprocess
import sys
import tempfile

import numpy as np

RATE = 48000
AUDIO_CHANNELS = 2
SOUNDFONT = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf2/FluidR3_GM.sf2")

TICKS_PER_BEAT = 480
BEATS_PER_MINUTE = 132
PIANO = 0  # General MIDI program, zero-based
PEAK = 10 ** (-1 / 20)  # -1 dB, so that no encoder clips

# a C major scale up, and a chord to end on: (beats, MIDI notes)
MELODY = [(1, [note]) for note in (60, 62, 64, 65, 67, 69, 71)] + [(4, [48, 64, 67, 72])]
TAIL = 1.5  # seconds for the last chord to fade


def varlen(value):
    """MIDI variable-length quantity."""
    out = [value & 0x7F]
    value >>= 7
    while value:
        out.append(0x80 | (value & 0x7F))
        value >>= 7
    return bytes(reversed(out))


def midi():
    """The melody as a format 0 MIDI file."""
    tempo = 60_000_000 // BEATS_PER_MINUTE  # microseconds per beat
    track = bytearray(b"\x00\xff\x51\x03" + tempo.to_bytes(3, "big"))
    track += bytes([0, 0xC0, PIANO])
    for beats, notes in MELODY:
        for note in notes:
            track += bytes([0, 0x90, note, 90])
        for index, note in enumerate(notes):
            track += varlen(0 if index else beats * TICKS_PER_BEAT) + bytes([0x80, note, 0])
    track += b"\x00\xff\x2f\x00"
    return (b"MThd" + struct.pack(">IHHH", 6, 0, 1, TICKS_PER_BEAT)
            + b"MTrk" + struct.pack(">I", len(track)) + track)


def welcome():
    """Play the melody with FluidSynth: float32 audio of shape (frames, 2)."""
    if not os.path.isfile(SOUNDFONT):
        sys.exit(f"soundfont not found: {SOUNDFONT} (set SOUNDFONT)")
    with tempfile.TemporaryDirectory() as tmp:
        score, raw = os.path.join(tmp, "score.mid"), os.path.join(tmp, "score.raw")
        with open(score, "wb") as file:
            file.write(midi())
        subprocess.run(
            ["fluidsynth", "-niq", "-r", str(RATE), "-T", "raw", "-O", "float",
             "-F", raw, SOUNDFONT, score],
            check=True, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL
        )
        audio = np.fromfile(raw, dtype=np.float32).reshape(-1, AUDIO_CHANNELS)

    seconds = sum(beats for beats, _ in MELODY) * 60 / BEATS_PER_MINUTE + TAIL
    frames = round(seconds * RATE)
    audio = np.pad(audio[:frames], ((0, max(0, frames - len(audio))), (0, 0)))
    return audio * (PEAK / np.max(np.abs(audio)))


# --- output ----------------------------------------------------------------

def load_project(target):
    """Render the piece and return the audio with the output path (without
    extension) of this project inside the root-level target directory; the
    exporters and savenpy.py call it. simplified/foo is written as foo."""
    project_dir = os.path.dirname(os.path.abspath(__file__))
    root_dir = os.path.dirname(os.path.dirname(os.path.dirname(project_dir)))
    target_dir = os.path.join(root_dir, target)
    os.makedirs(target_dir, exist_ok=True)

    return welcome(), os.path.join(target_dir, os.path.basename(project_dir))
