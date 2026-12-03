"""Builds a private Whack_Sounds folder from YOUR OWN Ragnarok Online client (hit and crit, 20 variants each).
The sounds belong to Gravity: this folder is for your own PC only and is never shipped with Whack.
Usage: python -I tools/import_ro_sounds.py <path to data.grf> <output folder>
Reads only plain (not encrypted) entries of a 0x200 GRF; needs ffmpeg on PATH."""
import os, random, struct, subprocess, sys, tempfile, zlib

def entries(path):
    f = open(path, 'rb'); h = f.read(46)
    off, seed, cnt, ver = struct.unpack('<IIII', h[30:46])
    if ver != 0x200: sys.exit('only GRF 0x200 is supported')
    f.seek(46 + off); comp, _ = struct.unpack('<II', f.read(8))
    tbl = zlib.decompress(f.read(comp)); i = 0
    while i < len(tbl):
        j = tbl.index(b'\0', i)
        name = tbl[i:j].decode('cp949', 'replace')
        csize, asize, rsize, flags, foff = struct.unpack('<IIIBI', tbl[j + 1:j + 18])
        yield name, csize, asize, flags, foff
        i = j + 18

def extract(grf, wanted, into):
    got = {}
    with open(grf, 'rb') as f:
        for name, csize, asize, flags, foff in entries(grf):
            base = name.lower().split(chr(92))[-1]
            if base in wanted and flags == 1 and base not in got:
                f.seek(46 + foff)
                p = os.path.join(into, base)
                open(p, 'wb').write(zlib.decompress(f.read(asize)[:csize]))
                got[base] = p
    missing = set(wanted) - set(got)
    if missing: sys.exit('not found (or encrypted) in the GRF: ' + ', '.join(sorted(missing)))
    return got

def ff(args):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error'] + args, check=True)

def main(grf, out):
    os.makedirs(out, exist_ok=True)
    rnd = random.Random(20261203)
    with tempfile.TemporaryDirectory() as tmp:
        src = extract(grf, ['_hit_fist1.wav', 'hitted.wav', 'ef_hit5.wav'], tmp)
        for i in range(1, 21):
            p, v = rnd.uniform(0.9, 1.12), rnd.uniform(0.7, 1.0)
            ff(['-i', src['_hit_fist1.wav'], '-af', f'asetrate={22050 * p:.0f},aresample=44100,volume={v:.2f}',
                '-c:a', 'libvorbis', '-q:a', '6', os.path.join(out, f'hit{i:02d}.ogg')])
            p, v = rnd.uniform(0.9, 1.08), rnd.uniform(0.8, 1.0)
            crack = src['hitted.wav'] if i % 2 else src['ef_hit5.wav']
            ff(['-i', src['_hit_fist1.wav'], '-i', crack, '-filter_complex',
                f'[0][1]amix=inputs=2:duration=longest:normalize=0,asetrate={22050 * p:.0f},aresample=44100,volume={v:.2f}',
                '-c:a', 'libvorbis', '-q:a', '6', os.path.join(out, f'crit{i:02d}.ogg')])
    toc = os.path.join(out, 'Whack_Sounds.toc')
    if not os.path.exists(toc):
        open(toc, 'w').write('## Interface: 16001\n## Title: Whack Sounds (private)\n'
                             '## Notes: Your own hit sounds for Whack. Private: never shared.\n')
    print('wrote 40 sounds to', out)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
