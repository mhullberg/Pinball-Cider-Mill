# Pinball Cider Mill — Research fixture 01

> For graphical tests use [probe-interactive.json](probe-interactive.json). The [Mac verification](Mac-01/README.md) found an additional launch-zone requirement after this study.

**The original fixture passed the editor-model round trip.** I also discovered a missing timing property that matters for interactive playtesting.

## Exact original fixture

Filename `probe.json`
Size 828 bytes
Encoding UTF-8 without BOM, LF line endings, including one final newline.

**SHA-256**
```text
172e389341820fad1ee91d6515743ae4d62cd2d5497bec2acc8b155a8fad4df2
```

```json
{
  "width": 16, "height": 24, "gravity": "8", "ballradius": "0.35",
  "launchPosition": ["8","3"], "launchVelocity": [0,17],
  "launchVelocityRandomDelta": [0,0], "mercyBallDuration": 0,
  "elements": [
    {"class":"WallElement","id":"west","position":[1,0,1,23]},
    {"class":"WallElement","id":"east","position":[15,0,15,23]},
    {"class":"WallElement","id":"top","position":[1,23,15,23]},
    {"class":"WallElement","id":"drain","position":[1,1,15,1],"kill":true},
    {"class":"FlipperElement","id":"left","position":[3,5],"length":3,"minangle":-25,"maxangle":28,"upspeed":12,"downspeed":6},
    {"class":"FlipperElement","id":"right","position":[13,5],"length":-3,"minangle":-25,"maxangle":28,"upspeed":12,"downspeed":6},
    {"class":"BumperElement","id":"pop","position":[8,16],"radius":1,"kick":3,"score":100}
  ]
}
```

## Additional verification completed

Upstream revision [Vector Pinball 175aefbe22ccf7ad5249d92300e37b7466d1d634](https://github.com/dozingcat/Vector-Pinball/tree/175aefbe22ccf7ad5249d92300e37b7466d1d634).

I compiled and exercised the actual upstream editor model classes headlessly, extending the earlier serializer-only test.

| Test | Result |
|---|---|
| Parse and instantiate all seven editable elements | Passed |
| Create editor property snapshot, serialize, reopen | Passed |
| Preserve all original properties and values | Passed |
| Move bumper from `[8,16]` to `[9,17]` | Passed |
| Change score from 100 to 125 and reopen | Passed |
| Undo and redo through upstream `UndoStack` | Passed |
| Restore original position and score | Passed |
| Replay restored fixture against original physics traces | Identical |

The editor reformats JSON and sorts keys. The saved and restored versions preserved semantic equality with the original fixture.

Both saved and restored files produced this SHA-256 in my environment.

```text
b21f85fd34b95b3cf24a7584fd1f5fdb1c25068f041ac4649856354f8219626c
```

### Source inspection

The relevant upstream classes are linked below.

- [EditorWindow.java](https://github.com/dozingcat/Vector-Pinball/blob/175aefbe22ccf7ad5249d92300e37b7466d1d634/editor/src/com/dozingcatsoftware/vectorpinball/editor/EditorWindow.java) — file loading, editing initialization and UTF-8 save.
- [EditableField.java](https://github.com/dozingcat/Vector-Pinball/blob/175aefbe22ccf7ad5249d92300e37b7466d1d634/editor/src/com/dozingcatsoftware/vectorpinball/editor/elements/EditableField.java) — deep copies and snapshot reconstruction.
- [EditableFieldElement.java](https://github.com/dozingcat/Vector-Pinball/blob/175aefbe22ccf7ad5249d92300e37b7466d1d634/editor/src/com/dozingcatsoftware/vectorpinball/editor/elements/EditableFieldElement.java) — property preservation and editable-class construction.
- [ElementInspector.java](https://github.com/dozingcat/Vector-Pinball/blob/175aefbe22ccf7ad5249d92300e37b7466d1d634/editor/src/com/dozingcatsoftware/vectorpinball/editor/inspector/ElementInspector.java) — suppresses property changes while populating controls.

Decimal inspector edits can convert numerical values into strings. Any future importer should account for both representations.

## Important correction for GUI testing

The original fixture omits `targetTimeRatio`. The upstream loader defaults this property to zero, and the interactive [FieldDriver.java](https://github.com/dozingcat/Vector-Pinball/blob/175aefbe22ccf7ad5249d92300e37b7466d1d634/core/src/main/java/com/dozingcatsoftware/vectorpinball/model/FieldDriver.java) multiplies elapsed simulation time by it.

The previous research harness supplied explicit fixed timesteps, concealing this issue.

I confirmed the effect headlessly using the driver's timing calculation.

| Configuration | Ratio | Ball position after 60 nominal frames |
|---|---:|---|
| Original fixture | 0 | `(8.0, 3.0)` |
| Corrected fixture | 1 | `(8.0, 13.246122)` |

For interactive testing, create a separate `playable.json` by inserting this line immediately after the opening brace.

```json
  "targetTimeRatio": "1",
```

The resulting file should have SHA-256:

```text
961ec7d91672c180cedfed331d0870a6d786433575983eb84c7fd2f58098e5e9
```

I verified that this corrected version also reproduces all three original fixed-step physics traces.

## Mac Studio reproduction

With Java 23 or later available, save the original fixture and run:

```bash
shasum -a 256 probe.json

sed '1a\
  "targetTimeRatio": "1",
' probe.json > playable.json

shasum -a 256 playable.json

git clone https://github.com/dozingcat/Vector-Pinball.git
cd Vector-Pinball
git checkout 175aefbe22ccf7ad5249d92300e37b7466d1d634

./gradlew :editor:run
```

Then perform the outstanding GUI verification.

1. Open `playable.json`.
2. Confirm the seven elements and launch settings.
3. Move the bumper and change its score to 125.
4. Save As, close and reopen.
5. Confirm the changes persisted.
6. Restore the original bumper position and score.
7. Start play and verify launch, bumper scoring and drain.

The original headless reference result at 240 Hz was a bumper callback on tick 209, drain on tick 440, final score 100 and zero live balls. Interactive timing may differ.

**Verification boundary:** The editor data model, undo stack, serialization and simulation were actually executed. JavaFX window behavior, inspector interaction, mouse dragging and graphical playtesting remain unverified.

No PCM architecture decision has been adopted. This is research evidence for the coordinator and owner.
