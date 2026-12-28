"""
Procedural studio-clean audio synthesizer for Desi Brain Puzzle 3D.
Uses numpy + standard wave module to generate seamless looping Desi-fusion
music tracks and crisp tactile sound effects in 16-bit PCM WAV format.
"""

from __future__ import annotations

import os
import wave
import numpy as np

SR = 22050  # Compact, crisp mobile-friendly sample rate


def write_wav(path: str, samples: np.ndarray, sr: int = SR) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = float(np.max(np.abs(samples)))
    if peak > 0.92:
        samples = samples * (0.92 / peak)
    pcm = np.clip(samples * 32767.0, -32768, 32767).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm.tobytes())


def add_looped(buf: np.ndarray, start_sec: float, note: np.ndarray, gain: float = 1.0) -> None:
    """Adds a sound into a circular loop buffer so tails wrap seamlessly."""
    n = len(buf)
    start_idx = int(round(start_sec * SR)) % n
    m = len(note)
    scaled = note * gain
    end_idx = start_idx + m
    if end_idx <= n:
        buf[start_idx:end_idx] += scaled
    else:
        first = n - start_idx
        buf[start_idx:] += scaled[:first]
        rem = m - first
        if rem <= n:
            buf[:rem] += scaled[first:]
        else:
            # Wrap longer tails safely
            for k in range(rem):
                buf[k % n] += scaled[first + k]


def synth_pluck(freq: float, dur: float = 1.4, brightness: float = 0.55, detune: float = 0.003) -> np.ndarray:
    """Warm santoor / sitar-like plucked harmonic tone."""
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = (1.0 - np.exp(-t * 140.0)) * np.exp(-t * (2.2 + (freq / 600.0)))
    wave_sum = np.zeros_like(t)
    harmonics = [
        (1.0, 1.0, 2.0),
        (2.0, 0.55 * brightness, 3.2),
        (3.0, 0.30 * brightness, 4.6),
        (4.0, 0.16 * brightness, 6.0),
        (5.0, 0.08 * brightness, 7.5),
    ]
    for mult, amp, decay in harmonics:
        # Subtle sympathetic sitar shimmer via detuned pair
        w = np.sin(2.0 * np.pi * freq * mult * t)
        if mult <= 3.0:
            w = 0.7 * w + 0.3 * np.sin(2.0 * np.pi * freq * mult * (1.0 + detune) * t + 0.4)
        wave_sum += amp * np.exp(-t * decay) * w
    return wave_sum * env


def synth_pad(freq: float, dur: float = 4.0) -> np.ndarray:
    """Warm tanpura/ambient pad voice with smooth attack and fade."""
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    attack = np.minimum(1.0, t / 0.85)
    release = np.minimum(1.0, (dur - t) / 0.95)
    env = np.sin(attack * np.pi * 0.5) * np.sin(release * np.pi * 0.5)
    w = (
        0.55 * np.sin(2.0 * np.pi * freq * t)
        + 0.25 * np.sin(2.0 * np.pi * freq * 1.004 * t + 0.7)
        + 0.18 * np.sin(2.0 * np.pi * freq * 2.0 * t)
        + 0.08 * np.sin(2.0 * np.pi * freq * 3.0 * t)
    )
    return w * env


def synth_bayan(dur: float = 0.28, start_hz: float = 122.0, end_hz: float = 64.0) -> np.ndarray:
    """Soft tabla bayan low thump."""
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    freq_curve = end_hz + (start_hz - end_hz) * np.exp(-t * 18.0)
    phase = 2.0 * np.pi * np.cumsum(freq_curve) / SR
    env = (1.0 - np.exp(-t * 180.0)) * np.exp(-t * 11.0)
    return (0.85 * np.sin(phase) + 0.2 * np.sin(phase * 2.0)) * env


def synth_rim_tap(dur: float = 0.09) -> np.ndarray:
    """Crisp soft wooden / tabla na tap."""
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    rng = np.random.default_rng(42)
    noise = rng.normal(0.0, 0.25, len(t))
    tone = 0.75 * np.sin(2.0 * np.pi * 410.0 * t) + 0.35 * np.sin(2.0 * np.pi * 825.0 * t)
    env = (1.0 - np.exp(-t * 450.0)) * np.exp(-t * 42.0)
    return (tone + noise * np.exp(-t * 70.0)) * env


