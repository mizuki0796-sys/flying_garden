import subprocess
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.interpolate import PchipInterpolator


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game/assets/audio/nature"
FFMPEG = next((ROOT / ".codex_tmp/video-tools/imageio_ffmpeg/binaries").glob("ffmpeg*.exe"))
RATE = 32000
RNG = np.random.default_rng(80214)
OUT.mkdir(exist_ok=True, parents=True)


def grain(size, low, high):
    sos = signal.butter(2, [low, high], btype="bandpass", output="sos", fs=RATE)
    samples = signal.sosfilt(sos, RNG.standard_normal(size))
    return samples / max(0.001, np.sqrt(np.mean(samples**2)))


def band(size, low, high):
    middle = grain(size, low, high)
    return np.column_stack([0.73 * middle + 0.62 * grain(size, low, high) for _ in range(2)])


def swell(t, spacing):
    knots = np.arange(-spacing, t[-1] + spacing * 2, spacing)
    return PchipInterpolator(knots, RNG.random(knots.size))(t)[:, None]


def sprinkle(audio, rate, event, margin=0):
    start = margin + RNG.exponential(1 / rate)
    while start < len(audio) / RATE - margin:
        samples = event()
        pos = int(RATE * start)
        samples = samples[:len(audio) - pos]
        pan = RNG.uniform(0.18, np.pi / 2 - 0.18)
        audio[pos:pos + len(samples)] += samples[:, None] * np.array([np.cos(pan), np.sin(pan)])
        start += RNG.exponential(1 / rate)


def wood_drop():
    decay = RNG.uniform(0.013, 0.032)
    t = np.arange(int(6 * decay * RATE)) / RATE
    body = RNG.uniform(190, 510)
    click = grain(t.size, 900, RNG.uniform(2500, 5600)) * np.exp(-t / 0.003)
    # A short hollow response beneath the splash varies with the landing spot.
    ring = np.sin(2 * np.pi * body * t) + 0.42 * np.sin(2 * np.pi * body * 2.38 * t)
    return RNG.uniform(0.45, 1.45) * (0.8 * click + 0.67 * ring * np.exp(-t / decay)) * (1 - np.exp(-t / 0.0008))


def brush(snow=False):
    duration = RNG.uniform(0.13, 0.53)
    t = np.arange(int(duration * RATE)) / RATE
    carrier = grain(t.size, 850 if snow else 1600, 4200 if snow else 7300)
    ripple = 0.12 + swell(t, RNG.uniform(0.015, 0.055))[:, 0] ** 2
    return carrier * np.sin(np.pi * t / duration) ** 2 * ripple * RNG.uniform(0.2, 0.75)


def creak():
    duration = RNG.uniform(0.36, 0.94)
    t = np.arange(int(duration * RATE)) / RATE
    movement = swell(t, 0.13)[:, 0]
    phase = np.cumsum(RNG.uniform(76, 124) * (0.76 + 0.40 * movement)) / RATE
    friction = 0.4 * np.sin(2*np.pi*phase) + 0.26 * np.sin(2*np.pi*2.02*phase) + 0.16 * np.sin(2*np.pi*3.04*phase)
    return (friction + 0.15 * grain(t.size, 330, 1450)) * np.sin(np.pi*t/duration)**2 * (0.24 + movement)


def bed(name, t):
    n = len(t)
    slow, fast = swell(t, 3.5), swell(t, 0.73)
    if name == "clear_breeze":
        audio = band(n, 140, 740) * (0.10 + 0.30 * slow)
        audio += band(n, 1000, 3850) * (0.02 + 0.20 * slow**2 * fast)
        sprinkle(audio, 0.63, brush)
    elif name == "cloud_wind":
        audio = band(n, 72, 460) * (0.27 + 0.58 * slow)
        audio += band(n, 420, 1800) * (0.04 + 0.21 * slow + 0.12 * fast)
    elif name in ("rain", "storm_rain"):
        storm = name == "storm_rain"
        audio = band(n, 540, 4100) * (0.20 + 0.12 * slow)
        audio += band(n, 2400, 9600) * (0.095 + 0.05 * fast)
        audio += band(n, 65, 475) * ((0.31 + 0.63 * slow**2) if storm else (0.08 + 0.06 * slow))
        sprinkle(audio, 21 if storm else 9, wood_drop)
    elif name == "snow":
        audio = band(n, 95, 520) * (0.13 + 0.30 * slow**2)
        audio += band(n, 650, 2100) * (0.025 + 0.12 * slow * fast)
        sprinkle(audio, 0.48, lambda: brush(True))
    elif name == "cyclone":
        audio = band(n, 38, 244) * (0.24 + 0.90 * slow)
        audio += band(n, 200, 700) * (0.15 + 0.58 * fast * slow)
        audio += band(n, 600, 2900) * (0.02 + (0.18 + 0.70 * fast) * slow**2)
        for start in (3.8, 12.4, 22.2):
            s = creak()
            i = int(start * RATE)
            audio[i:i+len(s)] += 1.2 * s[:, None] * np.array([0.76, 0.58])
    elif name == "flight_wind":
        audio = band(n, 108, 640) * (0.32 + 0.19 * slow)
        audio += band(n, 550, 2250) * (0.07 + 0.18 * fast)
    return audio


def shot(name, t):
    n = len(t)
    audio = np.zeros((n, 2))
    if name == "rain_drops":
        # An irregular handful of nearby drops, with space for the rain bed.
        for at in (0.08, 0.53, 0.71, 1.48, 2.18, 2.71):
            i = int(RATE * at)
            s = wood_drop()
            angle = RNG.uniform(0.19, 1.35)
            audio[i:i+len(s)] += s[:, None] * np.array([np.cos(angle), np.sin(angle)])
    else:
        for onset, reach, gain in [(0.04, 0.82, 0.88), (0.33, 1.15, 0.55), (1.08, 1.20, 0.58), (1.91, 0.86, 0.30)]:
            age = np.maximum(0, t - onset)
            env = ((1 - np.exp(-age/0.075)) * np.exp(-age/reach))[:, None]
            audio += band(n, 30, 145) * env * gain
            audio += band(n, 110, 455) * env * np.exp(-age[:, None]/0.45) * 0.52 * gain
        audio *= 0.48 + 0.65 * swell(t, 0.20)
        audio *= np.minimum(1, np.maximum(0, (t[-1] - t)/0.55))[:, None]
    return audio


def write(name, seconds, rms, loop=True):
    count = int(RATE * seconds)
    overlap = RATE if loop else 0
    t = np.arange(count + overlap) / RATE
    audio = bed(name, t) if loop else shot(name, t)
    if loop:
        angle = np.linspace(0, np.pi/2, overlap)[:, None]
        audio[:overlap] = audio[count:] * np.cos(angle) + audio[:overlap] * np.sin(angle)
        audio = audio[:count]
    audio *= min(rms/np.sqrt(np.mean(audio**2)), 0.85/np.abs(audio).max())
    subprocess.run([str(FFMPEG), "-nostdin", "-hide_banner", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "pipe:0", "-c:a", "libvorbis", "-q:a", "4", "-y", str(OUT/(name+".ogg"))], input=np.ascontiguousarray(audio, dtype="<f4").tobytes(), check=True)
    print(name, seconds, flush=True)


for args in [("clear_breeze", 24, .050), ("cloud_wind", 23, .060), ("rain", 26, .087), ("snow", 25, .032), ("storm_rain", 27, .108), ("cyclone", 29, .116), ("flight_wind", 21, .074), ("thunder", 5.8, .140, False), ("rain_drops", 3.1, .050, False)]:
    write(*args)
