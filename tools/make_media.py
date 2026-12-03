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

if __name__ == "__main__":
    variants(hit, "hit")
    variants(crit, "crit")
    burst()
    print("done")