def add_delay_loop(buf: np.ndarray, delay_sec: float = 0.375, feedback: float = 0.32) -> np.ndarray:
    """Circular stereo-feel warm echo inside the loop."""
    d = int(round(delay_sec * SR)) % len(buf)
    out = buf.copy()
    out += feedback * np.roll(buf, d)
    out += (feedback * 0.45) * np.roll(buf, (2 * d) % len(buf))
    return out


def build_music_heritage(out_path: str) -> None:
    """Raag Bhupali (D E F# A B) warm Desi lo-fi puzzle loop (16.0 seconds)."""
    loop_sec = 16.0
    buf = np.zeros(int(SR * loop_sec), dtype=np.float64)

    # Warm tanpura drone on D2 (73.42), A2 (110.0), D3 (146.83)
    for f, g in [(73.42, 0.16), (110.0, 0.11), (146.83, 0.12)]:
        t = np.linspace(0.0, loop_sec, len(buf), endpoint=False)
        # Integer cycles for exact zero-click loop
        cycles = round(f * loop_sec)
        f_exact = cycles / loop_sec
        lfo = 1.0 + 0.12 * np.sin(2.0 * np.pi * (2.0 / loop_sec) * t)
        buf += g * lfo * (
            np.sin(2.0 * np.pi * f_exact * t)
            + 0.35 * np.sin(2.0 * np.pi * (f_exact * 2.0) * t + 0.5)
        )

    # Pad chord progression across 4 bars (4s each)
    chords = [
        (0.0, [146.83, 220.00, 293.66, 369.99]),   # Dmaj
        (4.0, [164.81, 246.94, 329.63, 440.00]),   # Em7/Bm flavor
        (8.0, [123.47, 185.00, 293.66, 369.99]),   # Bm7
        (12.0, [110.00, 164.81, 220.00, 329.63]),  # A5/sus
    ]
    for start, freqs in chords:
        for f in freqs:
            add_looped(buf, start, synth_pad(f, 4.4), 0.06)

    # Raag Bhupali santoor melody (eighth notes at 120 BPM-feel -> 0.5s beat, 16s = 32 beats)
    melody = [
        (0.0, 587.33), (0.5, 659.25), (1.0, 739.99), (1.5, 880.00),
        (2.0, 739.99), (2.5, 659.25), (3.0, 587.33), (3.5, 440.00),
        (4.0, 493.88), (4.5, 587.33), (5.0, 659.25), (5.5, 739.99),
        (6.0, 880.00), (6.5, 987.77), (7.0, 880.00), (7.5, 739.99),
        (8.0, 987.77), (8.5, 880.00), (9.0, 739.99), (9.5, 659.25),
        (10.0, 587.33), (10.5, 659.25), (11.0, 739.99), (11.5, 493.88),
        (12.0, 440.00), (12.5, 587.33), (13.0, 659.25), (13.5, 739.99),
        (14.0, 880.00), (14.5, 739.99), (15.0, 659.25), (15.5, 493.88),
    ]
    for sec, freq in melody:
        add_looped(buf, sec, synth_pluck(freq, 1.35, 0.55), 0.14)

    # Gentle percussion groove
    bayan = synth_bayan(0.28, 120.0, 68.0)
    rim = synth_rim_tap(0.09)
    for beat in range(32):
        sec = beat * 0.5
        if beat % 4 == 0:
            add_looped(buf, sec, bayan, 0.22)
        elif beat % 4 == 2:
            add_looped(buf, sec, bayan, 0.13)
            add_looped(buf, sec + 0.25, rim, 0.10)
        elif beat % 2 == 1:
            add_looped(buf, sec, rim, 0.12)

    buf = add_delay_loop(buf, 0.375, 0.28)
    write_wav(out_path, buf * 0.72)


