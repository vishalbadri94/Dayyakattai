"""Generate original, damped metal-contact effects; no external recordings."""
from pathlib import Path
import math, random, struct, wave

RATE = 44100
ROOT = Path(__file__).resolve().parents[1] / 'daayakattai_app/assets/audio'
ROOT.mkdir(parents=True, exist_ok=True)


def _write_samples(name, samples):
    peak = max(abs(x) for x in samples) or 1.0
    scale = min(1.0, 0.82 / peak)
    with wave.open(str(ROOT / name), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(b''.join(
            struct.pack('<h', int(max(-1.0, min(1.0, x * scale)) * 32767))
            for x in samples))


def write(name, duration, impacts, metal=True):
    samples = [0.0] * int(RATE * duration)
    rng = random.Random(2031)
    for at, strength, pitch in impacts:
        for i in range(int(RATE * (.36 if metal else .15))):
            j = int(at * RATE) + i
            if j >= len(samples):
                break
            t = i / RATE
            attack = min(1.0, t / .001)
            if metal:
                # Inharmonic resonances of a small solid brass rod.
                value = sum(a * math.sin(2 * math.pi * f * pitch * t)
                            * math.exp(-t / d) for f, a, d in [
                                (1260, .42, .085), (2714, .24, .067),
                                (4386, .15, .045), (6230, .075, .027)])
                value += rng.uniform(-1, 1) * .23 * math.exp(-t / .006)
                value += .20 * math.sin(2 * math.pi * 175 * t) * math.exp(-t / .014)
            else:
                value = .6 * math.sin(2 * math.pi * 240 * t) * math.exp(-t / .025)
                value += rng.uniform(-1, 1) * .18 * math.exp(-t / .004)
            samples[j] += value * strength * attack
    _write_samples(name, samples)


# Same 1.3-second timeline as the visual hand toss: shake, release, contacts, settle.
write('brass_toss.wav', 1.38, [
    (.035, .14, 1.04), (.110, .18, .97),
    (.442, .85, 1.00), (.494, .70, 1.09),
    (.702, .48, .97), (.793, .39, 1.05),
    (.923, .26, 1.00), (1.014, .18, 1.08),
    (1.118, .10, .98), (1.183, .06, 1.02)])
write('piece_tap.wav', .16, [(0, .5, 1)], metal=False)


# ---------------------------------------------------------------------------
# Additional crisp, headroom-safe effects (peak <= 0.82).
# ---------------------------------------------------------------------------

def _add_wood_snap(samples, at, strength, pitch, rng):
    """Short, punchy wooden clack: filtered noise burst + damped body modes."""
    start = int(at * RATE)
    length = int(RATE * 0.09)
    for i in range(length):
        j = start + i
        if j >= len(samples):
            break
        t = i / RATE
        attack = min(1.0, t / 0.0008)
        # Body modes of a small hardwood block.
        body = sum(a * math.sin(2 * math.pi * f * pitch * t) * math.exp(-t / d)
                   for f, a, d in [(520, .55, .018), (1180, .30, .011),
                                   (2050, .16, .006)])
        # Crisp transient noise.
        noise = rng.uniform(-1, 1) * .55 * math.exp(-t / 0.0035)
        samples[j] += (body + noise) * strength * attack


def _add_brass_impact(samples, at, strength, pitch):
    """Low, warm brass thud for the capture accent."""
    start = int(at * RATE)
    length = int(RATE * 0.22)
    for i in range(length):
        j = start + i
        if j >= len(samples):
            break
        t = i / RATE
        attack = min(1.0, t / 0.002)
        value = sum(a * math.sin(2 * math.pi * f * pitch * t) * math.exp(-t / d)
                    for f, a, d in [(150, .60, .055), (310, .28, .035),
                                    (640, .12, .020)])
        samples[j] += value * strength * attack


def _add_bell_note(samples, at, strength, freq, decay, partials):
    """Warm brass bell tone with inharmonic partials."""
    start = int(at * RATE)
    length = int(RATE * decay * 4.5)
    for i in range(length):
        j = start + i
        if j >= len(samples):
            break
        t = i / RATE
        attack = min(1.0, t / 0.004)
        value = sum(a * math.sin(2 * math.pi * freq * ratio * t)
                    * math.exp(-t / (decay * dscale))
                    for ratio, a, dscale in partials)
        samples[j] += value * strength * attack


def make_capture_vettu():
    """0.32s punchy double wood-snap + low brass impact."""
    samples = [0.0] * int(RATE * 0.32)
    rng = random.Random(4411)
    _add_wood_snap(samples, 0.000, 0.85, 1.00, rng)
    _add_wood_snap(samples, 0.075, 0.70, 1.12, rng)
    _add_brass_impact(samples, 0.010, 0.55, 1.00)
    _write_samples('capture_vettu.wav', samples)


def make_bonus_chime():
    """0.42s warm ascending 2-note brass bell chime."""
    samples = [0.0] * int(RATE * 0.42)
    partials = [(1.0, .60, 1.0), (2.0, .22, .55), (3.0, .10, .35), (4.2, .05, .22)]
    _add_bell_note(samples, 0.000, 0.70, 523.25, 0.16, partials)   # C5
    _add_bell_note(samples, 0.130, 0.75, 659.25, 0.18, partials)   # E5
    _write_samples('bonus_chime.wav', samples)


def make_piece_finish():
    """0.48s bright 3-note brass completion chime."""
    samples = [0.0] * int(RATE * 0.48)
    partials = [(1.0, .58, 1.0), (2.0, .24, .55), (3.0, .12, .35), (4.5, .06, .20)]
    _add_bell_note(samples, 0.000, 0.68, 523.25, 0.14, partials)   # C5
    _add_bell_note(samples, 0.095, 0.72, 659.25, 0.15, partials)   # E5
    _add_bell_note(samples, 0.190, 0.78, 783.99, 0.17, partials)   # G5
    _write_samples('piece_finish.wav', samples)


def make_victory_fanfare():
    """1.15s warm celebratory brass triad arpeggio."""
    samples = [0.0] * int(RATE * 1.15)
    partials = [(1.0, .55, 1.0), (2.0, .26, .60), (3.0, .13, .38),
                (4.0, .07, .25), (5.0, .04, .18)]
    # C major triad arpeggio: C5, E5, G5, then a sustained C6 chord.
    _add_bell_note(samples, 0.000, 0.62, 523.25, 0.20, partials)   # C5
    _add_bell_note(samples, 0.150, 0.66, 659.25, 0.20, partials)   # E5
    _add_bell_note(samples, 0.300, 0.70, 783.99, 0.22, partials)   # G5
    _add_bell_note(samples, 0.450, 0.74, 1046.50, 0.30, partials)  # C6
    # Warm sustained triad underneath the final note.
    _add_bell_note(samples, 0.450, 0.34, 523.25, 0.32, partials)
    _add_bell_note(samples, 0.450, 0.30, 659.25, 0.32, partials)
    _add_bell_note(samples, 0.450, 0.28, 783.99, 0.32, partials)
    _write_samples('victory_fanfare.wav', samples)


make_capture_vettu()
make_bonus_chime()
make_piece_finish()
make_victory_fanfare()