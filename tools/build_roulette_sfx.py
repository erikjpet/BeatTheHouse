"""Render the roulette foley bank. Run with Python and NumPy from any directory."""

import base64
import struct
from pathlib import Path

import numpy as np

from build_web_audio_masters import SOURCE_RATE as RATE, TARGET_RATE, _decimate_by_two, _encode_ima

AUDIO = Path(__file__).resolve().parents[1] / "assets/audio"
# Modal frequency, relative amplitude and decay time in seconds. Each impact
# excites both bodies, with a different mix for each contact material.
WOOD = [(178, .7, .024), (324, .5, .014), (582, .3, .018), (1290, .2, .009)]
CLAY = [(672, .36, .010), (1524, .72, .014), (2908, .5, .009), (4321, .3, .017)]
BRASS = [(938, .27, .029), (2265, .52, .042), (3812, .3, .018), (5267, .18, .026)]
BALL = [(1242, .62, .009), (2440, .6, .007), (3278, .37, .014), (6161, .2, .006)]


def timebase(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def noise(rng, t, center, width):
    """Band of roughness with unit RMS, shaped in the frequency domain."""
    freq = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(len(t)))
    spectrum *= np.exp(-.5 * ((freq - center) / width) ** 2)
    spectrum[0] = 0
    wave = np.fft.irfft(spectrum, len(t))
    return wave / wave.std()


class Take:
    def __init__(self, name, seconds):
        self.name = "roulette_" + name
        self.rng = np.random.default_rng(list(self.name.encode()))
        self.track = np.zeros(round(seconds * RATE))

    def add(self, at, signal):
        section = self.track[round(at * RATE):][:len(signal)]
        section += signal[:len(section)]

    def hit(self, at, material, level, pitch=1.0):
        t = timebase(.24)
        # The initial edge, the resonant body and the softer transmitted knock.
        signal = .6 * noise(self.rng, t, 3600, 2350) * np.exp(-t / .0018)
        for freq, gain, decay in material:
            hz = freq * pitch * self.rng.uniform(.976, 1.024)
            signal += gain * np.sin(2 * np.pi * t * hz) * np.exp(-t / decay)
        signal += .21 * noise(self.rng, t, 530, 281) * np.exp(-t / .011)
        self.add(at, level * signal * (1 - np.exp(-t / .00038)))

    def slide(self, at, length, level, center=1180):
        t = timebase(length)
        nap = noise(self.rng, t, center, .6 * center) + .29 * noise(self.rng, t, 4100, 1640)
        friction = np.maximum(.15, 1 + .27 * noise(self.rng, t, 42, 32))
        self.add(at, level * nap * friction * np.sin(np.pi * t / length) ** 1.7)

    def save(self, peak=.75, loop=False):
        # Short early reflections off the bowl and rail. No long reverb tails
        # that would mask a second chip or a closely following collision.
        direct = self.track.copy()
        for delay, gain in [(.0034, .14), (.0086, -.105), (.0149, .074), (.027, .042)]:
            self.add(delay, gain * direct)
        self.track[:44] *= np.linspace(0, 1, 44)
        self.track[-882:] *= np.linspace(1, 0, 882)
        x = np.tanh(self.track * (.85 / np.max(np.abs(self.track))))
        x *= peak / np.max(np.abs(x))
        pcm = np.rint(x * 32767).astype("<i2")
        header = struct.pack("<4sBBBBII", b"BTHP", 1, 1, loop, 0, RATE, len(x))
        (AUDIO / "sfx_native" / (self.name + ".bthpcm")).write_bytes(header + pcm.tobytes())
        ima, snr = _encode_ima(_decimate_by_two(x[:, None]), TARGET_RATE)
        web = f"BTHA64|1|{int(loop)}\n" + base64.b64encode(ima).decode("ascii")
        (AUDIO / "sfx_web" / (self.name + ".bthsfx")).write_text(web, encoding="ascii", newline="\n")
        print(f"{self.name:26} {len(x)/RATE:.3f}s   {20*np.log10(np.std(x)):.1f} dB RMS   Web SNR {snr:.1f} dB")