def build_music_twilight(out_path: str) -> None:
    """Raag Yaman / Dreamy Midnight Indigo loop (16.0 seconds)."""
    loop_sec = 16.0
    buf = np.zeros(int(SR * loop_sec), dtype=np.float64)

    # Deep serene drone on C2, G2
    for f, g in [(65.41, 0.16), (98.00, 0.12)]:
        t = np.linspace(0.0, loop_sec, len(buf), endpoint=False)
        f_exact = round(f * loop_sec) / loop_sec
        buf += g * np.sin(2.0 * np.pi * f_exact * t)

    chords = [
        (0.0, [130.81, 196.00, 246.94, 329.63]),   # Cmaj7
        (4.0, [146.83, 220.00, 293.66, 369.99]),   # D6
        (8.0, [164.81, 246.94, 329.63, 493.88]),   # Em7
        (12.0, [196.00, 246.94, 293.66, 369.99]),  # Gmaj7
    ]
    for start, freqs in chords:
        for f in freqs:
            add_looped(buf, start, synth_pad(f, 4.4), 0.068)

    # Yaman scale: C D E F# G A B
    melody = [
        (0.0, 493.88), (0.75, 587.33), (1.5, 659.25), (2.0, 739.99), (3.0, 783.99),
        (4.0, 739.99), (4.75, 659.25), (5.5, 587.33), (6.5, 493.88), (7.5, 440.00),
        (8.0, 523.25), (8.75, 659.25), (9.5, 739.99), (10.5, 987.77), (11.25, 880.00),
        (12.0, 783.99), (12.75, 739.99), (13.5, 659.25), (14.5, 587.33), (15.25, 493.88),
    ]
    for sec, freq in melody:
        add_looped(buf, sec, synth_pluck(freq, 1.8, 0.42, 0.002), 0.145)

    bayan = synth_bayan(0.32, 108.0, 58.0)
    rim = synth_rim_tap(0.08)
    for bar in range(4):
        base = bar * 4.0
        add_looped(buf, base + 0.0, bayan, 0.18)
        add_looped(buf, base + 1.5, rim, 0.09)
        add_looped(buf, base + 2.5, bayan, 0.12)
        add_looped(buf, base + 3.5, rim, 0.11)

    buf = add_delay_loop(buf, 0.5, 0.32)
    write_wav(out_path, buf * 0.72)


def build_music_cyber(out_path: str) -> None:
    """Upbeat Cyber Rangoli A-minor pentatonic groove (14.4 seconds @ 100 BPM)."""
    beat = 0.6  # 100 BPM -> 24 beats = 14.4s
    loop_sec = 24 * beat
    buf = np.zeros(int(SR * loop_sec), dtype=np.float64)

    # Punchy warm synth bassline
    bass_notes = [110.0, 110.0, 130.81, 146.83, 164.81, 146.83, 130.81, 98.0]
    for i in range(24):
        f = bass_notes[i % len(bass_notes)]
        t_note = np.linspace(0.0, 0.45, int(SR * 0.45), endpoint=False)
        env = (1.0 - np.exp(-t_note * 180.0)) * np.exp(-t_note * 5.2)
        w = (0.75 * np.sin(2.0 * np.pi * f * t_note) + 0.25 * np.sin(2.0 * np.pi * 2.0 * f * t_note)) * env
        add_looped(buf, i * beat, w, 0.19)

    # Bright electric sitar-synth arp
    arp = [440.0, 523.25, 587.33, 659.25, 783.99, 659.25, 587.33, 523.25]
    for step in range(48):
        f = arp[(step * 3) % len(arp)]
        if step % 16 in (0, 2, 3, 5, 6, 8, 10, 11, 13, 14):
            add_looped(buf, step * (beat * 0.5), synth_pluck(f, 0.85, 0.72), 0.125)

    # Soft electronic kick & hi-hat groove
    kick = synth_bayan(0.22, 135.0, 54.0)
    hat_t = np.linspace(0.0, 0.045, int(SR * 0.045), endpoint=False)
    hat = np.random.default_rng(7).normal(0.0, 0.2, len(hat_t)) * np.exp(-hat_t * 95.0)
    rim = synth_rim_tap(0.07)

    for i in range(24):
        sec = i * beat
        add_looped(buf, sec, kick, 0.24)
        add_looped(buf, sec + beat * 0.5, hat, 0.14)
        if i % 2 == 1:
            add_looped(buf, sec, rim, 0.13)

    buf = add_delay_loop(buf, 0.45, 0.26)
    write_wav(out_path, buf * 0.72)


