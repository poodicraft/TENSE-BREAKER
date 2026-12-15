"""Chiptune synthesizer: renders every music track and sound effect.

Music is written as melody text + chord progressions; bass, arpeggios and
drums are arranged automatically in a style chosen per track.
Output: OGG (music, via ffmpeg) and WAV (sound effects).
"""
import os
import re
import subprocess
import wave
import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), '..')
MUS = os.path.join(ROOT, 'assets', 'audio', 'music')
SFX = os.path.join(ROOT, 'assets', 'audio', 'sfx')
os.makedirs(MUS, exist_ok=True)
os.makedirs(SFX, exist_ok=True)
SR = 32000
RNG = np.random.default_rng(7)

NOTE_IDX = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def note_freq(n):
    m = re.fullmatch(r'([A-G])([#b]?)(-?\d)', n)
    if not m:
        raise ValueError(n)
    semi = NOTE_IDX[m.group(1)] + {'#': 1, 'b': -1, '': 0}[m.group(2)]
    octave = int(m.group(3))
    midi = 12 * (octave + 1) + semi
    return 440.0 * 2 ** ((midi - 69) / 12), midi


def midi_freq(m):
    return 440.0 * 2 ** ((m - 69) / 12)


# ---------------------------------------------------------------- oscillators
def osc(kind, freq, n, duty=0.5, vib=0.0, vib_rate=5.5, slide=None):
    t = np.arange(n) / SR
    if slide is not None:
        f = np.linspace(freq, slide, n)
    else:
        f = np.full(n, freq, dtype=np.float64)
    if vib:
        delay = np.clip((t - 0.12) * 4, 0, 1)
        f = f * (1 + vib * delay * np.sin(2 * np.pi * vib_rate * t))
    ph = np.cumsum(f) / SR
    ph = ph - np.floor(ph)
    if kind == 'square':
        return np.where(ph < duty, 1.0, -1.0)
    if kind == 'tri':
        return 4 * np.abs(ph - 0.5) - 1
    if kind == 'saw':
        return 2 * ph - 1
    if kind == 'sine':
        return np.sin(2 * np.pi * ph)
    if kind == 'noise':
        return RNG.uniform(-1, 1, n)
    raise ValueError(kind)


def env(n, a=0.005, d=0.08, s=0.6, r=0.05):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na)
    nd2 = min(nd, max(0, n - na))
    e[na:na + nd2] = np.linspace(1, s, nd2)
    nr = min(nr, n)
    if nr > 0:
        e[n - nr:] *= np.linspace(1, 0, nr)
    return e


# ---------------------------------------------------------------- music
def parse_melody(text):
    """'E5:2 G5:2 | r:4 ...' -> list of bars, each list of (note or None, len16)."""
    bars = []
    for bar in text.strip().split('|'):
        items = []
        total = 0
        for tok in bar.split():
            name, _, ln = tok.partition(':')
            ln = int(ln) if ln else 2
            items.append((None if name == 'r' else name, ln))
            total += ln
        if total != 16:
            raise ValueError(f'bar has {total} sixteenths: {bar}')
        bars.append(items)
    return bars


CHORD_TYPES = {'': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'maj7': [0, 4, 7, 11], 'm7': [0, 3, 7, 10]}


def parse_chord(sym):
    m = re.fullmatch(r'([A-G][#b]?)(.*)', sym)
    root = m.group(1)
    q = m.group(2)
    _, midi = note_freq(root + '3')
    return midi, CHORD_TYPES[q]


def add(buf, start, sig):
    end = min(len(buf), start + len(sig))
    if end > start:
        buf[start:end] += sig[:end - start]


def drum(kind, n=None):
    if kind == 'kick':
        n = n or int(0.16 * SR)
        t = np.arange(n) / SR
        f = 120 * np.exp(-t * 30) + 45
        ph = np.cumsum(f) / SR
        return np.sin(2 * np.pi * ph) * np.exp(-t * 18) * 1.0
    if kind == 'snare':
        n = n or int(0.14 * SR)
        t = np.arange(n) / SR
        return (RNG.uniform(-1, 1, n) * 0.7 + np.sin(2 * np.pi * 190 * t) * 0.4) * np.exp(-t * 22)
    if kind == 'hat':
        n = n or int(0.045 * SR)
        t = np.arange(n) / SR
        x = RNG.uniform(-1, 1, n)
        x = np.diff(np.concatenate([[0], x]))  # brighter
        return x * np.exp(-t * 70) * 0.5
    raise ValueError(kind)


