# Apple Multiball · Physics Trial

This experiment uses the same Apple Multiball table as [Classic](../Native/README.md). Its separate bundle identifier keeps scores and preferences independent. Open PCM.xcodeproj in Xcode and select the PCM scheme for Mac or an iOS simulator. Deployment targets are macOS 14 and iOS 17.

## Compare by feel

Open PCM Physics Trial.app or PCM Player.app on the Mac. Press Space to launch. On the first run keep your hands off the controls and watch the launch height and rebound decay. In a fresh wave use Z and / or the arrow keys to catch and release apples. Try a shot close to a pivot, then allow one to roll toward the tip before flipping. A and D nudge, Space pauses or advances. Use the speaker to mute. The mobile build has a separate phone icon on haptic-capable hardware. Tap it to enable touch feedback, which starts off. Unsupported devices retain sound and visual cues.

## Measured and assumed

The original 180 × 240 canvas represents 486 × 648 mm including the artwork. One unit is 2.7 mm. The pictured apples represent 27 mm, 80 g balls. The compact table uses a nominal 6.5° pitch, gravitational acceleration 9.81 m/s², a 5/7 solid-sphere rolling factor and constant rolling deceleration of 0.014 g cos(pitch). A free one-second roll from rest moved 0.3286 m and reached 0.6568 m/s.

240 ticks per second each contain 8 integration steps. The display clock carries fractional ticks, limiting catch-up to 250 ms after a stall. A normal-axis spin variable couples to sliding at walls through tangential impulses limited to 18% of normal impulse. Spin decays at 1.6 per second. The check for passive surfaces compares planar translation plus sidespin energy before and after contact. Restitution is 0.77 for rails and 0.90 for equal-mass ball pairs. There is no arbitrary speed clamp. Slings, bumpers, moving flippers and nudges can add energy. Two short guide rails extend the original pivots into the press. The only exit is the central throat at y > 201 and |x − 90| < 23.

Flippers sweep 51° at 920°/s up and 510°/s down. Contact uses instantaneous surface velocity at the projected lever arm. The same 0.162 m/s incoming perpendicular shot at 13.5 mm and 62.1 mm from the pivot returned at 0.508 and 1.890 m/s respectively.

Feedback uses relative normal speed and mass to estimate incoming energy. Powered hits add a cue for the actuator. Individual effects have a 7-tick cooldown and a 0.09 mJ threshold. Gain scales with the square root of energy up to 35 mJ. Synthesized sound and optional UIKit impact requests follow tick offsets within each rendered batch. Phone taps have an additional 45 ms minimum interval. Timing and perceived intensity depend on hardware.

## Reproduce

With Xcode selected, run ./check.sh from this directory. Tests/main.swift is the local regression gate for future generated layouts. Keep the contact tests and replay, and adapt the boundary and exit assertions to each new table. Replay uses identical tick-indexed inputs at 30, 60, 90, 120 and 144 Hz for ten seconds. It compares ball states, scores, angles and pulse streams. The fast-shot sweep tests 360 directions from one position at 8 m/s for two seconds, checking boundaries each tick. This finite sample cannot guarantee containment at every speed or resolve all pinches.

Run the packaged Mac binary with --bench for a windowless first wave. The original packaged run produced 3,475 points in 3,056 ticks with 191 pulse events. The three-wave regression scored 14,625 here and 19,225 in Classic under the same scripted strategy. Scores are observations, not an accuracy metric. See results.txt and simulator.txt. Both release app targets built. Only the standalone tests ran on the iPhone simulator. No app was installed and no window was activated.

## Calibration still needed

Measure real slope, free-roll time, rebound height and spin loss on different materials, actuator travel under load and tip speed from high-speed video. Tune the model against repeated shots. This is a planar approximation with prescribed flipper motion, simplified rolling and no airborne play or cabinet tilt. Live controls, actual audio latency, physical haptic strength and subjective feel still require hands-on comparison. Grand Harvest, editor work and architecture choices remain separate.
