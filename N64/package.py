from pathlib import Path
import hashlib,struct
rom=bytearray(Path('ipl3.bin').read_bytes())
assert hashlib.sha256(rom).hexdigest()=='f522db2e31a701f82597f399e76d55c9487760d015aff9d90176b463ae39a068'
rom[32:52]=b'PCM MILL TEST'.ljust(20)
rom[59:64]=b'NPCE\0'
rom+=Path('build/game.bin').read_bytes()
assert len(rom)<0x101000
rom=rom.ljust(0x200000,b'\0')
# 6102 CRC for tools expecting conventional header checksums.
mask=0xffffffff
a=b=c=d=e=f=0xf8ca4ddc
for word, in struct.iter_unpack('>I',rom[4096:0x101000]):
    if f+word>mask:d=(d+1)&mask
    f=(f+word)&mask
    c^=word
    n=word&31
    r=((word<<n)|(word>>(32-n)))&mask
    e=(e+r)&mask
    b^=r if b>word else f^word
    a=(a+(e^word))&mask
struct.pack_into('>II',rom,16,f^d^c,e^b^a)
Path('PCM-Mill-Test.z64').write_bytes(rom)
print(hashlib.sha256(rom).hexdigest())
