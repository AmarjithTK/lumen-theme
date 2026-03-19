#!/usr/bin/env python3
"""Synthesizes the Lumen Sound Theme (soft teal/coral chimes) as Ogg Vorbis .oga files."""
import math
import os
import shutil
import struct
import subprocess
import tempfile
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'kde', 'sounds', 'Lumen')
STEREO = os.path.join(OUT, 'stereo')
SR = 44100


def midi(n):
    return 440.0 * (2 ** ((n - 69) / 12))


def note(freq, start, dur, amp=0.32, decay=4.0, partials=(1.0, 2.0, 3.01)):
    """Return list of stereo samples for a soft additive bell/chime note."""
    n0 = int(start * SR)
    count = int(dur * SR)
    out = [0.0] * (n0 + count)
    attack = max(1, int(0.012 * SR))
    for i in range(count):
        t = i / SR
        env = math.exp(-decay * t)
        if i < attack:
            env *= i / attack
        # gentle fade at the very end to avoid clicks
        tail = count - i
        if tail < 600:
            env *= tail / 600
        val = 0.0
        for k, p in enumerate(partials):
            val += math.sin(2 * math.pi * freq * p * t) * (amp / (k + 1) ** 1.6)
        out[n0 + i] = val * env
    return out


def render(notes, total=None):
    end = 0
    for item in notes:
        start, dur = item[0], item[1]
        end = max(end, start + dur)
    if total is None:
        total = end + 0.08
    samples = [0.0] * int(total * SR)
    for item in notes:
        freq, start, dur, amp, decay = item[0], item[1], item[2], item[3], item[4]
        add = note(freq, start, dur, amp, decay)
        for i, v in enumerate(add):
            if i < len(samples):
                samples[i] += v
    peak = max(1e-9, max(abs(v) for v in samples))
    scale = min(1.0, 0.84 / peak)
    return [v * scale for v in samples]


def write_wav(path, samples):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v)) * 32767)) for v in samples))


def main():
    if os.path.isdir(STEREO):
        shutil.rmtree(STEREO)
    os.makedirs(STEREO, exist_ok=True)
    c5, e5, g5, a5, c6, d6, e6, g6 = (midi(72), midi(76), midi(79), midi(81), midi(84), midi(86), midi(88), midi(91))
    g4, e4, c4, a4 = (midi(67), midi(64), midi(60), midi(69))

    themes = {
        'bell': [(c5, 0.00, 1.1, 0.30, 4.2), (g5, 0.02, 0.9, 0.14, 5.0)],
        'message': [(e5, 0.00, 0.55, 0.28, 6.0), (g5, 0.10, 0.75, 0.25, 5.5)],
        'message-new-instant': [(g5, 0.00, 0.5, 0.26, 7.0), (c6, 0.08, 0.65, 0.24, 6.5)],
        'dialog-information': [(e5, 0.00, 0.6, 0.28, 5.0), (g5, 0.08, 0.8, 0.26, 4.5)],
        'dialog-warning': [(a4, 0.00, 0.7, 0.30, 4.5), (c5, 0.12, 0.8, 0.28, 4.2)],
        'dialog-error': [(e4, 0.00, 0.75, 0.34, 4.8), (c4, 0.13, 0.9, 0.32, 4.4), (g4, 0.26, 0.6, 0.12, 6.0)],
        'service-login': [(c5, 0.00, 0.55, 0.24, 5.5), (e5, 0.10, 0.55, 0.25, 5.5), (g5, 0.20, 0.65, 0.26, 5.0), (c6, 0.32, 1.0, 0.30, 3.8)],
        'service-logout': [(g5, 0.00, 0.55, 0.26, 5.5), (e5, 0.10, 0.55, 0.25, 5.5), (c5, 0.20, 0.95, 0.28, 4.5)],
        'device-added': [(g5, 0.00, 0.45, 0.25, 7.0), (c6, 0.09, 0.75, 0.28, 5.0)],
        'device-removed': [(c6, 0.00, 0.45, 0.25, 7.0), (g5, 0.09, 0.7, 0.24, 5.5)],
        'complete': [(e5, 0.00, 0.45, 0.24, 6.5), (g5, 0.07, 0.45, 0.25, 6.5), (c6, 0.14, 0.75, 0.28, 5.0)],
        'window-attention': [(a5, 0.00, 0.45, 0.24, 7.0), (d6, 0.09, 0.65, 0.25, 6.0)],
        'window-question': [(e5, 0.00, 0.5, 0.25, 5.5), (midi(83), 0.10, 0.7, 0.25, 5.0)],
        'power-plug': [(g5, 0.00, 0.4, 0.24, 7.0), (c6, 0.08, 0.7, 0.27, 5.0)],
        'power-unplug': [(c6, 0.00, 0.4, 0.24, 7.0), (g5, 0.08, 0.7, 0.25, 5.0)],
        'trash-empty': [(e5, 0.00, 0.4, 0.22, 7.0), (g5, 0.07, 0.4, 0.22, 7.0), (c6, 0.13, 0.8, 0.25, 5.0)],
        'suspend-error': [(a4, 0.00, 0.7, 0.30, 5.0), (e4, 0.12, 0.9, 0.32, 4.5)],
    }

    tmp = tempfile.mkdtemp(prefix='lumen-sounds-')
    try:
        for name, notes in themes.items():
            wav = os.path.join(tmp, name + '.wav')
            oga = os.path.join(STEREO, name + '.oga')
            write_wav(wav, render(notes))
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '5', '-f', 'ogg', oga], check=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    with open(os.path.join(OUT, 'index.theme'), 'w') as f:
        f.write("""[Sound Theme]
Name=Lumen
Comment=Lumen soft chime sound theme (teal and coral)
Inherits=freedesktop
Directories=stereo

[stereo]
OutputProfile=stereo
""")
    print(f'Wrote {len(themes)} Lumen sounds to {STEREO}')


if __name__ == '__main__':
    main()
