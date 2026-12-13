#!/bin/sh
set -eu
cd "$(dirname "$0")"
: "${ZIG:=zig}"
mkdir -p build
python3 table.py "${1:-../Research/probe-interactive.json}"
"$ZIG" -cc1 -triple mips-unknown-elf -mrelocation-model static -target-cpu mips2 -target-feature +noabicalls -target-feature -fp64 -target-abi o32 -mfloat-abi hard -ffreestanding -ffp-contract=off -emit-obj -O2 -I build game.c -o build/game.o
"$ZIG" ld.lld -m elf32btsmip -T link.ld --oformat=binary build/game.o -o build/game.bin
python3 package.py
