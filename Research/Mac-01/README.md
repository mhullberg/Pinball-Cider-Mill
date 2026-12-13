# Mac Studio editor verification · 2026-12-13

Passed on Apple Silicon with Temurin 25.0.5.1, OpenJFX 25 and unmodified [Vector Pinball](https://github.com/dozingcat/Vector-Pinball/tree/175aefbe22ccf7ad5249d92300e37b7466d1d634). This is an automated JavaFX window test of a seven-element research table. It uses editor load/save methods with supplied paths, canvas drag handlers, the inspector text field, simulation buttons and synthetic Z and slash key events. Native file dialogs, physical inputs, subjective play feel and export are untested.

The cloud timing fix alone left a reproducible exception on flipper input. See [stack trace](missing-dead-zone.log). Field.removeDeadBalls expects four values even when the loader supplies an empty list. The [interactive table](../probe-interactive.json) sets targetTimeRatio to "1" and launchDeadZone to [17,0,18,1], outside this 16-unit-wide table. Keep the original fixed-step probe unchanged.

[Reopened](reopened.png) after moving the bumper from (8,16) to (9,17) and changing 100 to 125. Parsed JSON matched the expected edit and the [restored table](restored.json) matched every original interactive property. [Restored play](play11.png) awarded 100 then [drained](play24.png). The edited table [awarded 125](edited-play.png). Verified independent [left](flipper2.png) and [right](flipper4.png) activation and release. [Run log](run.log) indices are approximately 100 ms polls, not physics ticks.

## Reproduction

Use a fresh scratch folder. Copy MacProbe.java, compile.sh and run.sh into it, and copy the interactive fixture as playable.json. Use the pinned checkout as vp, the extracted arm64 JDK bundle as jdk, JavaFX 25 mac-aarch64 base, graphics and controls JARs in fx and the following Maven dependencies in jars.

- com.badlogicgames.gdx gdx and gdx-box2d 1.13.0, gdx-box2d-platform 1.13.0 natives-desktop, gdx-jnigen-loader 2.5.2
- com.googlecode.json-simple json-simple 1.1.1
- org.apache.groovy groovy 5.0.1

Run in a logged-in Mac GUI session.

```sh
mkdir -p classes/strings
cp vp/app/src/main/res/values/strings.xml classes/strings/
sh compile.sh $(find vp/core/src/main/java vp/editor/src -name '*.java') MacProbe.java
sh run.sh
```
