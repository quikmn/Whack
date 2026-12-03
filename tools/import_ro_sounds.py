"""Builds a private Whack_Sounds folder from YOUR OWN Ragnarok Online client (hit and crit, 20 variants each).
The sounds belong to Gravity: this folder is for your own PC only and is never shipped with Whack.
Usage: python -I tools/import_ro_sounds.py <path to data.grf> <output folder>
Reads plain and encrypted entries of a 0x200 GRF (the client's own light DES); needs ffmpeg on PATH."""
import os, random, struct, subprocess, sys, tempfile, zlib

# --- GRF entry decryption (one DES round + block shuffle, as the client does) ---
IP=[58,50,42,34,26,18,10,2,60,52,44,36,28,20,12,4,62,54,46,38,30,22,14,6,64,56,48,40,32,24,16,8,57,49,41,33,25,17,9,1,59,51,43,35,27,19,11,3,61,53,45,37,29,21,13,5,63,55,47,39,31,23,15,7]
FP=[40,8,48,16,56,24,64,32,39,7,47,15,55,23,63,31,38,6,46,14,54,22,62,30,37,5,45,13,53,21,61,29,36,4,44,12,52,20,60,28,35,3,43,11,51,19,59,27,34,2,42,10,50,18,58,26,33,1,41,9,49,17,57,25]
P=[16,7,20,21,29,12,28,17,1,15,23,26,5,18,31,10,2,8,24,14,32,27,3,9,19,13,30,6,22,11,4,25]
S=[
[14,4,13,1,2,15,11,8,3,10,6,12,5,9,0,7,0,15,7,4,14,2,13,1,10,6,12,11,9,5,3,8,4,1,14,8,13,6,2,11,15,12,9,7,3,10,5,0,15,12,8,2,4,9,1,7,5,11,3,14,10,0,6,13],
[15,1,8,14,6,11,3,4,9,7,2,13,12,0,5,10,3,13,4,7,15,2,8,14,12,0,1,10,6,9,11,5,0,14,7,11,10,4,13,1,5,8,12,6,9,3,2,15,13,8,10,1,3,15,4,2,11,6,7,12,0,5,14,9],
[10,0,9,14,6,3,15,5,1,13,12,7,11,4,2,8,13,7,0,9,3,4,6,10,2,8,5,14,12,11,15,1,13,6,4,9,8,15,3,0,11,1,2,12,5,10,14,7,1,10,13,0,6,9,8,7,4,15,14,3,11,5,2,12],
[7,13,14,3,0,6,9,10,1,2,8,5,11,12,4,15,13,8,11,5,6,15,0,3,4,7,2,12,1,10,14,9,10,6,9,0,12,11,7,13,15,1,3,14,5,2,8,4,3,15,0,6,10,1,13,8,9,4,5,11,12,7,2,14],
[2,12,4,1,7,10,11,6,8,5,3,15,13,0,14,9,14,11,2,12,4,7,13,1,5,0,15,10,3,9,8,6,4,2,1,11,10,13,7,8,15,9,12,5,6,3,0,14,11,8,12,7,1,14,2,13,6,15,0,9,10,4,5,3],
[12,1,10,15,9,2,6,8,0,13,3,4,14,7,5,11,10,15,4,2,7,12,9,5,6,1,13,14,0,11,3,8,9,14,15,5,2,8,12,3,7,0,4,10,1,13,11,6,4,3,2,12,9,5,15,10,11,14,1,7,6,0,8,13],
[4,11,2,14,15,0,8,13,3,12,9,7,5,10,6,1,13,0,11,7,4,9,1,10,14,3,5,12,2,15,8,6,1,4,11,13,12,3,7,14,10,15,6,8,0,5,9,2,6,11,13,8,1,4,10,7,9,5,0,15,14,2,3,12],
[13,2,8,4,6,15,11,1,10,9,3,14,5,0,12,7,1,15,13,8,10,3,7,4,12,5,6,11,0,14,9,2,7,11,4,1,9,12,14,2,0,6,10,13,15,3,5,8,2,1,14,7,4,10,8,13,15,12,9,0,3,5,6,11]]
def bit(b,j): return (b[j>>3]>>(7-(j&7)))&1
def perm(b,tbl,nout=64,off=0):
    o=bytearray(8)
    for i,t in enumerate(tbl):
        if bit(b,t-1): o[(i>>3)+off]|=0x80>>(i&7)
    return o
