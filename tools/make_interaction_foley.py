"""Build the original mono interaction kit from resonant impulses, filtered noise and grains."""
from pathlib import Path
import hashlib
import math
import wave

import numpy as np
from scipy.signal import butter, sosfilt

SR = 24000
TAU = 2 * np.pi
ROOT = Path(__file__).resolve().parents[1] / "game/assets/audio"
ROOT.mkdir(exist_ok=True)
metrics = {}


def seconds(duration):
    return np.arange(round(duration * SR)) / SR


class Cue:
    def __init__(self, name, duration, level):
        self.name, self.level = name, level
        self.samples = np.zeros(round(duration * SR))
        self.rng = np.random.default_rng(int.from_bytes(hashlib.sha256(name.encode()).digest()[:8], "little"))

    def add(self, pos, sound):
        i = round(pos * SR)
        n = min(len(sound), len(self.samples) - i)
        if n > 0:
            self.samples[i:i + n] += sound[:n]

    def burst(self, pos, dur, lo, hi, gain, attack=.15, texture=0.):
        """Broadband contact/rustle with a short rise and a smooth falloff."""
        t = seconds(dur)
        n = sosfilt(butter(2, (lo, hi), btype="bandpass", fs=SR, output="sos"), self.rng.normal(size=len(t)))
        n /= max(.01, np.sqrt(np.mean(n * n)))
        envelope = np.minimum(1., t / max(.0004, (dur * attack))) * (1 - t / dur) ** 2.2
        if texture:
            wobble = self.rng.normal(0., .5, max(3, round(dur * 80)))
            envelope *= np.clip(1 + texture * np.interp(t, np.linspace(0, dur, len(wobble)), wobble), 0, 1.8)
        self.add(pos, gain * envelope * n)

    def hit(self, pos, freq, dur, partials, gain, bend=0.):
        """Struck body's modes. Each mode has an independent frequency and decay."""
        t = seconds(dur)
        out = np.zeros(len(t))
        for ratio, weight, decay in partials:
            phase = freq * ratio * (t + bend * .015 * (1 - np.exp(-t / .015)))
            out += np.sin(TAU * phase) * np.exp(-t / (dur * decay)) * weight
        self.add(pos, gain * out * np.minimum(1., t / .0015) * (1 - t / dur))

    def grain(self, pos, dur, count, lo, hi, gain):
        """Many tiny material contacts, scattered about a single hand gesture."""
        for _ in range(count):
            u = self.rng.uniform(0, .95)
            self.burst(pos + u * dur, self.rng.uniform(.002, .010), lo * self.rng.uniform(.85, 1.15),
                       hi, gain * (1 - .65 * u) * self.rng.uniform(.3, 1), .08)

    def wood(self, pos, root, gain, dur=.11):
        self.hit(pos, root, dur, [(1, 1, .22), (2.63, .48, .18), (4.17, .26, .1)], gain, .06)
        self.burst(pos, .012, 620, 4550, gain * .24)

    def metal(self, pos, root, gain, dur=.19):
        self.hit(pos, root, dur, [(1, 1, .31), (1.43, .55, .28), (2.73, .42, .23), (4.16, .22, .16)], gain)
        self.burst(pos, .009, 1300, 6800, gain * .22)

    def earth(self, pos, gain, dur=.14):
        self.hit(pos, 112, dur, [(1, 1, .25), (1.51, .36, .13)], gain * .65, .65)
        self.burst(pos, dur, 110, 900, gain * .65, .08, .7)
        self.grain(pos, dur * .85, 12, 700, 3350, gain * .42)

    def leaf(self, pos, dur, gain):
        self.burst(pos, dur, 1250, 6600, gain * .78, .31, 1)
        self.grain(pos, dur, max(5, round(dur * 90)), 1720, 7300, gain)

    def save(self, loop=False):
        s = self.samples
        if not loop:
            k = min(len(s) // 4, int(SR * .008))
            s[:20] *= np.linspace(0, 1, 20)
            s[-k:] *= np.linspace(1, 0, k)
        else:
            s -= np.mean(s)
        s *= self.level / max(np.max(np.abs(s)), .001)
        pcm = np.rint(s * 32767).astype("<i2")
        with wave.open(str(ROOT / (self.name + ".wav")), "wb") as w:
            w.setparams((1, 2, SR, len(pcm), "NONE", "not compressed"))
            w.writeframes(pcm.tobytes())
        rms = np.sqrt(np.mean(s ** 2))
        metrics[self.name] = (len(s) / SR, 20 * math.log10(self.level), 20 * math.log10(rms),
                              abs(int(pcm[0]) - int(pcm[-1])), max(abs(np.diff(pcm.astype(float)))))


def make_actions():
    c = Cue("tool", .095, .29)
    c.wood(0, 610, .8, .05); c.wood(.025, 835, .47, .065); c.save()
    for name, notes in [("panel_open", (375, 540)), ("panel_close", (445, 300))]:
        c = Cue(name, .17, .29 if name == "panel_open" else .24)
        c.wood(0, notes[0], .48, .079)
        c.burst(.012, .078, 200, 1700, .19, .4)
        c.wood(.066, notes[1], .56, .093); c.save()
    c = Cue("gather_grass", .255, .38)
    c.leaf(0, .14, .55); c.burst(.079, .067, 515, 2550, .4, .15); c.leaf(.126, .119, .34); c.save()
    c = Cue("gather_wood", .24, .44)
    c.burst(0, .07, 250, 2050, .31, .65, .7); c.wood(.045, 208, .87)
    c.wood(.060, 372, .83, .08); c.wood(.081, 540, .5, .065); c.leaf(.095, .135, .25); c.save()
    c = Cue("gather_sand", .3, .38)
    c.burst(0, .26, 330, 3400, .52, .33, .8); c.grain(.035, .245, 49, 1140, 5800, .40)
    c.burst(.149, .13, 180, 1350, .35, .14); c.save()
    c = Cue("gather_rock", .25, .45)
    c.wood(0, 360, .72); c.metal(.006, 1080, .39, .118); c.burst(0, .045, 460, 3100, .65)
    c.grain(.039, .17, 16, 430, 2600, .45); c.save()
    c = Cue("sow", .205, .33)
    c.burst(0, .098, 640, 3200, .37, .29, .7); c.grain(.028, .09, 10, 1200, 4400, .27)
    c.earth(.093, .57, .105); c.save()
    c = Cue("harvest_rice", .32, .40)
    c.leaf(0, .193, .63); c.burst(.072, .12, 430, 1950, .48, .28, .8)
    c.grain(.137, .162, 30, 930, 4450, .46); c.save()
    c = Cue("harvest_tomato", .19, .39)
    c.leaf(0, .076, .31); c.hit(.05, 360, .106, [(1,1,.24), (1.52,.21,.14)], 1.3, .78)
    c.burst(.05, .019, 450, 2450, .40, .1); c.leaf(.090, .092, .16); c.save()
    c = Cue("till", .315, .45)
    c.burst(0, .067, 650, 2900, .29, .6); c.earth(.045, .98, .18)
    c.wood(.047, 248, .40, .075); c.burst(.127, .169, 200, 2070, .37, .27, 1); c.save()
    c = Cue("level_soil", .35, .39)
    c.burst(0, .31, 168, 1430, .62, .29, 1); c.grain(.044, .29, 44, 540, 3420, .29); c.save()
    c = Cue("plant_tree", .31, .40)
    c.earth(.008, .77); c.wood(.01, 275, .39, .088); c.leaf(.071, .132, .42); c.leaf(.164, .129, .23); c.save()
    c = Cue("build", .43, .48)
    c.wood(0, 490, .86); c.wood(.119, 425, .72); c.wood(.249, 154, 1.0, .17)
    c.burst(.253, .15, 150, 1370, .36, .10); c.save()
    c = Cue("move", .255, .43)
    c.burst(0, .10, 275, 1450, .29, .37, .8); c.wood(.064, 153, .93, .18)
    c.burst(.065, .12, 125, 1550, .36); c.save()
    c = Cue("repair", .285, .40)
    c.wood(.002, 482, .66); c.metal(.002, 1160, .12, .098)
    c.wood(.135, 560, .83); c.metal(.135, 1270, .17, .14); c.save()
    c = Cue("reinforce", .29, .45)
    c.wood(0, 205, .9, .16); c.metal(0, 790, .66)
    c.burst(0, .039, 390, 3250, .46); c.burst(.066, .122, 260, 1570, .15, .25, .8); c.save()
    c = Cue("upgrade", .40, .43)
    c.wood(0, 290, .78); c.metal(.083, 825, .46, .135); c.metal(.162, 1240, .43, .23); c.save()
    c = Cue("trim", .42, .43)
    c.wood(.006, 485, .7, .070); c.burst(0, .043, 960, 5260, .57)
    c.burst(.039, .254, 155, 1920, .48, .17, 1); c.grain(.119, .275, 29, 310, 2540, .36); c.save()
    c = Cue("recycle", .382, .42)
    c.wood(0, 375, .69); c.wood(.072, 258, .70); c.grain(.040, .128, 14, 360, 3550, .29)
    c.wood(.188, 189, .77, .17); c.wood(.255, 472, .33, .10); c.save()
    c = Cue("research", .57, .38)
    for at, f, volume, dur in [(0, 588, .73, .22), (.084, 741, .72, .25), (.175, 988, .84, .37)]:
        c.wood(at, f / 2, .12, .08)
        c.hit(at, f, dur, [(1, 1, .31), (2.99, .29, .19), (4.19,.12,.11)], volume)
    c.save()
    for name, pitch, heights in [("buy", (1550, 1215, 985), (.68, .52, .38)), ("sell", (1030, 1340, 1730), (.4, .65, .54))]:
        c = Cue(name, .36, .40)
        c.burst(0 if name == "sell" else .145, .158, 280, 1730, .17, .28, .8)
        for at, f, vol in zip((0.014, .082, .156), pitch, heights):
            c.metal(at, f, vol, .13); c.wood(at, 260, vol * .52, .081)
        c.save()
    c = Cue("denied", .127, .28)
    c.wood(0, 260, .62, .075); c.wood(.040, 191, .54, .08); c.save()


def make_flight():
    c = Cue("hook_launch", .34, .49)
    c.wood(0, 232, .84, .105); c.metal(0, 790, .57, .14)
    c.burst(.018, .298, 540, 4380, .54, .106, .55)
    for i in range(9):
        at = .018 + .012 * i + .0011 * i ** 2
        c.wood(at, 520 - 24 * i, .29 * (1 - i / 12), .035)
    c.save()
    c = Cue("hook_hit", .25, .49)
    c.wood(0, 180, .9); c.metal(.002, 694, .84, .21)
    c.burst(.006, .032, 740, 4660, .42); c.wood(.046, 334, .51, .09); c.save()
    c = Cue("hook_miss", .28, .34)
    c.burst(0, .12, 1050, 5500, .28, .28)
    c.hit(.040, 246, .214, [(1, 1, .28),(2, .34, .18),(2.99, .11, .1)], .57, .8); c.save()
    c = Cue("merge", .57, .55)
    c.burst(0, .19, 150, 1200, .44, .51, .7); c.wood(.093, 425, .85, .12)
    c.wood(.174, 265, .75, .16); c.earth(.244, .81, .28); c.wood(.248, 136, 1.1, .245)
    c.metal(.267, 724, .23, .212); c.save()
    c = Cue("brake", .40, .54)
    c.wood(0, 310, .67, .102); c.burst(.019, .31, 380, 2800, .77, .10, .85)
    c.hit(.04, 176, .31, [(1,1,.49),(2,.22,.24)], .54, .83); c.earth(.236, .48, .15); c.save()
    c = Cue("warning", .105, .34)
    c.hit(0, 969, .102, [(1, 1, .54),(2.01,.17,.22)], .85, .035); c.save()
    c = Cue("bump", .16, .31)
    c.wood(0, 155, .84, .14); c.burst(0, .115, 110, 1010, .30); c.save()
    c = Cue("impact", .50, .62)
    c.earth(0, 1.05, .35); c.wood(.007, 160, .84, .23)
    for at, f, g in [(.009, 445, .66), (.029, 750, .57), (.067, 284, .58), (.088, 528, .43)]:
        c.wood(at, f, g, .105)
    c.grain(.077, .35, 27, 420, 3130, .47); c.save()


def periodic_air(t, rng, lo, hi):
    freq = np.fft.rfftfreq(len(t), 1 / SR)
    spectrum = np.fft.rfft(rng.normal(size=len(t)))
    shape = (freq / lo) ** 2 / (1 + (freq / lo) ** 2) / (1 + (freq / hi) ** 4)
    shape[0] = 0
    out = np.fft.irfft(spectrum * shape, n=len(t))
    return out / np.std(out)


def loops():
    c = Cue("engine_loop", 2.0, .29)
    t = seconds(2.0)
    rotor = TAU * 44 * t + .038 * np.sin(TAU * 1.5 * t)
    cycle = (.8 + .2 * np.cos(TAU * 7 * t)) * (.95 + .05 * np.sin(TAU * 2.5 * t))
    c.samples = cycle * (np.sin(rotor) * .42 + np.sin(rotor * 2) * .66 + np.sin(rotor * 3) * .32 +
                         np.sin(rotor * 4) * .17 + np.sin(rotor * 7) * .086)
    c.samples += periodic_air(t, c.rng, 90, 440) * (.092 + .028 * np.sin(TAU * 7 * t))
    c.save(loop=True)
    c = Cue("winch_loop", 1.6, .255)
    t = seconds(1.6)
    turn = TAU * 2.5 * t
    periodic_click = (t * 12.5 + .05 * np.sin(turn)) % 1
    click_envelope = np.minimum(1, periodic_click * 27) * np.exp(-9 * periodic_click)
    click_tone = np.sin(TAU * 53 * periodic_click) + .47 * np.sin(TAU * 84 * periodic_click)
    c.samples = click_envelope * click_tone * (.82 + .18 * np.sin(turn))
    c.samples += periodic_air(t, c.rng, 340, 2430) * (.07 + .07 * np.cos(turn))
    c.samples += .20 * np.sin(6 * turn) + .22 * np.sin(47 * turn + .27 * np.sin(turn))
    c.save(loop=True)


if __name__ == "__main__":
    make_actions()
    make_flight()
    loops()
    required = set("tool panel_open panel_close gather_grass gather_wood gather_sand gather_rock sow harvest_rice harvest_tomato till level_soil plant_tree build move repair reinforce upgrade trim recycle research buy sell denied engine_loop hook_launch hook_hit hook_miss winch_loop merge brake warning bump impact".split())
    assert set(metrics) == required
    for name, (sec, peak, rms, seam, diff) in metrics.items():
        assert -43 < rms < -10 and -15 < peak < -3, (name, rms, peak)
        assert seam == 0 or (name.endswith("_loop") and seam < diff * .25), (name, seam, diff)
        print(f"{name:17} {sec:.3f}s  peak={peak:.1f}dB  rms={rms:.1f}dB  seam={seam}")