def chips():
    # Felt contact is rounder than racking chips edge to edge.
    for name, taps, drag in [
        ("chip_select", [.004, .032], (.004, .05, .023)),
        ("chip_place", [.052, .064], (0, .069, .053)),
        ("chip_lift", [.002, .021], (.011, .104, .068)),
        ("chip_stack", [.002, .039, .065, .134, .156, .180], (.06, .13, .022)),
        ("felt_sweep", [.022, .085, .119, .163, .217, .233, .259, .304], (0, .342, .107)),
        ("payout", [.016, .04, .153, .216, .24, .278, .354, .391, .508, .537, .552], (.009, .476, .061)),
    ]:
        take = Take(name, max(taps[-1], drag[0] + drag[1]) + .16)
        take.slide(*drag)
        for i, at in enumerate(taps):
            gain = take.rng.uniform(.36, .62) if i % 3 == 0 else take.rng.uniform(.16, .32)
            take.hit(at, CLAY, gain, take.rng.uniform(.88, 1.12))
            take.hit(at + .002, WOOD, gain * (.94 if name == "chip_place" else .33))
        if name == "payout":
            take.hit(.356, BRASS, .24, 1.13)
        take.save(.66 if name == "chip_select" else .77)


def wheel():
    launch = Take("rotor_launch", .47)
    launch.slide(0, .158, .084, 590)
    launch.hit(.019, WOOD, .66, .73)
    launch.hit(.062, BALL, .52)
    launch.slide(.04, .36, .053, 382)
    launch.save()

    # The ball rolls on a fine-grained lacquered race. Resample the grain at
    # decreasing speed, behind a low bearing bed, until it comes off the bank.
    race = Take("ball_loop", 3.54)
    t = timebase(3.54)
    travel = 2.24 * np.log1p(t / 2.24)
    grain = noise(race.rng, t, 1980, 890) + .45 * noise(race.rng, t, 4610, 1250)
    rough = np.interp(travel, t, grain) * (1 + .20 * np.sin(2 * np.pi * travel * 22.7))
    body = noise(race.rng, t, 338, 108) + .81 * noise(race.rng, t, 164, 45)
    flutter = 1 + .13 * noise(race.rng, t, 34, 31)
    gate = np.clip(t / .12, 0, 1) * np.clip((3.45 - t) / .17, 0, 1)
    race.add(0, (.54 * body + rough * flutter) * gate * (1 - .09 * t))
    race.save(.72, loop=True)

    apron = Take("ball_roll", .75)
    apron.slide(0, .62, .08, 700)
    apron.slide(.02, .34, .026, 2190)
    apron.save(.43)

    for name, duration, taps in [
        ("ball_rim_tick", .138, [(0, WOOD, .47, 1.68), (.002, BALL, .31, 1.13)]),
        ("ball_drop", .35, [(0, WOOD, .83, .91), (.009, BALL, .38, .94)]),
        ("ball_scatter", .25, [(0, BALL, .76, 1.01), (.001, BRASS, .52, 1.24)]),
        ("ball_bounce", .21, [(0, WOOD, .37, 1.3), (.001, BRASS, .6, .89), (.003, BALL, .41, .93)]),
        ("ball_pocket", .36, [(0, WOOD, .84, .8), (.004, BALL, .52, .75),
                              (.044, BALL, .22, .85), (.072, WOOD, .19, .92)]),
        ("dolly_tap", .29, [(0, WOOD, .53, 1.18), (.002, BRASS, .4, .63)]),
    ]:
        take = Take(name, duration)
        for tap in taps:
            take.hit(*tap)
        take.save()


if __name__ == "__main__":
    chips()
    wheel()
