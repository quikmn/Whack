"""Whack's own Ragnarok-style hit/crit sounds and crit starburst, made from scratch (no samples).
Usage: python tools/make_media.py   (needs numpy, scipy, Pillow and ffmpeg on PATH)"""
import os, subprocess, tempfile
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io import wavfile
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100
rng = np.random.default_rng(20261203)

def env(n, attack, decay):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)

def band(x, lo, hi):
    sos = butter(2, [lo, hi], btype="band", fs=SR, output="sos")
    return sosfilt(sos, x)

def hit(p, vol, bright, dec):
    n = int(SR * 0.22)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    smack = band(noise, 900 * p * bright, 3800 * p * bright) * env(n, 0.001, 0.035 * dec) * 1.4
    thump = np.sin(2 * np.pi * 130 * p * t * (1 - 0.35 * t / 0.22)) * env(n, 0.002, 0.05 * dec) * 0.9
    click = band(noise, 3000, 9000) * env(n, 0.0003, 0.006) * 0.5
    return (smack + thump + click) * vol

def crit(p, vol, bright, dec):
    n = int(SR * 0.6)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    crack = band(noise, 1500 * bright, 7000) * env(n, 0.0005, 0.02 * dec) * 1.6
    boom = np.sin(2 * np.pi * 85 * p * t * (1 - 0.4 * t / 0.6)) * env(n, 0.002, 0.09 * dec) * 1.1
    ring = sum(a * np.sin(2 * np.pi * f * p * t + rng.uniform(0, 6.28)) * env(n, 0.001, d * dec)
               for f, a, d in ((1760, 0.5, 0.22), (2630, 0.35, 0.16), (3950, 0.25, 0.11), (5300, 0.15, 0.07)))
    smack = band(noise, 700 * p, 3000 * p) * env(n, 0.001, 0.05 * dec) * 1.0
    return (crack + boom + ring * bright + smack) * vol

def write(x, path):
    x = x / max(1e-9, np.max(np.abs(x))) * 0.9 * (np.max(np.abs(x)) and 1)
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, "x.wav")
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", path], check=True)

def variants(make, name, count=20):
    for i in range(count):
        p = rng.uniform(0.88, 1.14)       # pitch
        vol = rng.uniform(0.72, 1.0)      # loudness (kept after normalising, below)
        bright = rng.uniform(0.85, 1.2)   # tone
        dec = rng.uniform(0.8, 1.25)      # length
        x = make(p, 1.0, bright, dec)
        x = x / np.max(np.abs(x)) * 0.92 * vol
        with tempfile.TemporaryDirectory() as d:
            wav = os.path.join(d, "x.wav")
            wavfile.write(wav, SR, (x * 32767).astype(np.int16))
            out = os.path.join(ROOT, "Media", "Sounds", f"{name}{i + 1:02d}.ogg")
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "5", out], check=True)

def burst():
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    c = S / 2
    pts = []
    spikes = 14
    for k in range(spikes * 2):
        a = np.pi * k / spikes + rng.uniform(-0.06, 0.06)
        r = (c * 0.96 if k % 2 == 0 else c * 0.52) * rng.uniform(0.9, 1.0)
        pts.append((c + r * np.cos(a), c + r * np.sin(a)))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(150, 20, 10, 255))                     # dark red rim
    inner = [(c + (x - c) * 0.86, c + (y - c) * 0.86) for x, y in pts]
    d.polygon(inner, fill=(235, 70, 20, 255))                    # orange
    core = [(c + (x - c) * 0.62, c + (y - c) * 0.62) for x, y in pts]
    d.polygon(core, fill=(255, 190, 40, 255))                    # yellow
    d.ellipse([c - 34, c - 34, c + 34, c + 34], fill=(255, 245, 170, 255))  # hot centre
    img = img.filter(ImageFilter.GaussianBlur(1.2))
    img.save(os.path.join(ROOT, "Media", "crit-burst.png"))

def ro_star():
    """Ragnarok Online's crit star: a flat crimson star with broad, uneven spikes, a little see-through."""
    S, k = 256, 4  # drawn 4x and scaled down for smooth edges
    big = Image.new("RGBA", (S * k, S * k), (0, 0, 0, 0))
    c = S * k / 2
    r2 = np.random.default_rng(7)
    spikes = 8
    pts = []
    for i in range(spikes * 2):
        a = np.pi * i / spikes - np.pi / 2 + r2.uniform(-0.08, 0.08)
        r = c * (r2.uniform(0.82, 0.98) if i % 2 == 0 else r2.uniform(0.52, 0.62))
        pts.append((c + r * np.cos(a), c + r * np.sin(a)))
    d = ImageDraw.Draw(big)
    d.polygon(pts, fill=(120, 28, 22, 235))
    inner = [(c + (x - c) * 0.95, c + (y - c) * 0.95) for x, y in pts]
    d.polygon(inner, fill=(178, 48, 36, 225))
    img = big.resize((S, S), Image.LANCZOS)
    img.save(os.path.join(ROOT, "Media", "ro-star.png"))

def ro_streak():
    """One of the light streaks that fly out of a crit: a thin white line, warm and violet at the edges, brightest
    towards its outer end. Horizontal through the middle of a square, so it can be turned to any angle."""
    S = 256
    y, x = np.mgrid[0:S, 0:S].astype(float)
    x0, x1 = 44, 212
    u = np.clip((x - x0) / (x1 - x0), 0, 1)
    along = np.where((x >= x0) & (x <= x1), np.sin(np.pi * u) ** 0.6 * (0.35 + 0.65 * u), 0)
    dy = np.abs(y - S / 2 + 0.5)
    core = np.exp(-(dy / 2.6) ** 2)
    warm = np.exp(-(dy / 6.0) ** 2)
    edge = np.exp(-(dy / 11.0) ** 2)
    r = np.clip(core * 255 + warm * 255 * 0.9 + edge * 150, 0, 255)
    g = np.clip(core * 255 + warm * 215 * 0.9 + edge * 120, 0, 255)
    b = np.clip(core * 255 + warm * 120 * 0.9 + edge * 210, 0, 255)
    a = np.clip((core * 1.0 + warm * 0.8 + edge * 0.45) * along, 0, 1) * 255
    img = Image.fromarray(np.dstack([r, g, b, a]).astype(np.uint8), "RGBA")
    img.save(os.path.join(ROOT, "Media", "ro-streak.png"))

if __name__ == "__main__":
    variants(hit, "hit")
    variants(crit, "crit")
    burst()
    ro_star()
    ro_streak()
    print("done")
