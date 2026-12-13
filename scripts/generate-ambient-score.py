#!/usr/bin/env python3
"""Render the original, looping Last Light ambient score for Z-Day."""

import math
import struct
import wave
from pathlib import Path


RATE = 22050
SECONDS = 32
OUT = Path(__file__).resolve().parents[1] / "z-project" / "audio" / "last-light.wav"


def render() -> None:
    frames = RATE * SECONDS
    phases = [0.0] * 8
    frequencies = [55.0, 82.41, 110.0, 164.81, 65.41, 98.0, 130.81, 196.0]
    samples = bytearray()

    for i in range(frames):
        t = i / RATE
        section = int(t // 8)
        local = t % 8
        chord_shift = (0, 0, 3, -2)[section]
        drift = 0.7 + 0.3 * math.sin(2 * math.pi * t / 19.0)
        left = right = 0.0

        for voice, base in enumerate(frequencies):
            semitone = 2 ** (chord_shift / 12.0) if voice >= 4 else 1.0
            frequency = base * semitone
            phases[voice] += 2 * math.pi * frequency / RATE
            phase = phases[voice]
            slow = 0.72 + 0.28 * math.sin(2 * math.pi * t / (11 + voice * 1.7) + voice)
            tone = math.sin(phase) + 0.22 * math.sin(phase * 2.01 + voice * 0.3)
            amp = 0.037 * slow * drift if voice < 4 else 0.021 * slow * drift
            pan = 0.32 + 0.36 * ((voice * 5) % 8) / 7.0
            left += tone * amp * (1.0 - pan)
            right += tone * amp * pan

        # A low, distant industrial pulse every eight seconds.
        pulse_age = local
        pulse_env = math.exp(-pulse_age * 1.25) if pulse_age < 2.4 else 0.0
        pulse = math.sin(2 * math.pi * (42.0 - 8.0 * pulse_age) * pulse_age) * pulse_env * 0.045
        left += pulse
        right += pulse * 0.82

        # Sparse, soft metallic harmonics give the loop a faint melodic identity.
        for event in (3.3, 11.4, 19.1, 27.2):
            age = t - event
            if 0.0 <= age < 3.8:
                note = 220.0 * (1, 1.1892, 1.4983, 1.2599)[(section + int(event)) % 4]
                bell = math.sin(2 * math.pi * note * age) * math.exp(-age * 1.55) * 0.028
                bell += math.sin(2 * math.pi * note * 2.76 * age) * math.exp(-age * 2.2) * 0.009
                left += bell * 0.72
                right += bell

        fade = min(1.0, t / 1.2, (SECONDS - t) / 1.2)
        fade = max(0.0, fade)
        for value in (left * fade, right * fade):
            clipped = max(-0.92, min(0.92, value))
            samples.extend(struct.pack("<h", int(clipped * 32767)))

    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), "wb") as audio:
        audio.setnchannels(2)
        audio.setsampwidth(2)
        audio.setframerate(RATE)
        audio.writeframes(samples)


if __name__ == "__main__":
    render()
