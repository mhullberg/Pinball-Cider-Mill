import ctypes as C, sys, struct, zlib
from pathlib import Path
if len(sys.argv) != 2:
    raise SystemExit("Usage: python3 test_mac.py /path/to/HullCrispSwift.app/Contents/Frameworks")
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
s=create(bytes(frameworks/'HullCrispN64.dylib'),bytes(Path('PCM-Mill-Test.z64').resolve()),bytes(tmp),bytes(tmp),b'n64',err,len(err))
if not s: raise RuntimeError(err.value)
def chunk(k,d):
    return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
raw=(tmp/"play.bgra").open("wb")
try:
    for i in range(720):
        mask=(1 if 220<=i<228 else 1024 if 235<=i<250 else 2048 if 260<=i<275 else 64 if 278<=i<281 else 1024 if 307<=i<325 else 1 if 490<=i<498 else 0)
        run(s,mask,0,0,0,0,None,None)
        if i>=20:
            w,h=C.c_uint(),C.c_uint()
            ptr=video(s,C.byref(w),C.byref(h),C.byref(C.c_double()))
            assert ptr and (w.value,h.value)==(640,240)
            raw.write(C.string_at(ptr,w.value*h.value*4))
        if i in (30,90,125,190,215,230,245,270,280,290,300,305,310,320,330,340,355,370,390,419,480,540,600,660,719):
            w,h=C.c_uint(),C.c_uint()
            ptr=video(s,C.byref(w),C.byref(h),C.byref(C.c_double()))
            if not ptr:continue
            w,h=w.value,h.value
            buf=bytearray(C.string_at(ptr,w*h*4))
            buf[0::4],buf[2::4]=buf[2::4],buf[0::4]
            buf[3::4]=b'\xff'*(w*h)
            rows=b''.join(b'\0'+buf[j*w*4:(j+1)*w*4] for j in range(h))
            (tmp/f'{i}.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows))+chunk(b'IEND',b''))
            print(i,w,h,zlib.crc32(rows),flush=True)
finally:
    raw.close()
    destroy(s)
