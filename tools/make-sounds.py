"""Synthesises the app's interface sounds into Baobao/Resources/Sounds (mono 16-bit WAV, no outside samples).

Every sound is the same soft bell (a sine with one inharmonic partial, 4 ms attack, exponential decay),
so they read as one family. Run: python3 tools/make-sounds.py
"""
import math, os, struct, wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "Baobao", "Resources", "Sounds")

def hz(note):  # "E6" -> frequency
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    return 440 * 2 ** ((names[note[0]] + 12 * (int(note[1:]) - 4)) / 12)

def bell(notes, length, peak, decay=11, glide=0.0):
    """notes: [(note, start seconds, gain)]. glide: pitch drop per second (for the low 'again' thud)."""
    n = int(SR * length)
    out = [0.0] * n
    for note, start, gain in notes:
        f, s0 = hz(note), int(start * SR)
        phase = 0.0
        for i in range(n - s0):
            t = i / SR
            env = min(1, t / 0.004) * math.exp(-t * decay)
            if env < 1e-4 and t > 0.05: break
            phase += 2 * math.pi * f * (1 - glide * t) / SR
            v = math.sin(phase) + 0.28 * math.sin(phase * 2.76) * math.exp(-t * 20)
            out[s0 + i] += gain * env * v
    top = max(abs(x) for x in out) or 1
    out = [x / top * peak for x in out]
    fade = int(0.01 * SR)
    for i in range(fade): out[n - 1 - i] *= i / fade
    return out

def write(name, samples):
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(x * 32767)) for x in samples))

os.makedirs(OUT, exist_ok=True)
# Marking words learned: two notes a fifth apart, going up.
write("learned", bell([("E6", 0, 1), ("B6", 0.075, 1)], 0.42, 0.55))
# Review answers: quiet and short, since they come one after another.
write("again", bell([("E4", 0, 1)], 0.22, 0.32, decay=18, glide=0.6))
write("hard", bell([("A5", 0, 1)], 0.22, 0.30, decay=16))
write("good", bell([("E6", 0, 1), ("B6", 0.06, 0.9)], 0.30, 0.36, decay=14))
write("easy", bell([("E6", 0, 1), ("B6", 0.05, 0.9), ("E7", 0.10, 0.8)], 0.36, 0.38, decay=13))
# The last due card answered: a rising arpeggio.
write("caughtup", bell([("C6", 0, 1), ("E6", 0.08, 0.95), ("G6", 0.16, 0.9), ("C7", 0.24, 0.9)], 0.85, 0.5, decay=7))
# A lesson finished: a little fanfare under Baobao's hops, ending on a ringing chord.
write("lesson", bell([("C5", 0, 0.8), ("E5", 0.10, 0.8), ("G5", 0.20, 0.8), ("C6", 0.34, 1), ("E6", 0.34, 0.7), ("G6", 0.34, 0.6),
                      ("C7", 0.52, 0.5)], 1.3, 0.55, decay=4.5))
# The daily goal reached: a slow two-note bell.
write("goal", bell([("G6", 0, 1), ("D7", 0.14, 0.9)], 0.9, 0.5, decay=5))
print("ok")
