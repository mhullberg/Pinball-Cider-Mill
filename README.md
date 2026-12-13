# Pinball Cider Mill

Design a pinball table on a computer and play it on a Nintendo 64. This early prototype turns a small [Vector Pinball](https://github.com/dozingcat/Vector-Pinball) table into a standalone N64 cartridge image.

<p align="center"><img src="Brand/PCM/Apple-Multiball.png" alt="Concept art of leaf flippers feeding apples into a brass-geared cider mill" width="760"></p>

*Apple Multiball* is concept art for the export sequence. The playable demo uses a simple seven-part test table.

## Play the demo

[Download both ROMs and notices](https://raw.githubusercontent.com/mhullberg/Pinball-Cider-Mill/main/N64/PCM-N64.zip) · [Watch emulator gameplay](N64/PCM-Gameplay.mp4) · [SHA-256 checksums](N64/checksums.txt)

Extract the ZIP and open a `.z64` file in an N64 emulator. The two builds show how moving one bumper and changing its score in the editor affects gameplay.

| Cartridge | Bumper center | Points per hit |
| --- | --- | --- |
| [Mill Test](https://raw.githubusercontent.com/mhullberg/Pinball-Cider-Mill/main/N64/PCM-Mill-Test.z64) | (8, 16) | 100 |
| [Edited table](https://raw.githubusercontent.com/mhullberg/Pinball-Cider-Mill/main/N64/PCM-Edited-125.z64) | (9, 17) | 125 |

<p align="center"><img src="N64/evidence/310.png" width="320" height="240" alt="Mill Test with the left flipper raised"> <img src="N64/evidence/edited.png" width="320" height="240" alt="Edited table after scoring 125 points"></p>

The first ball launches automatically. On Mill Test, tap left on the D-pad just after hitting the bumper, then flip with **L** as the ball comes down. Otherwise the ball falls straight between the flippers.

| N64 control | Action |
| --- | --- |
| L / R | Left / right flipper |
| D-pad left / right | Nudge |
| A | Launch the next ball or replay after three balls |
| Start | Restart |

## Build and explore

- [Build the ROMs](N64/README.md) with Python 3 and Zig 0.14.1. The C runtime runs on the N64. The converter currently accepts only the reference layout with changes to bumper position and score.
- [Open the interactive table](Research/probe-interactive.json) in Vector Pinball. The [Mac test notes](Research/Mac-01/README.md) explain the launch settings and how the edited table was verified.
- Read the [architecture study](Research/Astra-01.md) and [editor model tests](Research/Editor-check.md). The native Swift editor and C# Windows frontend are planned.
- Browse the [icon and animation concepts](Brand/PCM).

Both silent NTSC ROMs ran in Mupen64Plus-Next on Apple Silicon through Hull-Crisp. Original console hardware and flash cartridges remain untested.

## License

[MIT](LICENSE) covers the original project code and example tables. The [libdragon bootloader](N64/libdragon-license.md) has its own terms. Keep the notices with redistributed builds. The project does not claim ownership of tables or artwork you create.
