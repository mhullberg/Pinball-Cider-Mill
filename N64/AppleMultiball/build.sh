#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
: "${ZIG:=zig}"
swiftc -module-cache-path "$PWD/build/modules" Art.swift -o build/art
build/art
python3 - <<'PY'
import math
from pathlib import Path
with Path("build/trig.h").open("w") as f:
    f.write("static const float sine[]={")
    for i in range(360):
        f.write("%.8ff," % math.sin(math.radians(i)))
    f.write("};\n")
PY
"$ZIG" -cc1 -triple mips-unknown-elf -mrelocation-model static -target-cpu mips2 -target-feature +noabicalls -target-feature -fp64 -target-abi o32 -mfloat-abi hard -ffreestanding -ffp-contract=off -emit-obj -O2 -I build game.c -o build/game.o
"$ZIG" ld.lld -m elf32btsmip -T ../link.ld --oformat=binary build/game.o -o build/game.bin
cp ../ipl3.bin build/
mkdir -p build/build
cp build/game.bin build/build/
(cd build && python3 ../../package.py)
python3 - <<'PY'
import hashlib
from pathlib import Path
rom=bytearray(Path("build/PCM-Mill-Test.z64").read_bytes())
# Title and cartridge ID are outside the boot checksum range.
rom[32:52]=b'PCM APPLE MULTIBALL'.ljust(20)
rom[59:64]=b'NAME\0'
Path("Apple-Multiball.z64").write_bytes(rom)
print(hashlib.sha256(rom).hexdigest(), " Apple-Multiball.z64")
PY
