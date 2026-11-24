"""M23: synthesise the portal gun sounds into assets/audio/*.wav (mono, 16-bit, 44.1 kHz). Stdlib only.
Usage: python -I make_sfx.py
gun_fire     0.35 s  a zap: a sweep from 1500 to 260 Hz with a click of noise at the start
portal_open  0.70 s  a rising shimmer: a sweep from 180 to 900 Hz with tremolo, over soft noise
gun_denied   0.30 s  a low double buzz (a square wave, 150 Hz then 110 Hz)
"""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")
rng = random.Random(7)


def sweep(t, dur, f0, f1):
    # phase of an exponential sweep from f0 to f1 over dur
    k = math.log(f1 / f0) / dur
    return 2 * math.pi * f0 * (math.exp(k * t) - 1) / k


def gun_fire():
    n = int(0.35 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        ph = sweep(t, 0.35, 1500, 260)
        tone = math.sin(ph) + 0.35 * math.sin(2 * ph) + 0.15 * math.sin(3 * ph)
        click = rng.uniform(-1, 1) * math.exp(-t * 120)
        out.append((0.55 * tone * math.exp(-t * 9) + 0.5 * click))
    return out


def portal_open():
    n = int(0.7 * RATE)
    out, lp = [], 0.0
    for i in range(n):
        t = i / RATE
        env = math.sin(math.pi * min(t / 0.7, 1)) ** 0.7
        ph = sweep(t, 0.7, 180, 900)
        tone = math.sin(ph) * (0.75 + 0.25 * math.sin(2 * math.pi * 14 * t)) + 0.3 * math.sin(1.5 * ph)
        lp += 0.08 * (rng.uniform(-1, 1) - lp)  # soft low-passed noise
        out.append(env * (0.45 * tone + 0.6 * lp))
    return out


def gun_denied():
    n = int(0.3 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        f = 150 if t < 0.13 else 110
        gate = 0 if 0.13 <= t < 0.16 else 1
        sq = 1 if math.sin(2 * math.pi * f * t) >= 0 else -1
        out.append(0.3 * sq * gate * math.exp(-((t % 0.15) * 6)))
    return out


def write(name, samples):
    peak = max(abs(s) for s in samples)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(s / peak * 0.9 * 32767)) for s in samples))
    seconds = len(samples) / RATE
    assert 0 < seconds < 1, (name, seconds)
    print(f"[Sfx] {name}.wav {seconds:.2f} s")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in (("gun_fire", gun_fire), ("portal_open", portal_open), ("gun_denied", gun_denied)):
        write(name, make())
