# Pinball Cider Mill — Research assignment 01

**Recommendation:** Use the existing Vector Pinball editor as a temporary authoring environment, build an independent Swift importer and compiler, and share a compact C simulation and rules engine between desktop playtesting and Nintendo 64.

Prove that pipeline on original N64 hardware before investing in two native editors.

See the [original fixture](probe.json), [editor follow-up](Editor-check.md) and [subsequent N64 experiment](../N64/README.md). This study predates the Mac and emulator tests.

## 1. Principal findings

| Approach | First playable N64 table | Long-term suitability |
|---|---|---|
| Extend an existing editor | Moderate effort | JavaFX dependencies and GPL maintenance |
| **Existing editor with independent exporter** | **Shortest path** | Strong transitional architecture |
| New native editors with import tools | Highest initial effort | Preferred eventual product experience |

[Vector Pinball](https://github.com/dozingcat/Vector-Pinball/tree/175aefbe22ccf7ad5249d92300e37b7466d1d634) is the strongest starting point. Its editor already provides mechanical components, field editing, scoring properties, JSON persistence and playtesting.

An important limitation emerged during source inspection. Its starter table contains Groovy logic, and all nine bundled tables reference custom Java delegates. Pinball Studio should support a documented subset of its format and explicitly reject unsupported behavior.

## 2. Evidence from tests actually performed

I compiled the upstream Vector Pinball core and its editor's JSON serialization utilities headlessly, using original test content.

| Test | Observed result |
|---|---|
| Original table JSON round trip | Passed |
| Bumper scoring | 100 points |
| Bumper contact | Tick 209 |
| Drain | Tick 440, zero remaining balls |
| Left and right flipper shots | Nearly mirrored trajectories |
| Repeated execution | Identical recorded traces |
| Fresh checkout reproduction | Passed |

Each flipper test produced five contact-end callbacks. That finding supports implementing explicit hit qualification and scoring safeguards.

I also tested 24 combinations of speed, detection width and sampling frequency across 24,000 simulated crossing phases. In one illustrative case, simple position sampling at 240 Hz missed 23.2% of crossings. Swept collision detection deserves early attention.

## 3. Recommended architecture

| Component | Technology |
|---|---|
| Project model, validation and compilation | Portable Swift |
| Mac application | SwiftUI and native drawing |
| Windows application | C# and native desktop UI |
| Shared physics and rules | Portable C |
| N64 runtime | C with [libdragon](https://libdragon.dev/) |
| Reference tests and analysis | Python |
| Future asset integration | Optional FoxPi adapter |
| Future playback integration | Optional Hull-Crisp adapter |

My principal departure from the original preference is placing authoritative physics in shared C while retaining Swift ownership of the simulation API and authoring system. This substantially reduces the risk of desktop and console physics diverging.

Swift-to-.NET interoperability is credible through Swift 6.3's [C-compatible function exports](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0495-cdecl.md) and [.NET P/Invoke](https://learn.microsoft.com/en-us/dotnet/standard/native-interop/pinvoke). Windows deployment still requires verification.

For rules, I recommend a bounded event interpreter with declarative scoring cards. Native code generation can wait until profiling establishes a need.

## 4. Nintendo 64 feasibility

Proposed initial targets, all **estimates awaiting hardware measurements**:

| Resource | Target |
|---|---:|
| Base console memory | 4 MiB |
| Estimated resident allocation | 3,032 KiB |
| Remaining headroom | 1,064 KiB |
| Display | 320 × 240, 16-bit |
| Physics frequency | 240 Hz |
| Physics and rules allowance | 1.04 ms per tick |

The proposed exporter produces an independent `.z64` game playable through an emulator or compatible flash cartridge. Dedicated cartridge manufacturing remains a separate undertaking.

## 5. Licensing findings

I inspected all eleven requested upstream repositories and recorded their revisions, dependencies and relevant source paths in the report.

Three findings deserve particular attention.

- **Vector Pinball** uses GPLv3. Keep it externally installed and independently implement the importer and runtime.
- **Visual Pinball** retains mixed licensing, including legacy commercial restrictions. Avoid incorporating its source into the product.
- **vpxtool** declares MIT in its manifest while its repository license contains Apache 2.0. Resolve that discrepancy before redistribution.

Box2D, vpin, vpinball2d and Pyrite64 offer useful permissively licensed references or reuse opportunities, subject to dependency review.

## 6. First experiment for the integration lead

Use the supplied original fixture to establish the smallest complete workflow.

1. Open, modify and resave it in the unmodified Vector editor.
2. Verify that geometry, IDs, mirrored flippers, launch settings, drain and scoring survive.
3. Compile the supported data into a shared gameplay representation.
4. Run the same recorded inputs through Mac playtest, N64 emulator and original hardware.
5. Compare collision order, state hashes, scores and drain outcomes.
6. Measure actual memory, frame timing and controller responsiveness.

The smallest experiment capable of disproving the editor recommendation is the first two steps. If required properties cannot survive an ordinary editor round trip without manual intervention, reconsider the authoring tool immediately.

## 7. Decisions reserved for the owner

- Accept an initial single-plane, single-ball construction kit.
- Approve Vector Pinball as a temporary external authoring tool.
- Approve shared C physics underneath Swift APIs.
- Confirm base-console compatibility and regional video requirements.
- Decide whether native Mac editing follows the first successful hardware demonstration.

**Verification limits:** Public source repositories were accessible. I did not run the graphical editors, compile Swift or .NET applications, generate an N64 ROM, or verify an emulator or physical console. The report contains separate Mac, Windows and N64 verification procedures.

No product implementation, publishing or changes to upstream projects were performed. The research is ready for coordinating-chat review.
