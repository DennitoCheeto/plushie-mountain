"""Music for the raccoon mountain: six looping tunes, soft 8-bit melodies over a band of scrap.
   apt install fluidsynth musescore-general-soundfont ffmpeg; pip install mido numpy scipy
   python3 raccoon_music.py OUT_FOLDER [tune ...]
Built like the music of Frogball: notes as text, own soft square waves, and the ring-out behind the
end is folded onto the start, so the loop has no seam. New here: the percussion is made of scrap."""
import sys, subprocess, random, os, functools
import numpy as np, mido
from scipy.signal import butter, sosfilt
SF = '/usr/share/sounds/sf3/MuseScore_General_Full.sf3'
if not os.path.exists(SF): SF = '/usr/share/sounds/sf3/MuseScore_General.sf3'
SR, TPB = 44100, 480
STEP = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)

def pitch(n):
    return STEP[n[0]] + (1 if '#' in n else -1 if 'b' in n else 0) + 12 * (int(n[-1]) + 1)

# ------------------------------------------------------------------ the 8-bit voices
KIND = dict(  # highest partial (Hz), duty, sustain level, decay (s)
    warm=(2800, .5, .45, .25), rund=(2200, .25, .55, .3), leise=(1800, .25, 0, .1), bass=(2500, 0, .6, .2))