STYLES = {
    # bass: pattern of (step16, chord-degree index, octave shift, len16)
    'bounce': dict(bass=[(0, 0, 0, 2), (4, 2, 0, 2), (8, 0, 0, 2), (12, 2, 0, 2)],
                   drums={'kick': [0, 8], 'snare': [4, 12], 'hat': [2, 6, 10, 14]}),
    'drive': dict(bass=[(i, 0, (12 if i % 4 == 2 else 0), 2) for i in range(0, 16, 2)],
                  drums={'kick': [0, 4, 8, 12], 'snare': [4, 12], 'hat': list(range(2, 16, 4))}),
    'march': dict(bass=[(0, 0, 0, 4), (4, 1, 0, 4), (8, 2, 0, 4), (12, 1, 0, 4)],
                  drums={'kick': [0, 8], 'snare': [12], 'hat': [4]}),
    'float': dict(bass=[(0, 0, 0, 8), (8, 2, 0, 6), (14, 1, 0, 2)],
                  drums={'kick': [0], 'snare': [8], 'hat': [4, 12]}),
    'battle': dict(bass=[(i, 0, (12 if i % 8 == 6 else 0), 1) for i in range(16)],
                   drums={'kick': [0, 3, 6, 8, 11, 14], 'snare': [4, 12], 'hat': list(range(0, 16, 2))}),
    'calm': dict(bass=[(0, 0, 0, 8), (8, 2, 0, 8)],
                 drums={'kick': [0], 'snare': [], 'hat': [8]}),
}


