"""Render the Roadside mat's material loops, three-take contact banks, and room mix."""
from pathlib import Path
import wave
import subprocess

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
from scipy.ndimage import uniform_filter1d

RATE = 44100
ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "assets/audio/roadside_foley"
rng = np.random.default_rng(39457)


def time(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def band(n, low, high):
    sos = butter(3, [low, high], btype="bandpass", fs=RATE, output="sos")
    return sosfilt(sos, rng.standard_normal(n))


def drift(t, speed):
    points = np.linspace(0, t[-1], max(3, round(t[-1] * speed)))
    return np.interp(t, points, rng.uniform(.45, 1, len(points)))


def write(name, audio, rate=RATE):
    with wave.open(str(DEST / (name + ".wav")), "wb") as output:
        output.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        output.writeframes(np.round(np.clip(audio, -1, 1) * 32767).astype("<i2").tobytes())


def level(audio, target):
    rms = np.sqrt(np.mean(audio**2))
    return audio * min(target / max(rms, 1e-9), .78 / max(abs(audio)))


def join_loop(audio, overlap):
    # The outgoing tail continues at sample zero. An equal-power overlap keeps
    # the grain alive across the splice without making its period audible.
    angle = np.linspace(0, np.pi / 2, overlap)
    audio[:overlap] = audio[-overlap:] * np.cos(angle) + audio[:overlap] * np.sin(angle)
    return audio[:-overlap]


def loop(name, audio, overlap, rms):
    write(name, level(join_loop(audio, overlap), rms))


def blend_body(bright, body, amount):
    # Tame the recorded contact peaks in the added band, then match the
    # original take's RMS so a fuller wrapper doesn't mask the pull signal.
    target = np.sqrt(np.mean(bright**2))
    body = body / max(np.sqrt(np.mean(body**2)), 1e-9)
    body = 3 * np.tanh(body / 3)
    mixed = bright + body * (amount * target / max(np.sqrt(np.mean(body**2)), 1e-9))
    return mixed * min(target / max(np.sqrt(np.mean(mixed**2)), 1e-9), .90 / max(abs(mixed)))


def paper_sources():
    # Kenney Casino Audio (CC0), https://kenney.nl/assets/casino-audio
    sources = {}
    body_filter = butter(3, [325, 1000], btype="bandpass", fs=RATE, output="sos")
    for path in sorted(Path(__file__).resolve().with_name("sources").glob("*.ogg")):
        raw = subprocess.check_output(["ffmpeg", "-nostdin", "-loglevel", "error", "-i", str(path),
                                       "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"])
        x = np.frombuffer(raw, dtype="<f4").astype(float)
        body = sosfilt(body_filter, x)
        x = sosfilt(butter(3, [600, 6000], btype="bandpass", fs=RATE, output="sos"), x)
        energy = np.sqrt(np.maximum(uniform_filter1d(x*x, RATE//70), 0))
        active = np.flatnonzero(energy > .045*energy.max())
        # Ease the very short peaks down into the surrounding paper texture.
        x *= np.minimum(1, (.4*energy.max()/np.maximum(energy, 1e-9))**.75)
        audible = slice(active[0], active[-1] + 1)
        sources[path.stem] = (x[audible], body[audible])
    return sources


def grain(source, frames, phase):
    span = min(frames, len(source))
    start = round((len(source)-span)*phase)
    part = source[start:start+span]
    return np.interp(np.linspace(0, span-1, frames), np.arange(span), part)


def materials(sources):
    t = time(3.6)
    overlap = round(.16 * RATE)
    # Overlapping grains keep the contact continuous as the hand changes speed.
    for name, family, low, high, seconds, body_amount in [
        ("tear", "cards-pack-open", 950, 4700, .11, .52), ("scratch", "card-slide", 800, 2900, .09, .32),
        ("sleeve", "cards-pack-take-out", 680, 3200, .17, .43), ("adhesive", "cards-pack-open", 1100, 3400, .14, .40),
        ("hinge", "card-slide", 610, 2100, .20, .23),
    ]:
        options = [x for key,x in sources.items() if key.startswith(family)]
        width = round(seconds*RATE)
        rub = np.zeros(len(t)+width)
        body = np.zeros_like(rub)
        window = np.hanning(width)
        for at in range(0, len(t), width//3):
            detail, contact = options[rng.integers(len(options))]
            phase = rng.random()
            gain = rng.uniform(.78, 1)
            rub[at:at+width] += grain(detail, width, phase) * window * gain
            body[at:at+width] += grain(contact, width, phase) * window * gain
        fibers = sosfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), rub[:len(t)])
        detail = (level(fibers, .07) + level(band(len(t), low, high), .023))*drift(t, 4)
        bright = level(join_loop(detail, overlap), .085)
        write(name, blend_body(bright, join_loop(body[:len(t)], overlap), body_amount))

    silk = band(len(t), 1850, 3450) * drift(t, 3)
    overtone = band(len(t), 2420, 2690) * drift(t, 5)
    loop("foil_edge", silk.copy(), overlap, .063)
    loop("foil_pair_edge", silk + overtone*.86, overlap, .070)


def paper_contact(name, sources, keys, seconds, low, high, rms, body_amount):
    # Every take has an eased arrival and a feathered release, including the lid.
    takes = []
    for i in range(3):
        t = time(seconds)
        detail, contact = sources[keys[i % len(keys)]]
        phase = .15 + .35*i
        x = grain(detail, len(t), phase)
        body = grain(contact, len(t), phase)
        x = sosfilt(butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), x)
        envelope = np.sin(np.pi*t/t[-1])**1.25
        takes.append(blend_body(level(x*envelope, rms), body*envelope, body_amount))
    write(name, np.concatenate(takes))


def phrase(name, notes, seconds, rms, bank=False):
    # Breath-like attacks, no struck resonator. A pull floats above the room;
    # the shorter return phrases use a lower register and a clear contour.
    t = time(seconds)
    takes = []
    for take in range(3 if bank else 1):
        result = np.zeros(len(t))
        for at, hz, gain in notes:
            u = np.maximum(t-at, 0)
            onset = .024 + .003*take
            env = (1-np.exp(-u/onset))**2 * np.exp(-u/(.112+.009*take))
            result += gain*env*(np.sin(2*np.pi*hz*u)+.065*np.sin(4*np.pi*hz*u))
        result *= np.clip((t[-1]-t)/.065, 0, 1)**2
        takes.append(level(result, rms))
    write(name, np.concatenate(takes))


def room_music():
    # The same Gas Station Casino arrangement as the listening master. Render
    # a compact mono playback copy so the standalone mat doesn't boot a run.
    with wave.open(str(ROOT / "branding/current_in_game_music_playlist/08_gas_station_casino.wav")) as f:
        assert f.getparams()[:3] == (1, 2, RATE)
        audio = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2").astype(float) / 32768
    write("gas_station_room", resample_poly(audio, 1, 2), RATE // 2)


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    sources = paper_sources()
    slides = ["card-slide-1", "card-slide-2", "card-slide-3"]
    opened = ["cards-pack-open-1", "cards-pack-open-2", "card-fan-1"]
    drawn = ["cards-pack-take-out-1", "cards-pack-take-out-2", "card-slide-2"]
    for name, keys, duration, low, high, rms, body_amount in [
        ("tooth", opened, .095, 1700, 4600, .040, .25), ("release", opened, .175, 1000, 4300, .062, .46),
        ("slip", drawn, .25, 850, 3700, .060, .52), ("landing", slides, .17, 900, 3600, .050, .42),
        ("fleck", slides, .10, 1500, 3300, .034, .24), ("sleeve_free", drawn, .21, 800, 3100, .055, .42),
        ("tab_free", opened, .14, 1300, 4100, .053, .35), ("lid_stop", slides, .19, 650, 2200, .048, .22),
    ]:
        paper_contact(name, sources, keys, duration, low, high, rms, body_amount)
    materials(sources)
    phrase("foil_band", [(0, 1046.50, 1), (.075, 1174.66, .45)], .55, .065, bank=True)
    phrase("foil_print", [(0, 1174.66, .72), (.105, 1567.98, 1)], .67, .112, bank=True)
    phrase("return_ahead", [(0, 783.99, .76), (.165, 1046.50, 1)], .63, .080)
    phrase("return_even", [(0, 783.99, 1)], .52, .075)
    phrase("return_behind", [(0, 783.99, .83), (.16, 622.25, .63)], .61, .067)
    room_music()


if __name__ == "__main__":
    main()
