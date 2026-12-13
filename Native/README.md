# Apple Multiball

Open [PCM.xcodeproj](PCM.xcodeproj) with Xcode 16 or later. Select the PCM scheme and My Mac or an iOS simulator, then press Command-R. Deployment targets are macOS 14 and iOS 17. Physical mobile devices need a signing team.

## Play

Keep three apples bouncing for as long as possible. Each bumper hit earns 100 points. Light all three for 500 extra, then repeat. Slingshots earn 25. Each apple reaching the press scores 50 and completing the wave adds 250. There are three waves per game.

| Action | Mac | Touch or mouse | Extended controller |
| --- | --- | --- | --- |
| Launch, pause, resume, advance, replay | Space or Return | Gold button | A or Menu |
| Left and right leaf flippers | Z and / or arrow keys | Hold Left or Right | Shoulder buttons |
| Nudge | A and D | Arrows beside gold button | D-pad left and right |

The speaker button toggles sound. High scores and sound preferences are stored locally. Leaving the active game pauses it.

## Shared code

[Mill.swift](Player/Mill.swift) runs the simulation at 240 steps per second in table coordinates. [Playfield.swift](Player/Playfield.swift) draws the moving parts in a SwiftUI Canvas over artwork adapted from the PCM concept. [PCM.swift](Player/PCM.swift) handles layout, timing, controls and persistence. [Audio.swift](Player/Audio.swift) synthesizes the effects. The app contains one fixed table with its own geometry and physics. It does not load editor files or ROMs.

## Checks

Run the simulation regression from this directory.

```sh
mkdir -p .build
swiftc Player/Mill.swift Tests/main.swift -o .build/PCMNativeTests
.build/PCMNativeTests
```

The test covers launch, flipper travel, pause, nudge cooldown, bonuses, three waves and replay. Pass `--demo` to the app for automatic play. On Mac, `--verify` posts keyboard events inside the app and writes snapshots to the directory specified by PCM_OUTPUT or the temporary directory. Both modes mute effects and leave the saved best score alone.

[Mac](Evidence/Mac.png) · [iPhone simulator](Evidence/iPhone.png) · [iPad simulator](Evidence/iPad.png)