@functools.lru_cache(None)
def tone(kind, p, dur):
    n = int((dur + .12) * SR); t = np.arange(n) / SR; f = 440 * 2 ** ((p - 69) / 12)
    if kind == 'jug':      # blowing over a big bottle: almost a sine, with breath around the note
        vib = 1 + .006 * np.sin(2 * np.pi * 5 * t) * np.clip((t - .15) / .15, 0, 1)
        ph = 2 * np.pi * np.cumsum(f * vib * (1 - .03 * np.exp(-t / .03))) / SR
        r = np.random.default_rng(p); air = sosfilt(butter(2, [f * .8, min(f * 2.6, 6000)], 'band', fs=SR, output='sos'), r.normal(size=n))
        x = np.sin(ph) + .22 * np.sin(2 * ph) + .06 * np.sin(3 * ph) + air * (.12 + .5 * np.exp(-t / .04))
        return (x * np.clip(t / .025, 0, 1) * np.clip((dur + .1 - t) / .1, 0, 1)).astype(np.float32)
    lim, duty, sus, dec = KIND[kind]
    vib = .004 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .18) / .15, 0, 1) if kind in ('warm', 'rund') else 0
    ph = 2 * np.pi * np.cumsum(f * (1 + vib) * np.ones(n)) / SR; x = np.zeros(n); k = 1
    while k * f < lim and k < 60:
        if kind == 'bass':
            if k % 2: x += (-1) ** (k // 2) * np.sin(k * ph) / k ** 2
        else: x += np.sin(np.pi * k * duty) * np.cos(k * ph) / k * (1 - k * f / lim)
        k += 1
    return (x * np.clip(t / .006, 0, 1) * np.clip((dur + .08 - t) / .08, 0, 1) * (sus + (1 - sus) * np.exp(-t / dec))).astype(np.float32)

# ------------------------------------------------------------------ the scrap: struck, shaken and scraped
def struck(parts, dur, click=.2, low=5000, seed=0):
    """parts: (Hz, loudness, decay in s). Metal has partials that do not fit each other."""
    r = np.random.default_rng(seed); n = int(dur * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for f, a, d in parts: x += a * np.sin(2 * np.pi * f * t + r.uniform(0, .6)) * np.exp(-t / d)
    x += click * r.normal(size=n) * np.exp(-t / .006)
    x = sosfilt(butter(2, low, fs=SR, output='sos'), x) * np.clip(t / .001, 0, 1) * np.clip((dur - t) / .02, 0, 1)
    return (x / abs(x).max()).astype(np.float32)

def noise(dur, lo, hi, env, seed=0):
    r = np.random.default_rng(seed); n = int(dur * SR); t = np.arange(n) / SR
    x = sosfilt(butter(2, [lo, hi], 'band', fs=SR, output='sos'), r.normal(size=n)) * env(t) * np.clip((dur - t) / .01, 0, 1)
    return (x / abs(x).max()).astype(np.float32)

@functools.lru_cache(None)
def scrap(name, take):
    q = 1 + (take - 1) * .025; t = np.arange(int(.35 * SR)) / SR      # three takes, each a touch different
    if name == 'bucket':   # an upturned plastic bucket: the kick
        x = np.sin(2 * np.pi * np.cumsum(58 + 95 * np.exp(-t / .028)) / SR) * np.exp(-t / .1)
        k = noise(.35, 300, 1400, lambda t: np.exp(-t / .012), take); return (x + .22 * k[:len(x)]).astype(np.float32)
    if name == 'box':      # a cardboard box: the snare
        a = noise(.2, 350, 3200, lambda t: np.exp(-t / .045), take); b = struck([(205 * q, 1, .05), (330 * q, .5, .035)], .2, .1, 3000, take)
        return .6 * a + .6 * b
    if name == 'can':      # an empty tin can
        return struck([(620 * q, 1, .05), (1010 * q, .6, .04), (1530 * q, .4, .03), (2340 * q, .22, .02)], .25, .25, 4200, take)
    if name == 'can2':     # a bigger, lower one
        return struck([(415 * q, 1, .07), (690 * q, .6, .05), (1120 * q, .35, .035), (1790 * q, .2, .02)], .3, .25, 3600, take)
    if name == 'lid':      # the lid of a trash can
        return struck([(238 * q, .8, .32), (389 * q, .9, .27), (571 * q, .8, .22), (842 * q, .6, .16), (1217 * q, .45, .11), (1753 * q, .3, .08), (2510 * q, .15, .05)], .9, .6, 3800, take)
    if name == 'glass':    # a bottle, tapped with a spoon
        return struck([(1175 * q, 1, .11), (2790 * q, .18, .04)], .4, .08, 4500, take)
    if name == 'glass2':
        return struck([(880 * q, 1, .13), (2110 * q, .2, .05)], .4, .08, 4200, take)
    if name == 'screws':   # a jar of screws, shaken
        return noise(.09, 2600, 6500, lambda t: np.clip(t / .015, 0, 1) * np.exp(-t / .025), take)
    if name == 'ratchet':  # a ratchet wrench: five quick clicks
        x = np.zeros(int(.3 * SR), np.float32); c = struck([(900 * q, 1, .008), (1500 * q, .6, .006)], .05, .4, 4000, take)
        for i in range(5): j = int(i * .034 * SR); x[j:j + len(c)] += c * (.55 + .1 * i)
        return x
    if name == 'pipe':     # a steel pipe on concrete: the factory's hammer
        return struck([(174 * q, 1, .2), (466 * q, .7, .16), (905 * q, .45, .1), (1480 * q, .25, .06)], .7, .5, 3000, take)
    if name == 'spring':   # an old mattress spring
        t = np.arange(int(.5 * SR)) / SR; f = 210 + 150 * t / .5 + 38 * np.sin(2 * np.pi * (15 - 9 * t) * t) * np.exp(-t / .25)
        ph = 2 * np.pi * np.cumsum(f) / SR; x = (np.sin(ph) + .35 * np.sin(2 * ph)) * np.exp(-t / .14) * np.clip(t / .003, 0, 1)
        return x.astype(np.float32)
SCRAP_DB = dict(bucket=-1, box=-3, can=-2, can2=-2, lid=-5, glass=-6, glass2=-5.5, screws=-9, ratchet=-6, pipe=-4, spring=-6)
SCRAP_PAN = dict(can=.34, can2=.42, lid=.62, glass=.7, glass2=.64, screws=.4, ratchet=.28, pipe=.56, spring=.66)
HIT = dict(x=1, o=.6, g=.34)

# ------------------------------------------------------------------ the notes
CH = dict(C='E4 G4 C5', D='F#4 A4 D5', d='F4 A4 D5', E='E4 G#4 B4', e='E4 G4 B4', F='F4 A4 C5', G='G4 B4 D5', A='E4 A4 C#5', a='E4 A4 C5', H='F4 Bb4 D5')
ROOT = dict(C=('C2', 'G2'), D=('D2', 'A2'), d=('D2', 'A2'), E=('E2', 'B2'), e=('E2', 'B2'), F=('F2', 'C3'), G=('G2', 'D3'), A=('A2', 'E2'), a=('A2', 'E2'), H=('Bb1', 'F2'))
# How the bass walks through half a bar: (beat, 'r'oot, 'f'ifth or 'o'ctave, length)
BASS = dict(oompah=[(0, 'r', .7), (1, 'f', .7)], hop=[(0, 'r', .4), (.5, 'r', .3), (1.5, 'f', .4)], gallop=[(0, 'r', .4), (.5, 'r', .2), (.75, 'r', .2), (1, 'f', .4), (1.5, 'r', .4)],
            engine=[(0, 'r', .4), (.5, 'r', .4), (1, 'o', .4), (1.5, 'r', .4)], sneak=[(0, 'r', .8), (1, 'f', .5), (1.5, 'o', .35)], lazy=[(0, 'r', 1.3), (1.5, 'f', .4)])

class Song:
    def __init__(s, bpm, swing, key, seed):
        s.bpm, s.swing, s.key, s.fx, s.midi_n, s.r = bpm, swing, key, [], {}, random.Random(seed)
        s.tunes = {}
    def when(s, t):
        f = t % 1; w = s.swing
        return t - f + (f / .5 * w if f < .5 else w + (f - .5) / .5 * (1 - w))
    def play(s, stem, kind, bar, text, up=0, gate=.86, pan=.5):
        for i, b in enumerate(text.split('|')):
            t = 0.
            for w in b.split():
                q, d = w.split(':'); d = float(d)
                if q != '-': s.fx.append((stem, tone(kind, pitch(q) + up + s.key, round(d * gate * 60 / s.bpm, 4)), (bar + i) * 4 + t, 1, pan))
                t += d
            assert abs(t - 4) < 1e-6, (b, t)
        assert i == 7, (i, text)
    def back(s, bar, chords, bass, stab, arp):
        """stab: beats in half a bar where the blown bottles play the chord. arp: quiet running notes."""
        assert len(chords.split()) == 8, chords
        for i, c in enumerate(chords.split()):
            for h, k in enumerate(c.split('/') * (1 if '/' in c else 2)):
                o = (bar + i) * 4 + h * 2; tri = [pitch(q) + s.key for q in CH[k].split()]; r, f = (pitch(q) + s.key for q in ROOT[k])
                for a, w, d in BASS[bass]: s.fx.append(('bass', tone('bass', dict(r=r, f=f, o=r + 12)[w], round(d * 60 / s.bpm, 4)), o + a, 1, .5))
                for a in stab:
                    for j, q in enumerate(tri): s.fx.append(('jug', tone('jug', q - 12, round(.28 * 60 / s.bpm, 4)), o + a, .5, .3 + .1 * j))
                if arp:
                    for j in range(8): s.fx.append(('arp', tone('leise', (tri + tri[1:2])[j % 4], round(.2 * 60 / s.bpm, 4)), o + j / 4, 1, .68))
                for q in tri: s.midi_n.setdefault('pad', []).append((o, q, 1.95, 60))
    def kit(s, bars, pats):
        for b in bars:
            for name, p in pats.items():
                p = p.replace(' ', ''); assert len(p) in (8, 16), (name, p)
                for i, c in enumerate(p):
                    if c != '.': s.fx.append(('scrap', scrap(name, s.r.randrange(3)), b * 4 + i * 4 / len(p), HIT[c] * s.r.uniform(.88, 1.06) * 10 ** (SCRAP_DB[name] / 20), SCRAP_PAN.get(name, .5)))
    def stem(s, name, n, tmp):
        x = np.zeros((n + 4 * SR, 2), np.float32)
        if name in s.midi_n:
            m = mido.MidiFile(ticks_per_beat=TPB); tr = mido.MidiTrack(); m.tracks.append(tr); tr.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(s.bpm)))
            ev = [(0, 0, mido.Message('program_change', program=89)), (0, 0, mido.Message('control_change', control=91, value=50))]
            for t, p, d, v in s.midi_n[name]: ev += [(t, 2, mido.Message('note_on', note=p, velocity=v)), (t + d, 1, mido.Message('note_off', note=p))]
            last = 0
            for t, _, e in sorted(ev, key=lambda e: e[:2]): q = round(t * TPB); tr.append(e.copy(time=q - last)); last = q
            m.save(tmp + '.mid')
            subprocess.run(['fluidsynth', '-niq', '-g', '0.5', '-r', str(SR), '-T', 'raw', '-O', 's16', '-F', tmp + '.raw', SF, tmp + '.mid'], check=True, capture_output=True)
            y = np.fromfile(tmp + '.raw', '<i2').reshape(-1, 2)[:len(x)] / np.float32(32768); x[:len(y)] = y
            os.remove(tmp + '.raw'); os.remove(tmp + '.mid')
        for st, a, t, g, pan in s.fx:
            if st == name:
                i = round(s.when(t) * 60 / s.bpm * SR); a = a[:len(x) - i]
                x[i:i + len(a), 0] += a * g * (1 - pan); x[i:i + len(a), 1] += a * g * pan
        if name in s.room:     # a little echo, like between the walls of a scrapyard
            d = round(.75 * 60 / s.bpm * SR); w = sosfilt(butter(1, 1500, fs=SR, output='sos'), x, axis=0)
            for k in (1, 2): x[d * k:] += w[:-d * k, ::(-1) ** k] * s.room[name] ** k
        y = x[:n].copy(); y[:4 * SR] += x[n:]      # the ring-out behind the end goes to the start: no seam
        return y
    def render(s, bars, out):
        n = round(bars * 4 * 60 / s.bpm * SR); y = np.zeros((n, 2), np.float32)
        for name, db in s.mix.items():
            x = s.stem(name, n, out + '_' + name); y += x * 10 ** ((db - loud(x)) / 20)
        yy = np.concatenate([y[-SR:], y])          # one second run-up keeps the filters seamless too
        yy = sosfilt(butter(2, 45, 'high', fs=SR, output='sos'), yy, axis=0)
        y = (yy * .5 + sosfilt(butter(1, 5000, fs=SR, output='sos'), yy, axis=0) * .5)[SR:]
        raw = ['-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-']
        r = subprocess.run(['ffmpeg', '-nostats', '-hide_banner', *raw, '-af', 'ebur128', '-f', 'null', '-'], input=y.astype('<f4').tobytes(), capture_output=True).stderr.decode()
        y *= 10 ** ((-17 - float(r.split('I:')[-1].split()[0])) / 20)
        y = np.where(abs(y) > .6, np.sign(y) * (.6 + .35 * np.tanh((abs(y) - .6) / .35)), y)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', *raw, out + '.wav'], input=y.astype('<f4').tobytes(), check=True)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', out + '.wav', '-c:a', 'libvorbis', '-q:a', '5', out + '.ogg'], check=True)
        print(os.path.basename(out), f'{n / SR:.1f} s', flush=True)

