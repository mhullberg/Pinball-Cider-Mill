# Pinball Cider Mill

Play Apple Multiball on Apple platforms or in an N64 emulator. Experiment with a small pinball table in [Vector Pinball](https://github.com/dozingcat/Vector-Pinball), then turn your edits into a standalone N64 ROM.

[Download the preview builds](https://github.com/mhullberg/Pinball-Cider-Mill/releases/tag/v0.1.0-preview) · [Watch N64 gameplay](N64/AppleMultiball/Apple-Multiball-Gameplay.mp4) · [Read the design research](Research/Astra-01.md)

![Apple Multiball on Mac](Native/Evidence/Mac.png)

## Grand Harvest for Windows

[Download the 2026 preview](https://github.com/mhullberg/Pinball-Cider-Mill/releases/tag/v0.2.0-preview) · [Play and build tables](Windows/README.md)

![Grand Harvest attract display](Windows/Evidence/attract.png)

Play a four-flipper table, design a new bumper layout, or try gravity toward either side, the top or both outer edges. The Windows x64 package includes a C# WebView2 host and an offline browser edition. The original Apple and N64 games remain separate.

## Play Apple Multiball

Keep three apples in play, light the bumpers and fill the cider press over three waves.

| Edition | Where to start |
| --- | --- |
| [Classic](Native/README.md) | Open Native/PCM.xcodeproj for Mac, iPhone or iPad. Use Space to launch and Z and / to flip on Mac. |
| [Physics Trial](PhysicsTrial/README.md) | Open PhysicsTrial/PCM.xcodeproj to compare rolling, spin, flipper contact and impact feedback. Run PhysicsTrial/check.sh for the regression tests. |
| [N64 homebrew](N64/AppleMultiball/README.md) | Extract [Apple-Multiball.zip](N64/AppleMultiball/Apple-Multiball.zip) and load the .z64 in an NTSC-compatible emulator. A launches and L/R flip. |

The two Apple apps have separate preferences. The preview Mac builds are ad hoc signed for Apple Silicon and have not been notarized. macOS may block downloaded builds. You can build from source with Xcode. Both apps support extended controller inputs through Game Controller. Shoulder buttons flip, the D-pad nudges and A launches or pauses.

Classic ran on Mac and in iPhone and iPad simulators. The [trial tests](PhysicsTrial/results.txt) also ran in an [iPhone simulator](PhysicsTrial/simulator.txt). The physics parameters still need calibration against a real machine. Controller feel, physical iPhone haptics and original N64 hardware remain unverified.

Apple Multiball uses hand-built tables. The [widescreen concept](Brand/PCM/Apple-Multiball-Wide.png) inspired the separate Grand Harvest prototype. Its JSON tables currently run only in Grand Harvest.

## Try the N64 exporter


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
- Read the [architecture study](Research/Astra-01.md) and [editor model tests](Research/Editor-check.md). The native Swift editor is still planned.
- Browse the [icon and animation concepts](Brand/PCM).

Both silent NTSC ROMs ran in Mupen64Plus-Next on Apple Silicon through Hull-Crisp. Original console hardware and flash cartridges remain untested.

## License

[MIT](LICENSE) covers the original project code and example tables. The [libdragon bootloader](N64/libdragon-license.md) has its own terms. Keep the notices with redistributed builds. The project does not claim ownership of tables or artwork you create.
