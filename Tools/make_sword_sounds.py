"""Builds the Fun tab's sword and energy-blade swing sounds (Assets/Fun/*.ogg)
from scratch.

Every sound is synthesized here from filtered noise and tone partials: no
recordings, film or game audio are used, so the sounds are original and covered by
WU's MIT license. The random seed is fixed, so a rerun gives the same sounds.
The game can't set one sound's volume, so each is written at the three levels
of the Volume setting (high, medium, low).

Needs numpy, scipy and ffmpeg (with libvorbis). From the repo folder:
    python Tools/make_sword_sounds.py
"""
import os
import subprocess
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 44100
LEVELS = {"high": 1.0, "medium": 0.6, "low": 0.3}  # same as the Volume setting
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Assets", "Fun")
rng = np.random.default_rng(1187)


def seconds(n):
    return np.arange(int(n * RATE)) / RATE


def band(x, low, high, order=2):
    """Band-pass filters x between low and high Hz."""
    sos = butter(order, [low, high], btype="band", fs=RATE, output="sos")
    return sosfilt(sos, x)


def lowpass(x, cutoff, order=2):
    sos = butter(order, cutoff, btype="low", fs=RATE, output="sos")
    return sosfilt(sos, x)


def swing(length, low, high, peak=0.55):
    """A blade cutting the air: noise through a band that sweeps up and back
    down as the blade passes, loudest at peak (a fraction of length)."""
    t = seconds(length)
    noise = rng.standard_normal(len(t))
    out = np.zeros(len(t))
    # Filter in short overlapping blocks, each with the band for its moment.
    block = 512
    window = np.hanning(block * 2)
    for start in range(0, len(t) - block * 2, block):
        pos = start / len(t)
        pass_pos = np.exp(-((pos - peak) / 0.22) ** 2)
        centre = low + (high - low) * pass_pos
        seg = band(noise[start:start + block * 2], centre * 0.7, centre * 1.3)
        out[start:start + block * 2] += seg * window
    rise = np.clip(t / (length * peak), 0, 1) ** 2
    fall = np.exp(-np.clip(t - length * peak, 0, None) / (length * 0.18))
    return out * rise * fall


def ring(length, base, partials, decay, detune=1.004):
    """Struck steel: inharmonic partials, each dying away, the higher ones
    faster, with a slightly detuned twin for the shimmer of a long blade."""
    t = seconds(length)
    out = np.zeros(len(t))
    for i, (ratio, gain) in enumerate(partials):
        f = base * ratio
        phase = rng.uniform(0, 2 * np.pi)
        env = np.exp(-t / (decay / (1 + i * 0.6)))
        out += gain * env * (np.sin(2 * np.pi * f * t + phase) + 0.5 * np.sin(2 * np.pi * f * detune * t))
    return out


def impact(length, body, crack):
    """The blade landing: a low thump (body Hz) and a short crack of noise."""
    t = seconds(length)
    thump = np.sin(2 * np.pi * body * t * (1 - 0.3 * t / length)) * np.exp(-t / 0.045)
    burst = lowpass(rng.standard_normal(len(t)), crack) * np.exp(-t / 0.018)
    return thump * 0.9 + burst * 0.8


def mix(length, *parts):
    """Adds (sound, start in seconds, gain) parts into one sound length long.
    Each part fades out over its last 10 ms, so none ends in a click."""
    out = np.zeros(int(length * RATE))
    for sound, start, gain in parts:
        i = int(start * RATE)
        n = min(len(sound), len(out) - i)
        part = sound[:n] * gain
        fade = min(n, int(0.01 * RATE))
        part[-fade:] *= np.linspace(1, 0, fade)
        out[i:i + n] += part
    return out


BLADE = [(1.0, 1.0), (2.41, 0.55), (3.93, 0.35), (5.62, 0.2), (7.88, 0.1)]
PLATE = [(1.0, 1.0), (1.47, 0.7), (2.09, 0.45), (2.96, 0.25)]