def render_track(name, bpm, chords, melody, style, lead='square', lead_duty=0.25, arp_duty=0.125,
                 arp_vol=0.10, lead_vol=0.22, bass_vol=0.30, drum_vol=0.35, echo=0.0, loop=True,
                 arp_rate=1, pad=False, lead_oct=0):
    bars = parse_melody(melody)
    assert len(bars) == len(chords), (name, len(bars), len(chords))
    step = 60.0 / bpm / 4
    nstep = int(step * SR)
    total = nstep * 16 * len(bars)
    tail = int(2.5 * SR)
    L = np.zeros(total + tail)
    st = STYLES[style]
    for b, (bar, chord) in enumerate(zip(bars, chords)):
        base = b * 16 * nstep
        root, iv = parse_chord(chord)
        # lead
        pos = 0
        for note, ln in bar:
            if note:
                f, _ = note_freq(note)
                f *= 2 ** lead_oct
                n = ln * nstep
                sig = osc(lead, f, n, duty=lead_duty, vib=0.006 if ln >= 4 else 0.0)
                sig *= env(n, 0.004, 0.06, 0.65, min(0.06, n / SR * 0.3)) * lead_vol
                add(L, base + pos * nstep, sig)
                if echo:
                    add(L, base + pos * nstep + int(step * 3 * SR), sig * echo)
                    add(L, base + pos * nstep + int(step * 6 * SR), sig * echo * 0.5)
            pos += ln
        # arpeggio
        tones = [root + 12 + i for i in iv] + [root + 24]
        for s in range(0, 16, arp_rate):
            m = tones[(s // arp_rate) % len(tones)]
            n = nstep * arp_rate
            sig = osc('square', midi_freq(m), n, duty=arp_duty) * env(n, 0.002, 0.04, 0.3, 0.02) * arp_vol
            add(L, base + s * nstep, sig)
        if pad:
            n = 16 * nstep
            for i in iv[:3]:
                sig = osc('saw', midi_freq(root + 12 + i), n) * env(n, 0.3, 0.2, 0.8, 0.3) * 0.035
                add(L, base, sig)
        # bass
        for (s, deg, octs, ln) in st['bass']:
            m = root - 12 + iv[deg % len(iv)] + octs
            n = ln * nstep
            sig = osc('tri', midi_freq(m), n) * env(n, 0.003, 0.05, 0.8, 0.02) * bass_vol
            add(L, base + s * nstep, sig)
        # drums
        for kind, steps in st['drums'].items():
            for s in steps:
                vol = drum_vol * (0.55 if kind == 'hat' else 1.0)
                add(L, base + s * nstep, drum(kind) * vol)
    if loop:
        L[:tail] += L[total:total + tail]
        L = L[:total]
    else:
        L = L[:total + int(1.5 * SR)]
        fade = int(0.8 * SR)
        L[-fade:] *= np.linspace(1, 0, fade)
    return L


def save_ogg(sig, name):
    peak = np.max(np.abs(sig)) or 1
    sig = np.tanh(sig / peak * 1.3) * 0.85
    wav_path = os.path.join(MUS, name + '.wav')
    write_wav(wav_path, sig)
    ogg_path = os.path.join(MUS, name + '.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav_path, '-c:a', 'libvorbis', '-q:a', '4', ogg_path],
                   check=True)
    os.remove(wav_path)


def write_wav(path, sig):
    data = (np.clip(sig, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def build_music():
    save_ogg(render_track('menu', 96, ['Am', 'F', 'C', 'G', 'Am', 'F', 'G', 'E'], """
        E5:4 A5:4 B5:4 C6:4 | A5:8 F5:8 | G5:4 E5:4 C5:4 E5:4 | D5:8 G5:8 |
        E5:4 A5:4 B5:4 C6:4 | D6:4 C6:4 A5:8 | B5:4 A5:4 G5:4 D5:4 | E5:12 G#5:4""",
        'float', lead='square', lead_duty=0.5, lead_vol=0.18, echo=0.35, pad=True, arp_rate=1), 'menu')

    save_ogg(render_track('map', 112, ['F', 'C', 'Dm', 'Bb', 'F', 'C', 'Bb', 'C'], """
        C5:2 F5:2 A5:4 G5:2 F5:2 C5:4 | E5:2 G5:2 C6:4 B5:2 G5:2 E5:4 |
        F5:2 A5:2 D6:4 C6:2 A5:2 F5:4 | D5:4 F5:4 Bb5:4 A5:4 |
        A5:4 C6:4 A5:2 G5:2 F5:4 | G5:4 E5:4 C5:8 |
        D5:2 F5:2 Bb5:4 A5:2 G5:2 F5:4 | E5:4 G5:4 C6:8""",
        'bounce', lead_duty=0.25, arp_rate=2), 'map')

    save_ogg(render_track('world1', 132, ['C', 'G', 'Am', 'F', 'C', 'G', 'F', 'G',
                                          'F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'C'], """
        E5:2 G5:2 C6:4 G5:2 E5:2 G5:4 | D5:2 G5:2 B5:4 A5:2 G5:2 D5:4 |
        C5:2 E5:2 A5:4 G5:2 E5:2 C5:4 | F5:4 E5:2 D5:2 C5:4 r:4 |
        E5:2 G5:2 C6:4 D6:2 C6:2 G5:4 | B5:2 A5:2 G5:4 D5:2 E5:2 G5:4 |
        A5:4 G5:2 F5:2 E5:2 D5:2 C5:4 | D5:4 B4:4 G4:4 r:4 |
        A5:2 A5:2 C6:2 A5:2 G5:4 F5:4 | G5:2 G5:2 B5:2 G5:2 F5:4 D5:4 |
        E5:2 G5:2 B5:4 A5:2 G5:2 E5:4 | A5:6 G5:2 E5:4 C5:4 |
        F5:2 A5:2 C6:4 A5:2 F5:2 A5:4 | G5:2 B5:2 D6:4 B5:2 G5:2 B5:4 |
        C6:4 G5:4 E5:4 G5:4 | C6:8 r:8""",
        'bounce', lead_duty=0.25, arp_rate=2, arp_vol=0.08), 'world1')

    save_ogg(render_track('world2', 120, ['Am', 'F', 'C', 'G', 'Am', 'F', 'C', 'E',
                                          'Dm', 'Am', 'F', 'G', 'Dm', 'Am', 'F', 'E'], """
        A4:4 C5:4 E5:6 D5:2 | C5:4 A4:4 F4:8 | G4:4 C5:4 E5:4 G5:4 | F5:2 E5:2 D5:4 B4:8 |
        A5:4 G5:4 E5:6 C5:2 | D5:4 C5:4 A4:8 | E5:4 G5:4 C6:4 B5:4 | G#5:8 E5:8 |
        F5:2 E5:2 D5:4 A4:4 D5:4 | E5:2 D5:2 C5:4 A4:8 | C5:2 D5:2 F5:4 A5:4 G5:4 | B5:4 A5:2 G5:2 D5:8 |
        D5:4 F5:4 A5:6 G5:2 | E5:4 C5:4 A4:8 | F5:4 A5:4 C6:4 A5:4 | G#5:4 B5:4 E6:8""",
        'drive', lead='saw', lead_vol=0.16, arp_rate=1, arp_vol=0.09, echo=0.3, pad=True), 'world2')

    save_ogg(render_track('world3', 100, ['Dm', 'C', 'Bb', 'A', 'Dm', 'C', 'Bb', 'A',
                                          'F', 'C', 'Dm', 'A', 'Bb', 'C', 'Dm', 'Dm'], """
        D5:4 F5:4 A5:6 G5:2 | E5:4 G5:4 C5:8 | D5:4 F5:2 E5:2 D5:4 Bb4:4 | C#5:8 A4:8 |
        D5:2 E5:2 F5:4 A5:4 D6:4 | C6:4 Bb5:2 A5:2 G5:8 | F5:4 G5:2 F5:2 D5:4 F5:4 | E5:8 C#5:4 A4:4 |
        A5:4 C6:4 A5:4 F5:4 | G5:4 E5:4 C5:8 | F5:4 E5:4 D5:4 A4:4 | C#5:4 E5:4 A5:8 |
        D6:4 C6:4 Bb5:4 A5:4 | G5:4 A5:2 G5:2 E5:8 | F5:4 E5:4 D5:4 C#5:4 | D5:12 r:4""",
        'march', lead='tri', lead_vol=0.32, arp_rate=1, arp_vol=0.07, arp_duty=0.25, echo=0.25), 'world3')

    save_ogg(render_track('world4', 112, ['F', 'Em', 'Dm', 'G', 'F', 'Em', 'Dm', 'G',
                                          'Am', 'F', 'G', 'C', 'Am', 'F', 'Dm', 'G'], """
        A5:4 C6:4 E6:6 D6:2 | B5:4 G5:4 E5:8 | F5:4 A5:4 D6:4 C6:4 | B5:8 G5:4 D5:4 |
        C6:2 A5:2 F5:4 A5:4 C6:4 | E6:6 D6:2 B5:8 | A5:4 F5:4 D5:4 F5:4 | G5:12 r:4 |
        E5:4 A5:4 C6:6 B5:2 | A5:4 F5:4 C5:8 | D5:4 G5:4 B5:6 A5:2 | G5:8 E5:8 |
        A5:2 B5:2 C6:4 E6:4 C6:4 | A5:4 C6:4 F6:8 | F6:4 E6:4 D6:4 A5:4 | B5:8 D6:8""",
        'float', lead='sine', lead_vol=0.26, lead_oct=-1, arp_rate=1, arp_vol=0.08, echo=0.45, pad=True), 'world4')

    save_ogg(render_track('boss', 152, ['Em', 'Em', 'C', 'D', 'Em', 'Em', 'C', 'B'], """
        E5:2 E5:2 G5:2 E5:2 B5:4 A5:4 | G5:2 F#5:2 E5:2 D5:2 E5:8 |
        E5:2 E5:2 G5:2 C6:2 B5:4 G5:4 | A5:2 F#5:2 D5:4 F#5:4 A5:4 |
        B5:4 E6:4 D6:2 B5:2 G5:4 | A5:2 G5:2 F#5:2 G5:2 E5:8 |
        C6:4 B5:4 G5:4 E5:4 | D#5:4 F#5:4 B5:8""",
        'battle', lead_duty=0.25, arp_rate=1, arp_vol=0.08), 'boss')

    save_ogg(render_track('final_boss', 160, ['Cm', 'Ab', 'Bb', 'G', 'Cm', 'Ab', 'Fm', 'G'], """
        C5:2 Eb5:2 G5:2 C6:2 Bb5:4 G5:4 | Ab5:4 G5:2 F5:2 Eb5:4 C5:4 |
        D5:2 F5:2 Bb5:4 Ab5:2 G5:2 F5:4 | G5:4 B5:4 D6:8 |
        C6:2 C6:2 Bb5:2 G5:2 Eb5:4 G5:4 | Ab5:2 Bb5:2 C6:4 Eb6:4 C6:4 |
        F5:2 Ab5:2 C6:4 Bb5:2 Ab5:2 F5:4 | G5:4 D5:4 B4:4 G4:4""",
        'battle', lead='saw', lead_vol=0.17, arp_rate=1, arp_vol=0.09, pad=True), 'final_boss')

    save_ogg(render_track('ending', 90, ['C', 'Am', 'F', 'G', 'C', 'Am', 'F', 'G'], """
        E5:4 D5:4 C5:4 G5:4 | A5:8 E5:8 | F5:4 G5:4 A5:4 C6:4 | B5:8 G5:8 |
        C6:4 B5:4 A5:4 G5:4 | E5:4 A5:4 C6:8 | A5:4 G5:4 F5:4 D5:4 | G5:8 B5:4 D6:4""",
        'calm', lead='square', lead_duty=0.5, lead_vol=0.16, echo=0.4, pad=True, arp_rate=2), 'ending')

    # one-shot jingles
    save_ogg(render_track('clear', 140, ['C', 'G'], """
        C5:2 E5:2 G5:2 C6:2 E6:2 G6:6 | F6:2 D6:2 B5:2 G5:2 C6:8""",
        'bounce', lead_duty=0.5, arp_rate=1, loop=False), 'jingle_clear')
    save_ogg(render_track('victory', 120, ['C', 'F', 'G', 'C'], """
        G5:2 G5:2 G5:2 C6:10 | A5:2 A5:2 A5:2 F6:10 | D6:2 E6:2 F6:2 D6:2 B5:4 G5:4 | C6:16""",
        'march', lead_duty=0.5, arp_rate=1, loop=False, pad=True), 'jingle_victory')
    save_ogg(render_track('gameover', 80, ['Am', 'E'], """
        E5:4 C5:4 A4:4 E4:4 | F4:4 E4:4 G#4:8""",
        'calm', lead='tri', lead_vol=0.35, arp_rate=2, loop=False), 'jingle_gameover')


# ---------------------------------------------------------------- sfx
def sfx(name, sig, vol=0.8):
    peak = np.max(np.abs(sig)) or 1
    write_wav(os.path.join(SFX, name + '.wav'), sig / peak * vol)


def tone_seq(notes, dur, kind='square', duty=0.5, gap=0.0, decay=8):
    out = []
    for m in notes:
        n = int(dur * SR)
        t = np.arange(n) / SR
        out.append(osc(kind, midi_freq(m), n, duty=duty) * np.exp(-t * decay))
        if gap:
            out.append(np.zeros(int(gap * SR)))
    return np.concatenate(out)


def build_sfx():
    n = int(0.16 * SR)
    t = np.arange(n) / SR
    sfx('jump', osc('square', 280, n, 0.25, slide=640) * np.exp(-t * 14), 0.5)
    n = int(0.18 * SR)
    t = np.arange(n) / SR
    sfx('double_jump', osc('square', 420, n, 0.125, slide=900) * np.exp(-t * 12), 0.5)
    sfx('coin', np.concatenate([tone_seq([83], 0.05, duty=0.5, decay=4), tone_seq([88], 0.22, duty=0.5, decay=12)]), 0.5)
    sfx('shard', tone_seq([72, 76, 79, 84, 88, 91], 0.06, duty=0.25, decay=6), 0.55)
    sfx('heart', tone_seq([67, 71, 74, 79], 0.07, kind='tri', decay=5), 0.7)
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    sfx('hurt', (osc('square', 300, n, 0.5, slide=90) * 0.6 + osc('noise', 0, n) * 0.4) * np.exp(-t * 8), 0.6)
    n = int(0.15 * SR)
    t = np.arange(n) / SR
    sfx('stomp', (osc('square', 520, n, 0.5, slide=120) * 0.7 + osc('noise', 0, n) * 0.3) * np.exp(-t * 18), 0.6)
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    sfx('enemy_die', osc('noise', 0, n) * np.exp(-t * 12) + osc('square', 200, n, 0.5, slide=40) * np.exp(-t * 10) * 0.5, 0.55)
    sfx('correct', tone_seq([72, 76, 79, 84], 0.09, duty=0.25, decay=5), 0.6)
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    sfx('wrong', (osc('square', 180, n, 0.5, slide=110) + osc('square', 186, n, 0.5, slide=113)) * np.exp(-t * 4), 0.5)
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    sfx('door', osc('noise', 0, n) * np.exp(-t * 5) * 0.5 + osc('tri', 70, n, slide=50) * np.exp(-t * 4), 0.6)
    sfx('checkpoint', tone_seq([67, 72, 76, 79, 84], 0.07, kind='tri', decay=4), 0.7)
    sfx('select', tone_seq([84], 0.04, duty=0.25, decay=30), 0.3)
    sfx('confirm', tone_seq([76, 84], 0.06, duty=0.25, decay=12), 0.4)
    sfx('back', tone_seq([76, 69], 0.06, duty=0.25, decay=12), 0.4)
    sfx('pause', tone_seq([79, 72], 0.07, kind='tri', decay=10), 0.5)
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    sfx('boss_hit', (osc('noise', 0, n) * 0.6 + osc('square', 160, n, 0.5, slide=50)) * np.exp(-t * 7), 0.8)
    n = int(1.0 * SR)
    t = np.arange(n) / SR
    sfx('boss_roar', (osc('saw', 90, n, slide=55) * 0.7 + osc('noise', 0, n) * 0.4) * np.minimum(1, t * 8) * np.exp(-t * 2.5), 0.7)
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    sfx('explosion', osc('noise', 0, n) * np.exp(-t * 5) + osc('tri', 60, n, slide=30) * np.exp(-t * 4), 0.75)
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    sfx('laser', osc('square', 1400, n, 0.25, slide=200) * np.exp(-t * 9), 0.4)
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    sfx('shoot', osc('square', 900, n, 0.5, slide=300) * np.exp(-t * 20), 0.35)
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    sfx('spring', osc('square', 200, n, 0.5, slide=900) * np.exp(-t * 6) * (1 + 0.5 * np.sin(2 * np.pi * 30 * t)), 0.5)
    sfx('achievement', tone_seq([79, 84, 88, 91, 96], 0.08, duty=0.5, decay=4), 0.55)
    sfx('levelup', tone_seq([72, 76, 79, 84, 79, 84, 88], 0.07, duty=0.25, decay=3), 0.6)
    n = int(0.05 * SR)
    t = np.arange(n) / SR
    sfx('tick', osc('square', 1800, n, 0.5) * np.exp(-t * 80), 0.3)
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    sfx('crumble', osc('noise', 0, n) * np.exp(-t * 6) * (0.6 + 0.4 * np.sin(2 * np.pi * 18 * t)), 0.5)
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    sfx('portal', osc('sine', 200, n, slide=1200) * np.exp(-t * 2) + osc('square', 400, n, 0.125, slide=1600) * np.exp(-t * 3) * 0.3, 0.55)
    sfx('purchase', tone_seq([88, 84, 91], 0.07, duty=0.5, decay=6), 0.5)
    sfx('denied', tone_seq([60, 56], 0.1, duty=0.5, decay=8), 0.45)
    sfx('bridge', tone_seq([60, 64, 67, 72, 76, 79], 0.05, kind='tri', decay=4), 0.6)
    sfx('chest', tone_seq([72, 79, 84, 91], 0.06, duty=0.25, decay=5), 0.55)
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    sfx('warning', osc('square', 660, n, 0.5) * (np.sin(2 * np.pi * 8 * t) > 0) * np.exp(-t * 2), 0.35)
    sfx('bell', tone_seq([88], 0.5, kind='tri', decay=4) + tone_seq([95], 0.5, kind='sine', decay=5) * 0.5, 0.6)
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    sfx('slam', osc('noise', 0, n) * np.exp(-t * 10) + osc('tri', 55, n, slide=35) * np.exp(-t * 6) * 1.2, 0.8)
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    sfx('teleport', osc('square', 300, n, 0.25, slide=1500) * np.exp(-t * 6) * (np.sin(2 * np.pi * 40 * t) > 0), 0.4)
    sfx('type', tone_seq([96], 0.02, duty=0.5, decay=60), 0.15)
    sfx('streak', tone_seq([84, 88, 91, 96], 0.05, duty=0.125, decay=5), 0.45)


def build_home():
    """Tempo's house: a slow, cosy loop and the TimeTalk chat sounds."""
    save_ogg(render_track('home', 84, ['Fmaj7', 'Em', 'Dm', 'C', 'Fmaj7', 'Em', 'Dm', 'G'], """
        A5:4 C6:2 A5:2 G5:8 | E5:4 G5:4 B5:8 | F5:4 A5:2 F5:2 E5:4 D5:4 | E5:8 C5:8 |
        A5:4 C6:2 E6:2 D6:8 | B5:4 G5:4 E5:8 | F5:4 D5:4 A5:4 F5:4 | G5:12 r:4""",
        'calm', lead='tri', lead_vol=0.2, echo=0.45, pad=True, arp_rate=2, arp_vol=0.06), 'home')
    sfx('message', tone_seq([84, 91], 0.07, kind='tri', decay=9), 0.55)
    sfx('send', tone_seq([79, 86], 0.045, duty=0.25, decay=14), 0.4)


if __name__ == '__main__':
    build_sfx()
    build_music()
    build_home()
    print('audio ok')
