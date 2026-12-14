#!/usr/bin/env python3
"""Create original loopable Z-Day menu and gameplay music with only Python stdlib."""

from array import array
import math
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "z-project" / "audio"
RATE = 22050
CHANNELS = 2
DURATION = 32


def write_pcm(path: Path, samples: list[float]) -> None:
    peak = max(1e-9, max(abs(value) for value in samples))
    gain = 0.88 / peak
    pcm = array("h", (int(max(-1.0, min(1.0, value * gain)) * 32767) for value in samples))
    if struct.pack("=H", 1) != struct.pack("<H", 1):
        pcm.byteswap()
    with wave.open(str(path), "wb") as output:
        output.setnchannels(CHANNELS)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(pcm.tobytes())


def normalize_menu_track() -> None:
    source = AUDIO / "last-light.wav"
    with wave.open(str(source), "rb") as audio:
        raw = audio.readframes(audio.getnframes())
        channels = audio.getnchannels()
        width = audio.getsampwidth()
        rate = audio.getframerate()
    if channels != 2 or width != 2 or rate != RATE:
        raise RuntimeError("last-light.wav must be 16-bit stereo PCM at 22050 Hz")
    values = struct.unpack("<%dh" % (len(raw) // 2), raw)
    floats = [sample / 32768.0 for sample in values]
    write_pcm(AUDIO / "main-menu.wav", floats)


def compose_gameplay() -> None:
    frames = RATE * DURATION
    left = [0.0] * frames
    right = [0.0] * frames

    def add_tone(start: float, duration: float, frequency: float, amplitude: float,
                 pan: float, decay: float = 0.0, bell: bool = False) -> None:
        begin = max(0, int(start * RATE))
        end = min(frames, int((start + duration) * RATE))
        for frame in range(begin, end):
            t = (frame - begin) / RATE
            edge = min(1.0, t / 0.08, (duration - t) / 0.24)
            envelope = max(0.0, edge)
            if decay:
                envelope *= math.exp(-decay * t)
            phase = 2.0 * math.pi * frequency * t
            tone = math.sin(phase)
            if bell:
                tone = 0.76 * tone + 0.17 * math.sin(phase * 2.01) + 0.07 * math.sin(phase * 3.97)
                tone *= math.exp(-2.3 * t)
            value = amplitude * envelope * tone
            left[frame] += value * (1.0 - pan) * 0.5
            right[frame] += value * (1.0 + pan) * 0.5

    # A slow minor-key pulse with a little light at the end of each phrase.
    chords = [
        (65.41, (130.81, 155.56, 196.00)),
        (51.91, (103.83, 130.81, 155.56)),
        (77.78, (116.54, 155.56, 196.00)),
        (58.27, (116.54, 146.83, 174.61)),
    ]
    bar = 4.0
    for measure in range(8):
        start = measure * bar
        bass, notes = chords[measure % len(chords)]
        add_tone(start, bar, bass, 0.24, -0.12, decay=0.06)
        for index, note in enumerate(notes):
            add_tone(start, bar * 0.94, note, 0.12, (-0.45, 0.0, 0.45)[index], decay=0.025)
        # Restrained heartbeat percussion and occasional, distant glassy notes.
        for beat in (0.0, 2.0):
            add_tone(start + beat, 0.42, 48.0, 0.18, 0.0, decay=8.0)
        if measure in (1, 3, 5, 7):
            note = notes[(measure // 2) % len(notes)] * 2.0
            for onset, pan in ((1.0, -0.3), (2.5, 0.3)):
                add_tone(start + onset, 1.8, note, 0.18, pan, bell=True)
                add_tone(start + onset + 0.29, 1.7, note, 0.055, pan, bell=True)

    # Blend the loop boundary with a short equal-power seam.
    fade = int(0.12 * RATE)
    for frame in range(fade):
        gain = frame / fade
        tail = frames - fade + frame
        left[frame] = left[frame] * gain + left[tail] * (1.0 - gain)
        right[frame] = right[frame] * gain + right[tail] * (1.0 - gain)
    interleaved = [sample for pair in zip(left, right) for sample in pair]
    write_pcm(AUDIO / "gameplay-ambience.wav", interleaved)


if __name__ == "__main__":
    AUDIO.mkdir(parents=True, exist_ok=True)
    normalize_menu_track()
    compose_gameplay()