def hum(length, f0, curve, bend=0.12):
    """An energy blade swung past: a low buzzing hum (a sawtooth with a slightly
    detuned twin, so it shimmers) that gets louder and brighter as curve (0 to
    1 over length) rises, and bends in pitch as the blade comes in and goes
    away again (up while curve rises, down while it falls). Most of its energy
    stays under 1 kHz, with only a faint hiss on top."""
    t = seconds(length)
    c = curve(t / length)
    slope = np.gradient(c) * RATE * length / 6  # about -1 to 1
    f = f0 * (1 + bend * np.clip(slope, -1, 1) + 0.02 * np.sin(2 * np.pi * 7 * t))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    tone = sum(np.sin(k * phase) / k ** 1.1 for k in range(1, 20))
    tone += 0.7 * sum(np.sin(k * phase * 1.015) / k ** 1.1 for k in range(1, 14))
    dark, bright = lowpass(tone, 900), lowpass(tone, 3200)
    hiss = band(rng.standard_normal(len(t)), 1500, 5000) * 0.1
    out = (dark * (1 - c) + bright * c) * (0.06 + 0.94 * c) + hiss * c ** 2
    # Driving it into a soft limit thickens the buzz and evens the peaks, so
    # it sounds full rather than spiky.
    out = np.tanh(2.5 * out / np.max(np.abs(out)))
    edge = int(0.12 * len(t))
    fade = np.sin(np.linspace(0, np.pi / 2, edge)) ** 2
    out[:edge] *= fade
    out[-edge:] *= fade[::-1]
    return out


def lobes(*peaks, width=0.1):
    """A curve that swells to 1 at each peak (fractions of the length), rising
    in and dying away at the ends."""
    def curve(x):
        y = np.max([np.exp(-((x - p) / width) ** 2) for p in peaks], axis=0)
        inside = np.clip(np.minimum(x - peaks[0] + 2 * width, peaks[-1] + 2 * width - x) / (2 * width), 0, 1)
        return np.maximum(y, 0.55 * inside * (len(peaks) > 1))
    return curve


def swings():
    return {
        "swing1": mix(0.6, (hum(0.6, 118, lobes(0.45, width=0.16)), 0, 1)),  # one fast pass
        "swing2": mix(1.0, (hum(1.0, 115, lobes(0.3, 0.52, 0.72, width=0.09)), 0, 1)),  # thrown, spinning
        "swing3": mix(0.8, (hum(0.8, 120, lobes(0.33, 0.68, width=0.11)), 0, 1)),  # two passes
        "swing4": mix(0.9, (hum(0.9, 88, lobes(0.5, width=0.2), 0.16), 0, 1)),  # heavy, slow pass
        "swing5": mix(0.45, (hum(0.45, 132, lobes(0.5, width=0.14), 0.18), 0, 1)),  # quick flick
    }


def sounds():
    cut = impact(0.25, 110, 2500)
    return {
        "slash": mix(0.4, (swing(0.35, 700, 2600), 0, 1)),
        "swinghit": mix(0.6, (swing(0.32, 600, 2400), 0, 1), (cut, 0.24, 1.1), (ring(0.35, 1650, BLADE, 0.12), 0.24, 0.12)),
        "heavy": mix(0.8, (swing(0.5, 320, 1500, 0.6), 0, 1.1), (impact(0.3, 75, 1600), 0.38, 1.3),
                     (ring(0.4, 1100, BLADE, 0.15), 0.38, 0.12)),
        "hit": mix(0.45, (impact(0.3, 120, 3000), 0, 1), (ring(0.4, 1800, BLADE, 0.1), 0, 0.15)),
        "crit": mix(0.6, (impact(0.3, 90, 3500), 0, 1.2), (impact(0.25, 140, 4500), 0.035, 0.7),
                    (ring(0.55, 1500, BLADE, 0.2), 0, 0.3)),
        "clash": mix(1.0, (impact(0.1, 300, 6000), 0, 0.5), (ring(1.0, 1350, BLADE, 0.45), 0, 1),
                     (ring(0.8, 1720, BLADE, 0.3, 1.007), 0.012, 0.6)),
        "plate": mix(0.7, (impact(0.25, 95, 2200), 0, 1), (ring(0.6, 520, PLATE, 0.18), 0, 0.6)),
        "double": mix(0.85, (swing(0.26, 700, 2600), 0, 0.9), (cut, 0.2, 0.9),
                      (swing(0.26, 650, 2500), 0.33, 1), (cut, 0.53, 1.1)),
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, x in {**sounds(), **swings()}.items():
        x = x / np.max(np.abs(x)) * 0.89  # peak at -1 dB
        for level, gain in LEVELS.items():
            with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
                wav = f.name
            wavfile.write(wav, RATE, (x * gain * 32767).astype(np.int16))
            ogg = os.path.join(OUT, f"{name}-{level}.ogg")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg],
                           check=True)
            os.remove(wav)


if __name__ == "__main__":
    main()