def build_music_grandmaster(out_path: str) -> None:
    """Epic Raag Darbari / Master Arena cinematic groove (16.0 seconds @ 120 BPM)."""
    loop_sec = 16.0
    buf = np.zeros(int(SR * loop_sec), dtype=np.float64)

    # Deep royal C# / D minor tension drone
    for f, g in [(69.30, 0.17), (103.83, 0.12), (138.59, 0.10)]:
        t = np.linspace(0.0, loop_sec, len(buf), endpoint=False)
        f_exact = round(f * loop_sec) / loop_sec
        buf += g * np.sin(2.0 * np.pi * f_exact * t)

    chords = [
        (0.0, [138.59, 207.65, 261.63, 329.63]),
        (4.0, [116.54, 174.61, 233.08, 311.13]),
        (8.0, [130.81, 196.00, 261.63, 349.23]),
        (12.0, [103.83, 155.56, 207.65, 277.18]),
    ]
    for start, freqs in chords:
        for f in freqs:
            add_looped(buf, start, synth_pad(f, 4.3), 0.065)

    # Expressive rapid santoor motif
    motif = [
        (0.0, 554.37), (0.5, 659.25), (1.0, 622.25), (1.5, 554.37),
        (2.0, 830.61), (2.5, 739.99), (3.0, 659.25), (3.5, 622.25),
        (4.0, 466.16), (4.5, 554.37), (5.0, 622.25), (5.5, 698.46),
        (6.0, 622.25), (6.5, 554.37), (7.0, 523.25), (7.5, 466.16),
        (8.0, 523.25), (8.5, 622.25), (9.0, 698.46), (9.5, 783.99),
        (10.0, 830.61), (10.5, 783.99), (11.0, 698.46), (11.5, 622.25),
        (12.0, 554.37), (12.5, 622.25), (13.0, 659.25), (13.5, 830.61),
        (14.0, 932.33), (14.5, 830.61), (15.0, 698.46), (15.5, 622.25),
    ]
    for sec, freq in motif:
        add_looped(buf, sec, synth_pluck(freq, 1.15, 0.72), 0.14)

    bayan = synth_bayan(0.24, 130.0, 56.0)
    rim = synth_rim_tap(0.08)
    for beat in range(32):
        sec = beat * 0.5
        if beat % 4 in (0, 3):
            add_looped(buf, sec, bayan, 0.25)
        elif beat % 2 == 1:
            add_looped(buf, sec, rim, 0.15)
        if beat % 4 == 2:
            add_looped(buf, sec + 0.25, rim, 0.13)

    buf = add_delay_loop(buf, 0.375, 0.30)
    write_wav(out_path, buf * 0.72)


def synth_sfx_step():
    pass


