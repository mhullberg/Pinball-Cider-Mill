# Pinball Cider Mill · N64 proof of concept

Two NTSC 2 MiB big-endian ROMs built from the [interactive fixture](../Research/probe-interactive.json) and the [Mac editor save](../Research/Mac-01/edited.json). Open either .z64 directly in an N64 emulator. First launch is automatic. A launches subsequent balls and replays, Start restarts, L and R flip, D-pad left/right nudges. The reference launch is centered and will drain straight down without intervention. Nudge shortly after the first hit to line up a flipper.

## Scope

This isolated prototype uses a small C runtime with CPU rendering and a fixed 240 Hz simulation at nominal 60 Hz NTSC. It is silent. It implements the seven-part fixture, including its launch, gravity, flipper geometry and bumper. The converter checks the input against the fixed layout and supports moving the bumper and changing its score. It ignores editor timing and launch dead-zone metadata. Three balls, nudging, collision response, visual design and controls are prototype choices. No Box2D parity, general Vector importer, hardware compatibility or final architecture is claimed.

## Build

Use Zig 0.14.1 (compiler and LLD), Python 3 and a shell. Run from this directory. Each build writes PCM-Mill-Test.z64. Copy the result before building another variant.

    ZIG=/path/to/zig sh build.sh
    ZIG=/path/to/zig sh build.sh ../Research/Mac-01/edited.json

The included [libdragon compatibility IPL3](https://github.com/DragonMinded/libdragon/tree/e356bf3f56f7afbf7e5246329562f145965cfdfc/boot) is the only upstream ROM code used. See libdragon-license.md. The remaining runtime and art were created for this test.

## Mac verification · 2026-12-13

Used Hull-Crisp's Mac Mupen64Plus-Next core and host directly with isolated test memory. No library import. The core reported fallback to CIC 6102 for the open-source boot code and successfully booted both builds. Inputs are scripted. Captured frames show 100 after ball one, a left nudge and return between frames 300 and 320, and 300 on game end. The second ROM scored 125 with the bumper shifted to (9,17). See evidence/. The emulator reports 640×240 raw frames. Movie.swift doubles rows to display at 4:3 and encodes the 700 captured frames at 60 fps.

    python3 test_mac.py "/path/to/HullCrispSwift.app/Contents/Frameworks"
    swift Movie.swift

Use a fresh output folder or move PCM-Gameplay.mp4 first. The test produces about 430 MB of raw video in build/test. A Mac GUI session with video encoder access is required for the movie.