def loud(x, gate=.03):
    z = sosfilt(butter(1, 250, 'high', fs=SR, output='sos'), x, axis=0); k = SR // 4
    e = (z[:len(z) // k * k].reshape(-1, k, 2) ** 2).mean((1, 2)); e = e[e >= e.max() * gate]
    return 10 * np.log10(e.mean() + 1e-12)

def band(bpm, swing, key, seed, A, ca, B, cb, C, cc, bass, stab, groove, brk, fill, bass_c=None, lead=('warm', 'rund', 'jug'), mix=None):
    """64 bars: A A B A C A B A. A is the hook, C the break where the scrap comes to the front."""
    s = Song(bpm, swing, key, seed); L = dict(A=A, B=B, C=C); K = dict(A=ca, B=cb, C=cc)
    for i, p in enumerate('AABACABA'):
        o = i * 8; v = lead['ABC'.index(p)]
        s.play('lead' if p != 'C' else 'solo', v, o, L[p], -12, .7 if p == 'C' else .86 if p == 'A' else .92, .46)
        s.back(o, K[p], (bass_c or bass) if p == 'C' else bass, stab if p != 'C' else stab[:1], i in (1, 3, 5, 6, 7) and p != 'C')
        if i in (3, 7): s.play('upper', 'rund', o, A, 0, .75, .62)      # very quiet, an octave above
        if i == 5: s.play('upper', 'jug', o, A, -12, .8, .62)           # the bottles blow along
        g = dict(groove[0]) if i == 0 else {**groove[0], **groove[1]} if p != 'C' else brk
        s.kit(range(o, o + 7), g); s.kit([o + 7], fill)
        if i: s.kit([o], dict(lid='x.......'))                          # a lid opens every new part
    s.room = dict(lead=.16, solo=.28, scrap=.1, jug=.15)
    s.mix = dict(dict(lead=0, solo=0, upper=-13, arp=-15, bass=-10, jug=-11, pad=-16, scrap=-4), **(mix or {}))
    s.score = [L[p] for p in 'ABC'], [K[p] for p in 'ABC']
    return s, 64

def parade():      # title: a cheeky march with tuba-like bass
    A = 'G4:.5 A4:.5 C5:.5 C5:.5 E5:1 C5:1|G5:.5 E5:.5 D#5:.5 E5:.5 C5:1 -:1|A4:.5 C5:.5 F5:.5 F5:.5 A5:1 F5:1|G5:.5 E5:.5 D#5:.5 E5:.5 G4:1 -:1|' \
        'G4:.5 A4:.5 C5:.5 C5:.5 E5:1 G5:1|A5:.5 G5:.5 E5:.5 C#5:.5 E5:1 -:1|F#5:.5 E5:.5 D5:.5 A4:.5 B4:.5 D5:.5 F5:.5 D5:.5|C5:1 C5:.5 B4:.5 C5:1 -:1'
    B = 'E5:1.5 C5:.5 A4:1 C5:1|D5:.5 B4:.5 G#4:.5 B4:.5 E5:2|A5:1.5 E5:.5 C5:1 E5:1|F#5:.5 E5:.5 D5:.5 F#5:.5 A5:2|' \
        'A5:1 F5:.5 C5:.5 A4:1 C5:1|G5:1 E5:.5 C5:.5 G4:1 C5:1|F#5:.5 F#5:.5 E5:.5 D5:.5 A4:1 D5:1|G5:1 D5:1 B4:1 -:1'
    c = 'C5:.5 -:.5 C5:.5 A4:.5 C5:1 -:1|C5:.5 -:.5 C5:.5 G4:.5 C5:1 -:1|'
    C = c + 'C5:.5 C5:.5 F5:.5 A5:.5 G5:.5 F5:.5 C5:1|E5:2 -:2|' + c + 'D5:.5 F5:.5 A5:.5 F5:.5 G5:.5 F5:.5 D5:.5 B4:.5|C5:2 -:2'
    return band(112, .62, 0, 11, A, 'C C F C C A D/G C', B, 'a E a D F C D G', C, 'F C F C F C d/G C', 'oompah', (1,),
                (dict(bucket='x...x...', box='..x...x.', screws='o.ogo.og'), dict(can='...o..o.', glass='.......o')),
                dict(bucket='x...x...', can='..xo..x.', can2='.....o.o', glass='...o...x', glass2='......o.', screws='o.o.o.o.'),
                dict(bucket='x...x...', box='..x.....', can='....x.o.', can2='.....x.o', spring='......x.'))

def hop():         # era 1: the first raccoons, by hand
    A = 'A4:.5 E5:.5 -:.5 E5:.5 D5:.5 E5:.5 C5:1|A4:.5 C5:.5 -:.5 C5:.5 B4:.5 C5:.5 A4:1|D5:.5 A5:.5 -:.5 A5:.5 G5:.5 A5:.5 F5:1|E5:.5 D5:.5 C5:.5 B4:.5 A4:1 -:1|' \
        'F5:.5 C5:.5 -:.5 C5:.5 A4:.5 C5:.5 F5:1|G5:.5 D5:.5 -:.5 D5:.5 B4:.5 D5:.5 G5:1|E5:.5 E5:.5 D5:.5 C5:.5 B4:.5 G#4:.5 B4:.5 E5:.5|A4:1 -:.5 E4:.5 A4:1 -:1'
    B = 'G5:1.5 E5:.5 C5:1 E5:1|D5:1.5 B4:.5 G4:2|F5:1.5 D5:.5 A4:1 D5:1|E5:3 -:1|G5:1.5 E5:.5 C5:1 G5:1|B5:1 A5:.5 G5:.5 D5:2|A5:.5 G5:.5 F5:.5 E5:.5 F5:1 A5:1|G#5:1 E5:1 B4:1 -:1'
    C = 'A4:.5 A4:.5 C5:.5 A4:.5 E5:1 -:1|G4:.5 G4:.5 B4:.5 G4:.5 D5:1 -:1|F4:.5 F4:.5 A4:.5 F4:.5 C5:1 -:1|E4:.5 G#4:.5 B4:.5 D5:.5 E5:1 -:1|' \
        'A4:.5 C5:.5 E5:.5 A5:.5 G5:.5 E5:.5 C5:1|G4:.5 B4:.5 D5:.5 G5:.5 F5:.5 D5:.5 B4:1|A5:.5 G5:.5 F5:.5 C5:.5 A4:1 C5:1|B4:.5 C5:.5 B4:.5 G#4:.5 E4:1 -:1'
    return band(120, .58, 0, 12, A, 'a a d a F G a/E a', B, 'C G d a C G F E', C, 'a G F E a G F E', 'hop', (1,),
                (dict(bucket='x..x....', can='..x...x.', screws='o.o.o.o.'), dict(box='..o...x.', can2='.....o.o', glass='...o....')),
                dict(bucket='x..x....', can='x.o.x.o.', can2='...o.x.o', box='......x.', glass='.......o'),
                dict(bucket='x..x....', can='..x.xo..', can2='......xo', ratchet='x.......'))

def rattle():      # era 2: the workshop
    a = 'C5:.5 C5:.25 C5:.25 E5:.5 G5:.5 E5:1 C5:1|'
    A = a + 'D5:.5 D5:.25 D5:.25 F5:.5 D5:.5 Bb4:1 -:1|C5:.5 C5:.25 C5:.25 F5:.5 A5:.5 F5:1 C5:1|E5:.5 D5:.5 C5:.5 D5:.5 E5:1 -:1|' + a + \
        'D5:.5 F5:.5 Bb5:.5 A5:.5 F5:1 D5:1|C5:.5 A5:.5 F5:.5 C5:.5 D5:.5 G5:.5 F5:.5 D5:.5|C5:1 G4:.5 Bb4:.5 C5:1 -:1'
    B = 'E5:1 A5:1.5 G5:.5 E5:1|F5:1 C5:1.5 D5:.5 F5:1|E5:1 G5:1.5 E5:.5 C5:1|D5:3 -:1|E5:1 A5:1.5 B5:.5 C6:1|A5:1 F5:1.5 E5:.5 C5:1|D5:.5 F5:.5 A5:.5 F5:.5 D5:1 F5:1|G5:2 D5:1 B4:1'
    c = 'C5:.5 -:1.5 C5:.5 E5:.5 -:1|C5:.5 -:1.5 G4:.5 Bb4:.5 -:1|'
    C = c + 'F5:.5 -:1.5 F5:.5 A5:.5 -:1|F5:.5 -:1.5 C5:.5 Eb5:.5 -:1|' + c + 'G4:.5 B4:.5 D5:.5 F5:.5 G5:1 D5:1|C5:1 -:3'
    return band(128, .5, -2, 13, A, 'C H F C C H F/G C', B, 'a F C G a F d G', C, 'C C F F C C G C', 'gallop', (.5, 1.5),
                (dict(bucket='x.......x.o.....', box='....x.......x...', screws='o.ggo.ggo.ggo.gg'), dict(can='......o.....o.o.', ratchet='..............o.')),
                dict(bucket='x.....x.x.......', box='....x.......x...', can='..o.o.x...o.o.xo', can2='.......o.o......', ratchet='............x...', screws='o.g.o.g.o.g.o.g.'),
                dict(bucket='x.......x.......', box='....x...x.x.xoxo', can='........o.o.....', ratchet='x...............', spring='............x...'))

def stomp():       # era 3: the factory runs
    a = 'A4:.75 A4:.75 C5:.5 D5:.5 D#5:.5 E5:1|'
    A = a + 'G5:.75 E5:.75 D5:.5 C5:.5 D5:.5 A4:1|A4:.75 A4:.75 C5:.5 F5:.5 E5:.5 C5:1|B4:.75 D5:.75 G5:.5 F5:.5 D5:.5 B4:1|' + a + \
        'A5:.75 G5:.75 E5:.5 C5:.5 D5:.5 E5:1|F5:.5 E5:.5 D5:.5 F5:.5 A5:.5 F5:.5 D5:1|E5:.5 D5:.5 B4:.5 G#4:.5 A4:1 -:1'
    B = 'C5:1 F5:1 A5:1.5 G5:.5|G5:1 D5:1 B4:2|C5:1 E5:1 A5:1.5 B5:.5|G5:3 -:1|A5:1 G5:.5 F5:.5 C5:1 F5:1|B5:1 A5:.5 G5:.5 D5:1 G5:1|G#5:1.5 E5:.5 B4:1 D5:1|E5:2 B4:1 -:1'
    c = 'D5:.5 D5:.5 -:.5 F5:.5 D5:1 A4:1|'
    C = c + 'C5:.5 C5:.5 -:.5 E5:.5 C5:1 A4:1|D5:.5 D5:.5 -:.5 F5:.5 A5:1 F5:1|E5:2 -:2|' + c + 'C5:.5 C5:.5 -:.5 E5:.5 A5:1 E5:1|E5:.5 D5:.5 B4:.5 D5:.5 E5:.5 D5:.5 B4:1|G#4:1 B4:1 E5:1 -:1'
    return band(132, .5, -2, 14, A, 'a a F G a a d E/a', B, 'F G a C F G E E', C, 'd a d a d a E E', 'engine', (1.5,),
                (dict(bucket='x...x...x...x...', pipe='....o.......x...', screws='o.g.o.g.o.g.o.g.'), dict(box='....x.......x...', can='..o...o...o...oo')),
                dict(bucket='x...x...x...x...', pipe='....x.......x..o', can='x..o..o.x..o..o.', can2='..o.......o...o.', ratchet='........o.......'),
                dict(bucket='x...x...x...x...', pipe='x.......x.......', box='....x.......xoxx', lid='............o...'), mix=dict(bass=-9))

def shaft():       # the pit: tiptoeing down with a lamp
    A = '-:.5 A4:.5 C5:.5 E5:.5 D#5:1 E5:1|-:.5 E5:.5 D5:.5 C5:.5 A4:1 -:1|-:.5 D5:.5 F5:.5 A5:.5 G#5:1 A5:1|-:.5 E5:.5 C5:.5 B4:.5 A4:1 -:1|' \
        '-:.5 F5:.5 A5:.5 F5:.5 C5:1 A4:1|-:.5 E5:.5 G#5:.5 E5:.5 B4:1 G#4:1|A4:.5 C5:.5 E5:.5 C5:.5 D5:.5 F5:.5 D5:1|B4:.5 G#4:.5 E4:.5 G#4:.5 A4:1 -:1'
    B = 'E5:1.5 G5:.5 E5:1 C5:1|D5:1.5 G5:.5 D5:1 B4:1|C5:1.5 E5:.5 A5:1 E5:1|B4:3 -:1|A5:1.5 F5:.5 C5:1 F5:1|G5:1.5 E5:.5 C5:1 E5:1|F5:.5 E5:.5 D5:.5 A4:.5 D5:1 F5:1|E5:2 G#4:1 B4:1'
    C = 'A4:.5 -:.5 A4:.5 -:.5 C5:.5 B4:.5 A4:1|A4:.5 -:.5 A4:.5 -:.5 E5:1 -:1|D5:.5 -:.5 D5:.5 -:.5 F5:.5 E5:.5 D5:1|D5:.5 -:.5 D5:.5 -:.5 A5:1 -:1|' \
        'C5:.5 -:.5 C5:.5 -:.5 F5:.5 E5:.5 C5:1|E5:.5 D5:.5 C5:.5 B4:.5 A4:1 -:1|G#4:.5 B4:.5 D5:.5 B4:.5 E5:1 D5:1|B4:1 G#4:1 E4:1 -:1'
    return band(100, .62, -2, 15, A, 'a a d a F E a/d E/a', B, 'C G a E F C d E', C, 'a a d d F a E E', 'sneak', (1.5,),
                (dict(bucket='x...o...', can2='..o...o.', screws='g.ggg.gg'), dict(glass2='...o....', glass='.......o', box='......o.')),
                dict(bucket='x...x...', glass2='..o..o..', glass='...x...o', can2='......x.'),
                dict(bucket='x...x...', can2='..x.....', glass='....x.o.', glass2='.....x.o', ratchet='x.......'), lead=('rund', 'warm', 'jug'))

def snack():       # quiet: the skill tree, menus, a break
    A = 'E5:1 G5:.5 E5:.5 D5:1 C5:1|A4:1 C5:.5 D5:.5 E5:2|F5:1 A5:.5 F5:.5 E5:1 C5:1|D5:3 -:1|E5:1 G5:.5 E5:.5 D5:1 C5:1|A5:1 G5:.5 E5:.5 C5:2|D5:.5 F5:.5 A5:.5 F5:.5 D5:1 B4:1|C5:3 -:1'
    B = 'A4:.5 C5:.5 F5:1 E5:.5 F5:.5 C5:1|G4:.5 C5:.5 E5:1 D5:.5 E5:.5 G4:1|A4:.5 C5:.5 F5:1 A5:.5 G5:.5 F5:1|E5:3 -:1|A5:1 F5:.5 A5:.5 C5:1 F5:1|G5:1 E5:.5 G5:.5 B4:1 E5:1|F5:1 D5:.5 F5:.5 A4:1 D5:1|G4:.5 B4:.5 D5:.5 F5:.5 D5:2'
    C = 'C5:1.5 B4:.5 A4:2|B4:1.5 A4:.5 G4:2|A4:1.5 C5:.5 F5:2|E5:2 C5:2|D5:1.5 E5:.5 F5:2|E5:1.5 D5:.5 C5:2|F#5:1 E5:.5 D5:.5 A4:1 D5:1|D5:2 B4:2'
    return band(88, .6, 0, 16, A, 'C a F G C a d/G C', B, 'F C F C F e d G', C, 'a e F C d a D G', 'lazy', (1,),
                (dict(bucket='x....o..', screws='g.g.g.g.'), dict(box='..o...o.', glass2='.......o')),
                dict(bucket='x....o..', glass2='..o.....', glass='......o.', screws='g.ggg.gg'),
                dict(bucket='x.......', can='....o...', can2='......o.', glass='.......g'), mix=dict(scrap=-7, pad=-13))

ALL = dict(trash_can_parade=parade, tin_can_hop=hop, workshop_rattle=rattle, factory_stomp=stomp, down_the_shaft=shaft, midnight_snack=snack)
if __name__ == '__main__':
    for n in sys.argv[2:] or ALL:
        s, bars = ALL[n](); s.render(bars, os.path.join(sys.argv[1], n))
