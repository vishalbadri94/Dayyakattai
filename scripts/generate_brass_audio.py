"""Generate original, damped metal-contact effects; no external recordings."""
from pathlib import Path
import math, random, struct, wave

RATE = 44100
ROOT = Path(__file__).resolve().parents[1] / 'daayakattai_app/assets/audio'
ROOT.mkdir(parents=True, exist_ok=True)

def write(name, duration, impacts, metal=True):
    samples = [0.0] * int(RATE * duration)
    rng = random.Random(2031)
    for at, strength, pitch in impacts:
        for i in range(int(RATE * (.36 if metal else .15))):
            j = int(at * RATE) + i
            if j >= len(samples): break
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
    peak = max(abs(x) for x in samples) or 1
    scale = min(1.0, .82 / peak)
    with wave.open(str(ROOT / name), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x * scale)) * 32767)) for x in samples))

# Same 1.3-second timeline as the visual hand toss: shake, release, contacts, settle.
write('brass_toss.wav', 1.38, [
    (.035, .14, 1.04), (.110, .18, .97),
    (.442, .85, 1.00), (.494, .70, 1.09),
    (.702, .48, .97), (.793, .39, 1.05),
    (.923, .26, 1.00), (1.014, .18, 1.08),
    (1.118, .10, .98), (1.183, .06, 1.02)])
write('piece_tap.wav', .16, [(0, .5, 1)], metal=False)
