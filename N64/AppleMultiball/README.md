# Apple Multiball

A standalone, original Nintendo 64 homebrew game for Pinball Cider Mill. Open Apple-Multiball.z64 in an N64 emulator. The video is an emulator replay with the game's own audio.

## Controls

- A starts a game, launches the next wave or replays after game over.
- L and R flip the left and right leaves. Release to lower them.
- D-pad left or right nudges the apples. Wait 0.4 seconds between nudges.
- Start pauses and resumes during play. It also works like A between waves.

Each wave releases three apples together. Keep them in play with the green leaves. A hit on a round bumper scores 100 and lights the corresponding lamp. Light all three for another 500, then repeat. Side slingshots score 25. Each apple entering the press earns 50 and filling the cider meter adds 250. The game ends after three waves.

## Implementation and verification

The game uses the PCM prototype's CPU framebuffer, controller polling, compiler and libdragon IPL3. A separate C game loop handles four physics steps per update, ball contacts, leaf pivots, bumpers, scoring, rotating gears and four synthesized voices. Art.swift prepares the title and table from the original PCM art and drawn geometry. This hand-built table is independent of the seven-element JSON exporter.

Tested on Apple Silicon through Hull-Crisp's Mupen64Plus-Next core with scripted input. The 36-second replay shows a complete 9,100-point game. Frames 570, 1080, 1470 and 2160 document the wave changes and final score. The extended run also started another game. No physical controller, flash cartridge or original console was tested. This build targets NTSC.

## Rebuild on macOS

From this directory, run the following with Swift, Python 3 and Zig 0.14.1. The build uses the parent N64 tools and the artwork in Brand/PCM. Build in a scratch checkout to keep the supplied ROM intact. Rendering can vary with system fonts.

    ZIG=/path/to/zig sh build.sh

The optional verification tools require the Mac Hull-Crisp host and N64 framework. From a fresh checkout with about 1.5 GB free, move the existing gameplay MP4 aside before encoding.

    python3 replay.py "/path/to/HullCrispSwift.app/Contents/Frameworks"
    swift Movie.swift

The script runs 2,190 emulator frames. The first 20 boot frames are omitted. Movie.swift doubles the scanlines for 4:3 output and encodes 60 frames per second.

## Notices

The archive includes the MIT license for the project code and the libdragon notice for the bootloader. The artwork and music are original to this project.
