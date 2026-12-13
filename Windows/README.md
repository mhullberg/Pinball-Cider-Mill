# Grand Harvest • Windows preview 0.2

[Download the preview](https://github.com/mhullberg/Pinball-Cider-Mill/releases/tag/v0.2.0-preview) and extract the ZIP. Open **GrandHarvest.exe** on Windows x64 with the Microsoft Edge WebView2 Runtime. The self-contained .NET executable is unsigned. For a browser-only option, open **GrandHarvest.html** in Edge. No server or AI account is needed to play. The two editions store tables and high scores separately.

![Grand Harvest](Evidence/play.png)

## Play

Press a gamepad button while the game has focus. The attract display runs a demo until you start. Shoulder buttons or triggers control corresponding leaves on both pairs. A starts a wave, Menu pauses and D-pad left/right nudges. Optional rumble starts off and appears when the browser exposes a compatible actuator. Rumble support varies.

Use Space for launch, pause and replay. Z and / or the arrow keys flip both pairs. Q W O P operate the four leaves independently. A and D nudge. Directions follow the cabinet. The game pauses on focus loss.

* Three waves per game. The last apple has eight seconds of protection at the start of each standard wave.
* Chain hits within 1.8 seconds for up to 5×. Fill the meter for extra apples if the launch lanes are clear, 1,000 points and 12 seconds of double hit points. Up to four apples can be in play.
* Light every star to score 5,000 and start a 15-second rush. Spinners add 500. Drain into both barrels for a 2,000-point bonus.
* The top panel tracks wave, star lights, score and multiball progress. The bottom strip reports combos, ball count and save time. The end display summarizes the game.

## Make a table

Open **Studio**. Choose a part, set points and click empty felt. Select an existing item and click its new location to move it. Update changes type and score. Remove, Undo, Factory and Cancel let you experiment. Save & play restarts with the draft. Export JSON to keep a portable copy, then use Import in either edition. Browser data can be cleared. Rails, presses, flipper pivots and launcher positions are fixed in this preview.

![Previewing an edit](Evidence/edit.png)

**Suggest edit** uses a small offline nearest-example classifier and a placement search. It handles one short request at a time. Try “Add two bumpers on the left worth 250 points”, “Add a spinner”, “Set slope to 7”, “Ball save 12 seconds”, “Multiball after 5 hits” or “Gravity at the top”. Inspect the preview before applying. Imported and proposed tables must fit the part, clearance and parameter limits. A legal layout can still play poorly.

**Ask Ollama** is optional in the Windows host. It sends the draft and your request to an existing Ollama service on 127.0.0.1 port 11434, using the first listed model. Use a local text model you trust. Model names containing “cloud” are rejected. No model is bundled. The game accepts only validated JSON edits and never executes generated code. If the model is unavailable use Suggest edit. Live model inference has not been tested in the Windows host.

## Gravity and physics

[Side gravity](Evidence/side.png) rotates the whole playfield including launches, bumpers, rails and exits. Up turns the mills overhead. Left and right keep proportions, with room for side instruments on wide displays. [Twin Mills](Evidence/split.png) mirrors a linked layout across two opposing fields. Shoot through the center gate and the apple falls toward the other side. Lights, controls and progression are shared. Edits affect both halves.

Grand Harvest uses a separate 480 Hz JavaScript simulation. The C# WinForms app hosts that same game with WebView2. The model uses a nominal 27 mm apple, 6.5° pitch, rolling resistance, sidespin, moving flipper contacts, equal-mass ball impacts and powered bumpers. A stuck-ball assist relaunches a ball after 1.6 seconds at very low speed. Heights, ramps, cabinet tilt and material calibration remain future work. This is an experimental planar model. The original Swift and N64 simulations have not changed.

## Build and verify

From Windows/ run the following with Python 3, Node 20 and .NET SDK 10.

    python build.py
    node tests.cjs
    dotnet publish -c Release -o .build/win

For browser tests install playwright-core 1.56.1 with npm under .build, set EDGE to the Microsoft Edge executable path, then run node browser-tests.cjs. The generated HTML in .build embeds the image and scripts. The C# project embeds that file when published.

The release was cross-built on Apple Silicon. Tests covered physics, AI edit validation, three waves, scoring, 16 tick replay combinations, split transfer and 48 stress runs. Headless Edge on Mac verified launch, flippers, pause, saved edits and click mapping in all five layouts. Windows launch, physical gamepad, rumble, perceptual audio and Ollama inference remain unverified. Retain the included license and runtime notices.