def sbox(k,x): return S[k][((x>>4)&2)|(x&1)]*1 if False else S[k][(((x>>5)&1)<<1|(x&1))*16+((x>>1)&0xf)]
def round_(b):
    s=b
    e=[((s[7]<<5)|(s[4]>>3))&0x3f,((s[4]<<1)|(s[5]>>7))&0x3f,((s[4]<<5)|(s[5]>>3))&0x3f,((s[5]<<1)|(s[6]>>7))&0x3f,
       ((s[5]<<5)|(s[6]>>3))&0x3f,((s[6]<<1)|(s[7]>>7))&0x3f,((s[6]<<5)|(s[7]>>3))&0x3f,((s[7]<<1)|(s[4]>>7))&0x3f]
    t=bytearray(8)
    for i in range(4): t[i]=(sbox(i*2,e[i*2])<<4)|sbox(i*2+1,e[i*2+1])
    t=perm(t,P,off=4)
    for i in range(4): b[i]^=t[4+i]
def des(blk):
    b=perm(blk,IP); round_(b); return perm(b,FP)
SUB={0x00:0x2B,0x2B:0x00,0x6C:0x80,0x01:0x68,0x68:0x01,0x48:0x77,0x60:0xFF,0x77:0x48,0xB9:0xC0,0xC0:0xB9,0xFE:0xEB,0xEB:0xFE,0x80:0x6C,0xFF:0x60}
def shuffle(b): return bytearray([b[3],b[4],b[6],b[0],b[1],b[2],b[5],SUB.get(b[7],b[7])])
def decode(buf,flags,csize):
    buf=bytearray(buf)
    if flags&2:
        cycle=1; lop=10
        while csize>=lop: lop*=10; cycle+=1
        typ=0
    else: typ=1; cycle=0
    if cycle<3: cycle=3
    elif cycle<5: cycle+=1
    elif cycle<7: cycle+=9
    else: cycle+=15
    cnt=0
    for lop in range(len(buf)//8):
        blk=buf[lop*8:lop*8+8]
        if lop<20 or (typ==0 and lop%cycle==0):
            buf[lop*8:lop*8+8]=des(blk)
        elif typ==0:
            if cnt==7:
                buf[lop*8:lop*8+8]=shuffle(blk); cnt=0
            cnt+=1
    return bytes(buf)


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
            if base in wanted and flags & 1 and base not in got:
                f.seek(46 + foff)
                raw = f.read(asize)
                if flags & 6: raw = decode(raw, flags, csize)
                p = os.path.join(into, base)
                open(p, 'wb').write(zlib.decompress(raw[:csize]))
                got[base] = p
    missing = set(wanted) - set(got)
    if missing: sys.exit('not found (or encrypted) in the GRF: ' + ', '.join(sorted(missing)))
    return got

def ff(args):
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error'] + args, check=True)

HITS = ['_enemy_hit_normal1.wav', '_enemy_hit_normal2.wav', '_enemy_hit_normal3.wav', '_enemy_hit_normal4.wav']
CRIT = '_hit_dagger.wav'  # a crit in Ragnarok is the weapon's hit sound: dagger and katar both use this one

def main(grf, out):
    os.makedirs(out, exist_ok=True)
    rnd = random.Random(20261203)
    with tempfile.TemporaryDirectory() as tmp:
        src = extract(grf, HITS + [CRIT], tmp)
        for i in range(1, 21):
            p, v = rnd.uniform(0.94, 1.07), rnd.uniform(0.75, 1.0)
            ff(['-i', src[HITS[(i - 1) % 4]], '-af', f'asetrate={22050 * p:.0f},aresample=44100,volume={v:.2f}',
                '-c:a', 'libvorbis', '-q:a', '6', os.path.join(out, f'hit{i:02d}.ogg')])
            p, v = rnd.uniform(0.95, 1.06), rnd.uniform(0.85, 1.0)
            ff(['-i', src[CRIT], '-af', f'asetrate={22050 * p:.0f},aresample=44100,volume={v:.2f}',
                '-c:a', 'libvorbis', '-q:a', '6', os.path.join(out, f'crit{i:02d}.ogg')])
    toc = os.path.join(out, 'Whack_Sounds.toc')
    if not os.path.exists(toc):
        open(toc, 'w').write('## Interface: 16001\n## Title: Whack Sounds (private)\n'
                             '## Notes: Your own hit sounds for Whack. Private: never shared.\n')
    print('wrote 40 sounds to', out)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