def build_sfx(out_dir: str) -> None:
    # 1. Arrow Escape: smooth upward glide + sparkle harmonic
    t = np.linspace(0.0, 0.28, int(SR * 0.28), endpoint=False)
    f = 440.0 + 520.0 * (t / 0.28) ** 0.7
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 160.0)) * np.exp(-t * 10.5)
    escape = (0.7 * np.sin(phase) + 0.3 * np.sin(phase * 1.5)) * env
    write_wav(os.path.join(out_dir, "arrow_escape.wav"), escape * 0.65)

    # 2. Arrow Blocked: soft muffled low wood thud
    t = np.linspace(0.0, 0.15, int(SR * 0.15), endpoint=False)
    f = 165.0 - 75.0 * (t / 0.15)
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 260.0)) * np.exp(-t * 24.0)
    blocked = (0.8 * np.sin(phase) + 0.2 * np.sin(phase * 2.1)) * env
    write_wav(os.path.join(out_dir, "arrow_blocked.wav"), blocked * 0.6)

    # 3. Key Unlock: temple brass harmonic cascade
    dur = 0.55
    buf = np.zeros(int(SR * dur), dtype=np.float64)
    for idx, freq in enumerate([587.33, 739.99, 880.00, 1174.66]):
        note = synth_pluck(freq, 0.42, 0.75) * 0.35
        start = int(idx * 0.055 * SR)
        end = min(len(buf), start + len(note))
        buf[start:end] += note[: end - start]
    write_wav(os.path.join(out_dir, "key_unlock.wav"), buf * 0.75)

    # 4. Ice Crack / Thaw: crisp crystalline shimmer
    dur = 0.32
    t = np.linspace(0.0, dur, int(SR * dur), endpoint=False)
    env = (1.0 - np.exp(-t * 320.0)) * np.exp(-t * 14.0)
    ice = (
        0.5 * np.sin(2.0 * np.pi * 1320.0 * t)
        + 0.35 * np.sin(2.0 * np.pi * 1980.0 * t)
        + 0.25 * np.sin(2.0 * np.pi * 2640.0 * t)
    ) * env
    write_wav(os.path.join(out_dir, "ice_crack.wav"), ice * 0.55)

    # 5. Undo: smooth downward pluck
    t = np.linspace(0.0, 0.20, int(SR * 0.20), endpoint=False)
    f = 620.0 - 280.0 * (t / 0.20)
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    env = (1.0 - np.exp(-t * 180.0)) * np.exp(-t * 14.0)
    write_wav(os.path.join(out_dir, "undo.wav"), np.sin(phase) * env * 0.55)

    # 6. Hint: bright sparkling triad
    dur = 0.42
    buf = np.zeros(int(SR * dur), dtype=np.float64)
    for idx, freq in enumerate([659.25, 880.00, 1318.51]):
        note = synth_pluck(freq, 0.32, 0.65) * 0.35
        start = int(idx * 0.06 * SR)
        end = min(len(buf), start + len(note))
        buf[start:end] += note[: end - start]
    write_wav(os.path.join(out_dir, "hint.wav"), buf * 0.7)

    # 7. UI Tap: ultra-clean glass tap
    t = np.linspace(0.0, 0.075, int(SR * 0.075), endpoint=False)
    env = (1.0 - np.exp(-t * 500.0)) * np.exp(-t * 55.0)
    tap = (0.75 * np.sin(2.0 * np.pi * 760.0 * t) + 0.25 * np.sin(2.0 * np.pi * 1520.0 * t)) * env
    write_wav(os.path.join(out_dir, "ui_tap.wav"), tap * 0.45)

    # 8. Star Pop
    t = np.linspace(0.0, 0.24, int(SR * 0.24), endpoint=False)
    env = (1.0 - np.exp(-t * 280.0)) * np.exp(-t * 13.0)
    star = (0.7 * np.sin(2.0 * np.pi * 987.77 * t) + 0.3 * np.sin(2.0 * np.pi * 1975.53 * t)) * env
    write_wav(os.path.join(out_dir, "star_pop.wav"), star * 0.6)

    # 9. Level Win Fanfare
    dur = 1.4
    buf = np.zeros(int(SR * dur), dtype=np.float64)
    win_notes = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
    for idx, freq in enumerate(win_notes):
        note = synth_pluck(freq, 0.85, 0.68) * 0.30
        start = int(idx * 0.085 * SR)
        end = min(len(buf), start + len(note))
        buf[start:end] += note[: end - start]
    write_wav(os.path.join(out_dir, "level_win.wav"), buf * 0.80)

    # 10. Level Fail (Boss out of hearts)
    dur = 0.65
    buf = np.zeros(int(SR * dur), dtype=np.float64)
    for idx, freq in enumerate([392.00, 349.23, 293.66]):
        note = synth_pluck(freq, 0.35, 0.35) * 0.35
        start = int(idx * 0.14 * SR)
        end = min(len(buf), start + len(note))
        buf[start:end] += note[: end - start]
    write_wav(os.path.join(out_dir, "level_fail.wav"), buf * 0.7)


def main() -> None:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    music_dir = os.path.join(repo_root, "assets", "audio", "music")
    sfx_dir = os.path.join(repo_root, "assets", "audio", "sfx")

    build_music_heritage(os.path.join(music_dir, "music_heritage.wav"))
    build_music_twilight(os.path.join(music_dir, "music_twilight.wav"))
    build_music_cyber(os.path.join(music_dir, "music_cyber.wav"))
    build_music_grandmaster(os.path.join(music_dir, "music_grandmaster.wav"))
    build_sfx(sfx_dir)

    print("Generated 4 seamless music loops + 10 SFX WAV files.")


if __name__ == "__main__":
    main()
