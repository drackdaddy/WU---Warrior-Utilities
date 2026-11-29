"""Builds the Fun tab's sword and lightsaber sounds (Assets/Fun/*.ogg) from
scratch.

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


def saber(length, f0, curve, bend=0.25, growl=0.0):
    """An energy blade: a buzzing hum (a sawtooth with a detuned twin and a
    rough edge) whose pitch and loudness follow curve (0 to 1 over length),
    as the blade sweeps past, with a hiss on top as it moves fastest. growl
    adds a slow flutter for a heavier blade."""
    t = seconds(length)
    c = curve(t / length)
    f = f0 * (1 + bend * c)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    tone = sum(np.sin(k * phase) / k for k in range(1, 12))
    tone += 0.6 * sum(np.sin(k * phase * 1.012) / k for k in range(1, 8))
    tone += 0.25 * np.sign(np.sin(phase * 2))  # the rough edge
    tone = band(tone, 70, 5000)
    if growl:
        tone *= 1 + growl * np.sin(2 * np.pi * 28 * t)
    hiss = band(rng.standard_normal(len(t)), 2500, 7000) * c ** 2
    out = tone * (0.25 + 0.75 * c) + hiss * 0.8
    edge = int(0.03 * RATE)
    out[:edge] *= np.linspace(0, 1, edge)
    return out


def bump(peak, width):
    """A curve that swells to 1 at peak and back down."""
    return lambda x: np.exp(-((x - peak) / width) ** 2)


def crackle(length, density):
    """Sparks where two blades meet: a bright burst, then scattered pops."""
    t = seconds(length)
    burst = band(rng.standard_normal(len(t)), 900, 9000) * np.exp(-t / 0.05)
    pops = np.zeros(len(t))
    for i in rng.choice(len(t), int(density * length), replace=False):
        pops[i] = rng.uniform(-1, 1)
    pops = band(pops, 1500, 8000) * 40 * np.exp(-t / 0.18)
    return burst * 2 + pops


def sabers():
    def spin(x):
        return 0.5 + 0.5 * np.sin(2 * np.pi * 3 * x - np.pi / 2) * np.exp(-((x - 0.5) / 0.45) ** 2)

    def double(x):
        return np.maximum(bump(0.28, 0.12)(x), bump(0.68, 0.12)(x))

    return {
        "saber1": mix(0.7, (saber(0.7, 96, bump(0.45, 0.18)), 0, 1)),  # swing
        "saber2": mix(0.9, (saber(0.9, 92, bump(0.3, 0.2), 0.15), 0, 0.7), (crackle(0.6, 400), 0.22, 0.7)),  # clash
        "saber3": mix(0.9, (saber(0.9, 100, double, 0.3), 0, 1)),  # double swing
        "saber4": mix(1.1, (saber(1.1, 104, spin, 0.2), 0, 1)),  # spin
        "saber5": mix(0.9, (saber(0.9, 70, bump(0.5, 0.22), 0.3, growl=0.35), 0, 1)),  # heavy growl
    }


def sounds():
    cut = impact(0.25, 110, 2500)
    return {
        "slash": mix(0.4, (swing(0.35, 700, 2600), 0, 1)),
        "swing": mix(0.6, (swing(0.32, 600, 2400), 0, 1), (cut, 0.24, 1.1), (ring(0.35, 1650, BLADE, 0.12), 0.24, 0.12)),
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
    for name, x in {**sounds(), **sabers()}.items():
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
