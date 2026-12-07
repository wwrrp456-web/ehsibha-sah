#!/usr/bin/env python3
"""يولّد مؤثرات صوتية قصيرة وهادية (نغمات جيبية أصلية، بدون أي مصدر خارجي).
التشغيل: python3 tool/gen_sounds.py  ← يكتب assets/sounds/*.wav
"""
import math, struct, wave, os

RATE = 22050

def tone(freq, dur, vol=0.35):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        # بداية ناعمة ونهاية متلاشية عشان ما يطلع «طق»
        env = min(1.0, t / 0.01) * math.exp(-4.0 * t / dur)
        s = math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2 * t)
        out.append(vol * env * s / 1.25)
    return out

def write(name, notes):
    samples = []
    for freq, dur, gap in notes:
        samples += tone(freq, dur) + [0.0] * int(RATE * gap)
    path = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds', name)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x)) * 32767)) for x in samples))

# صح: نغمتان صاعدتان قصيرتان (دو ← صول)
write('correct.wav', [(523.25, 0.14, 0.0), (783.99, 0.28, 0.0)])
# إكمال الدرس: ثلاث نغمات صاعدة (دو ← مي ← صول ← دو عالي)
write('complete.wav', [(523.25, 0.14, 0.02), (659.25, 0.14, 0.02), (783.99, 0.14, 0.02), (1046.5, 0.5, 0.0)])
