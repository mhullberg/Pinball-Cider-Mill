import ctypes as C, sys, struct, zlib
from pathlib import Path
if len(sys.argv) < 2:
    raise SystemExit("Usage: python3 replay.py /path/to/HullCrispSwift.app/Contents/Frameworks")
frameworks=Path(sys.argv[1]).resolve()
host=C.CDLL(str(frameworks/'HullCrispAtariHost.dylib'))
def fn(name,result,*args):
    f=getattr(host,name)
    f.restype=result
    f.argtypes=args
    return f
p=C.c_void_p
create=fn('hc_atari_create',p,*([C.c_char_p]*5),p,C.c_size_t)
run=fn('hc_console_run_analog',None,p,C.c_uint16,*([C.c_int16]*4),p,p)
video=fn('hc_atari_video',p,p,p,p,p)
destroy=fn('hc_atari_destroy',None,p)
tmp=Path('build/test').resolve()
tmp.mkdir(exist_ok=True)
err=C.create_string_buffer(1024)
s=create(bytes(frameworks/'HullCrispN64.dylib'),bytes(Path('Apple-Multiball.z64').resolve()),bytes(tmp),bytes(tmp),b'n64',err,len(err))
if not s: raise RuntimeError(err.value)
def chunk(k,d):
    return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
audio=fn('hc_atari_audio',p,p,p,p)
def input_at(i):
    if i==115 or i>190 and i%100==0:return 1
    if i<130 or i>1050:return 0
    return ((1024 if i%52<9 else 0) |
            (2048 if (i+15)%49<9 else 0) |
            (64 if i%211==30 else 128 if i%197==81 else 0))

length=int(sys.argv[2]) if len(sys.argv)>2 else 2190
try:
    with (tmp/'play.bgra').open('wb') as raw,(tmp/'play.pcm').open('wb') as sound:
        for i in range(length):
            run(s,input_at(i),0,0,0,0,None,None)
            w,h=C.c_uint(),C.c_uint()
            ptr=video(s,C.byref(w),C.byref(h),C.byref(C.c_double()))
            if i<20 or not ptr:continue
            w,h=w.value,h.value
            if (w,h)!=(640,240):raise ValueError((w,h))
            pixels=C.string_at(ptr,w*h*4)
            if length<=2400:raw.write(pixels)
            n,rate=C.c_size_t(),C.c_double()
            samples=audio(s,C.byref(n),C.byref(rate))
            if samples:sound.write(C.string_at(samples,n.value*4))
            if i%30==0:
                buf=bytearray(pixels)
                buf[0::4],buf[2::4]=buf[2::4],buf[0::4]
                buf[3::4]=b'\xff'*(w*h)
                rows=b''.join((b'\0'+buf[j*w*4:(j+1)*w*4])*2 for j in range(h))
                (tmp/f'{i}.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,2*h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b''))
                print(i,rate.value,n.value,sound.tell(),zlib.crc32(rows),flush=True)
finally:
    destroy(s)

import wave
with wave.open(str(tmp/'sound.wav'),'wb') as sound:
    sound.setparams((2,2,44100,0,'NONE',''))
    sound.writeframes((tmp/'play.pcm').read_bytes())
