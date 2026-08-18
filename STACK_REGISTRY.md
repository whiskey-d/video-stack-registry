# STACK_REGISTRY.md

The dependency brain for programmatic video. When a script says *"render a 3D tactical map of
this dataset,"* this file is how a coding agent knows which package to reach for — and which
ones are traps.

**Scope:** every library here is open source and usable on a monetized solo video channel,
unless its License column says otherwise. Read Part 0 before trusting any list you brought
from an LLM, a tutorial, or a 2024 blog post — several of the "standard picks" are dead.

---

## How to use this (the production protocol)

The architecture this registry assumes — proven in production on faceless-channel pipelines,
cheapest and most reproducible when the content can be *computed* rather than written:

```
domain engine  →  data/*.json  →  Remotion component  →  MP4
(computes truth)   (frozen)       (pure function of props)
```

Five steps, in order. Skipping step 2 is the single most common way these builds go wrong.

1. **Pick the truth source.** What computes the fact the video asserts? Stockfish, FastF1,
   awpy, CCXT. Never let the renderer decide what is true.
2. **Bake to JSON.** The engine runs once, offline, and writes `data/<scene>.json`. Renders
   read that file and nothing else. No API calls, no engine calls, no clock, no RNG at frame time.
3. **Choose the visual primitive** from Parts 4–10 by the *shape of the data*, not by vibes.
4. **Compose in Remotion.** The component is a pure function of `(props, frame)`.
5. **Verify by looking.** Pull a frame with ffmpeg and check it against the JSON that produced
   it. There is no test suite for "does this look right."

### Determinism is not optional

Remotion renders frames concurrently across workers, out of order. Anything nondeterministic
produces flicker that looks like a rendering bug and is actually a data bug:

- ❌ `Math.random()`, `Date.now()`, `new Date()` inside a component
- ❌ `fetch()` at frame time
- ❌ live physics stepping that depends on wall-clock or accumulated state
- ✅ seeded PRNG (`random()` from `remotion` — takes a seed, deterministic)
- ✅ physics **pre-baked** to a per-frame JSON array by pymunk/Rapier offline
- ✅ `delayRender()`/`continueRender()` for anything genuinely async at mount

---

## Verification legend

| Mark | Meaning |
|---|---|
| ✅ | Status confirmed by web check on **2026-08-18** |
| ⚠️ | Confirmed, but carries a caveat that will bite you |
| ❌ | **Do not use.** Dead, archived, or not open source. Replacement given. |
| — | High confidence, not re-verified this pass. Check before betting a channel on it. |

---

# Part 0 — Pressure test: corrections to the common list

The "standard" 25-library list that circulates in programmatic-video posts contains six
entries that are wrong in a way that costs real time or creates license exposure. Verified
2026-08-18.

| Common pick | Verdict | Reality | Use instead |
|---|---|---|---|
| **Mapbox GL JS** | ❌ | **Not open source since v2** (Dec 2020). Proprietary license, requires a Mapbox token and billing account. v1.x is the last BSD-3 release and is unmaintained. | **MapLibre GL JS** — BSD-3, community fork of Mapbox GL 1.13, actively developed |
| **Ergast API / ergast-py** | ❌ | **Shut down at the start of 2025.** Last data: 2024 season. | **Jolpica-F1** (`https://api.jolpi.ca/ergast/f1`) — drop-in compatible successor. FastF1 already routes through it |
| **Poliastro** | ❌ | **Archived 2023-10-14**, no further development | **hapsira** (MIT) — direct fork continuing from the archival commit |
| **nfl_data_py** | ❌ | **Repo archived 2025-09-25.** Deprecated by its own maintainers | **nflreadpy** — official nflverse successor, port of nflreadr |
| **VectorBT** | ⚠️ | Open-source version is **frozen at 0.28.1 and no longer actively maintained**. VectorBT PRO is closed-source and paid (~$20/mo, invite-only repo) | Pin `vectorbt==0.28.1` if you want it, or use **backtesting.py** / **NautilusTrader** for a genuinely maintained free path |
| **DefinedMotion** | ⚠️ | It **does exist** (`github.com/HugoOlsson/DefinedMotion`) — Three.js-based, hot-reload, TypeScript. But it is new and single-maintainer. | Fine to prototype with. **Do not build a channel on it.** Remotion or Motion Canvas for anything that must ship weekly |

Three more that are correct as commonly listed but carry caveats worth knowing up front:

| Entry | Caveat |
|---|---|
| **Awpy** ⚠️ | Now **2.0.2**, requires **Python ≥ 3.11**, backed by `demoparser2`, and returns **Polars** DataFrames — not pandas as commonly documented. 1.x tutorials will not run |
| **OpenSky** (via `traffic`) ⚠️ | **Basic auth was removed 2026-03-18.** OAuth2 client-credentials only; tokens expire in 30 min. `/flights` and `/tracks` are metered by a credit system that 429s when exhausted |
| **Remotion** ✅ | Free for individuals and for-profit orgs **up to 3 people**, including commercial and monetized video. At **4+ people it needs a paid company license** ($25/seat; $0.01/render for automators). Solo operation is fully covered |

And the biggest structural gap: **the common list has no audio layer at all.** For faceless
video, voice, forced alignment, captions and beat-sync are not accessories — they are the
format. See Part 12.

---

# Part 1 — Render substrate & composition

| Library | Lang | License | Reach for it when |
|---|---|---|---|
| **Remotion** ✅ | React/TS | Custom — free ≤3 people | **Default.** Anything with layout, typography, data, or React state |
| **FFmpeg** ✅ | C/CLI | LGPL/GPL | Mux, concat, transcode, frame extraction, loudness normalization |
| **Motion Canvas** — | TS | MIT | Hand-crafted vector technical animation with a GUI scrubber. Better than Remotion for *drawn* explanation, worse for data-driven layout |
| **Revideo** — | TS | MIT | Motion Canvas fork rebuilt for **automated pipelines** — headless render API, server-side rendering, templates. The pick if you want Motion Canvas aesthetics on a cron |
| **DefinedMotion** ⚠️ | TS | see repo | Experimental. Three.js scenes with hot reload. Prototype only |
| **Blender + `bpy`** — | Python | GPL | Real 3D: lighting, materials, physics sims, camera work no WebGL will match. Heavy — see Part 15 |

**Do not reach for:** After Effects scripting, Shotstack, Creatomate, or any hosted render API.
All proprietary, all metered, all break the $0-marginal-cost model.

---

# Part 2 — Remotion first-party ecosystem

These ship from the Remotion org, version-locked to core. Prefer them over third-party
equivalents — they already handle the frame-accuracy and determinism problems.

| Package | What it buys you |
|---|---|
| `@remotion/layout-utils` | **`measureText()`** — fit text to a box before rendering. Fixes the #1 Remotion bug: overflowing headlines on long data-driven strings |
| `@remotion/media-utils` | `getAudioData()`, `visualizeAudio()`, `getVideoMetadata()` — waveform arrays for audio-reactive scenes |
| `@remotion/captions` | The `Caption` type + `createTikTokStyleCaptions()` |
| `@remotion/install-whisper-cpp` ✅ | Downloads whisper.cpp, `transcribe()`, `toCaptions({tokenLevelTimestamps: true})`. **Use the `t_dtw` value, not offsets** — it is the accurate one |
| `@remotion/transitions` | `<TransitionSeries>` — wipes, slides, clock wipes with correct frame math |
| `@remotion/motion-blur` | `<Trail>` and `<CameraMotionBlur>` |
| `@remotion/effects` | Blur, glow, color effects |
| `@remotion/shapes` / `@remotion/paths` | Parametric SVG shapes; path length, interpolation, morphing — draw-on line animation |
| `@remotion/three` | React Three Fiber inside a Remotion frame loop (`<ThreeCanvas>`) |
| `@remotion/skia` | CanvasKit/Skia rendering — filters and shaders the DOM can't do |
| `@remotion/lottie` / `@remotion/rive` | Play After Effects (Lottie) and Rive files as Remotion sequences |
| `@remotion/gif` | Frame-accurate GIF playback (a raw `<img>` gif will desync) |
| `@remotion/google-fonts` | Typed, self-hosted font loading with no FOUT |
| `@remotion/tailwind-v4` | Tailwind in compositions |
| `@remotion/player` | Embed a scrubber in a review dashboard — the fastest way to approve scenes without rendering |
| `@remotion/lambda` | Cloud render fan-out — the escape hatch when local hardware is the wall |
| `@remotion/zod-types` | Schema-validate props so a bad JSON bake fails loudly instead of rendering garbage |

**Mediabunny** ✅ (MPL-2.0, `mediabunny`) — pure-TypeScript media toolkit: read, write and
convert MP4/WebM/MP3 in the browser, 25+ codecs, hardware-accelerated via WebCodecs, zero
dependencies. **Remotion is phasing out `@remotion/media-parser` and `@remotion/webcodecs` in
its favor** (announced 2025-09-01) — write new code against Mediabunny, not those two. Truly
open source: no Remotion company license needed even at 4+ people.

**Official agent skills:** `remotion-dev/skills` on GitHub publishes Remotion best-practice
skills for coding agents (`remotion-best-practices`, `remotion-create`, `remotion-markup`,
`remotion-render`, `remotion-captions`, `mediabunny`, and more). Vendor them into your
project's `.claude/skills/` — a video project without them silently loses that guidance.

---

# Part 3 — Motion & animation runtimes

| Library | License | Reach for it when |
|---|---|---|
| **GSAP** ✅ | Free, **all plugins**, incl. commercial | **Upgraded pick.** Since Apr 2025 (Webflow) every former Club plugin is free: **SplitText** (per-character/word/line reveals), **MorphSVG** (shape-to-shape), **DrawSVG** (line draw-on), ScrollTrigger, Inertia. Note: free but not OSI — see Part 16 |
| **Motion** (ex-Framer Motion) | MIT | Spring physics and layout transitions in React. Good for UI-flavored scenes |
| **Theatre.js** | Apache-2.0 | Keyframe *editor* over code — when hand-tuning easing beats writing it |
| **anime.js v4** | MIT | Small, imperative timeline; good for SVG attribute animation |
| **Lottie** (`lottie-web`) | MIT | Play designer-made After Effects animation. Pair with `@remotion/lottie` |
| **Rive** | MIT runtime | State-machine driven vector animation. Smaller and more interactive than Lottie |
| **Rough.js** | MIT | Hand-drawn/sketchy rendering — cheap way to make a diagram look human |

Remotion's built-in `spring()` and `interpolate()` cover most cases. Reach outside only when
they don't.

---

# Part 4 — Data visualization & statistical storytelling

| Library | Lang | License | Reach for it when |
|---|---|---|---|
| **D3.js** | JS | ISC | Bespoke anything. **Use it as a math library, not a DOM library** — `d3-scale`, `d3-shape`, `d3-array` compute the path, React renders it. Never let D3 mutate the DOM inside Remotion |
| **Visx** | React | MIT | D3 primitives as React components — the cleanest fit with Remotion |
| **Observable Plot** | JS | ISC | Fast exploratory charts with sane defaults; good for the research pass, not the hero shot |
| **Apache ECharts** | JS | Apache-2.0 | Canvas rendering of large datasets with built-in animation |
| **Plotly** | JS/Py | MIT | 3D surfaces, contour plots, heatmaps without writing WebGL |
| **Chart.js** | JS | MIT | Simple, fast, canvas. When the chart is a supporting element, not the subject |
| **uPlot** | JS | MIT | Tens of thousands of points at 60fps. Time-series where ECharts chokes |
| **Nivo** / **Recharts** | React | MIT | Batteries-included React charts. Fine for B-roll panels |
| **TradingView Lightweight Charts** | JS | Apache-2.0 | **Finance channels.** Candlesticks, volume, order-flow overlays that look native to traders |
| **Altair** / **Vega-Lite** | Py/JS | BSD/MIT | Declarative stats grammar — fastest path from a DataFrame to a defensible chart |
| **Matplotlib / Seaborn** | Py | PSF/BSD | Static frames baked to PNG when the Python engine already has the data |
| **HoloViews + Datashader** | Py | BSD | Millions of points rasterized server-side. When the dataset will not fit in a browser |

---

# Part 5 — 3D & spatial

| Library | Lang | License | Reach for it when |
|---|---|---|---|
| **Three.js** | JS | MIT | The web 3D standard. Camera rigs, particles, lighting |
| **React Three Fiber** | React | MIT | Declarative Three. **Use with `@remotion/three`**, and drive animation from `useCurrentFrame()` — never `useFrame()`, which is wall-clock and will desync |
| **drei** | React | MIT | R3F helper zoo: cameras, controls, text, environments. Saves days |
| **Rapier** (`@dimforge/rapier3d`) | Rust/WASM | Apache-2.0 | Deterministic physics that can run in-browser. Seed it and step by frame index, or pre-bake |
| **PyVista** | Py | MIT | Meshes and volumetric data inside the scientific Python stack |
| **Open3D** | C++/Py | MIT | Point clouds, registration, surface reconstruction |
| **MuJoCo** | C/Py | Apache-2.0 | Biomechanics, robotics, joint dynamics. DeepMind-maintained |

---

# Part 6 — High-performance 2D canvas

| Library | License | Reach for it when |
|---|---|---|
| **PixiJS** | MIT | Thousands of sprites at 60fps — esports minimaps, particle fields |
| **React-Konva** | MIT | Declarative canvas: bounding boxes, telestration, heatmap overlays |
| **Two.js** | MIT | One drawing API across SVG/Canvas/WebGL |
| **matter.js** | MIT | Simple 2D physics in-browser. Seed it or pre-bake |
| **CanvasKit / Skia** | BSD | Via `@remotion/skia` — shaders, blend modes, filters beyond CSS |

---

# Part 7 — Maps, globes & geospatial

| Library | License | Reach for it when |
|---|---|---|
| **MapLibre GL JS** ✅ | BSD-3 | **Base map layer. Replaces Mapbox GL JS.** Vector tiles, custom styling, camera routing |
| **deck.gl** | MIT | Millions of GPS points, arcs, trip layers. Composes over MapLibre |
| **kepler.gl** | MIT | deck.gl with a UI — good for finding the visual before you code it |
| **CesiumJS** ⚠️ | Apache-2.0 | 3D globes, time-dynamic orbits and flight paths. **The library is free; Cesium ion terrain/imagery tiles are a paid service.** Use free terrain or self-host |
| **globe.gl** | MIT | The "arcs over a spinning globe" shot in ~20 lines |
| **Leaflet** | BSD-2 | Lightweight raster maps when WebGL is overkill |
| **GeoPandas** | BSD-3 | Shapefiles/GeoJSON in pandas |
| **OSMnx** | MIT | Street networks from OpenStreetMap as graphs — city layouts, routing, block geometry |
| **rasterio / xarray / cartopy** | BSD/Apache | Satellite rasters, climate grids, projections |
| **Natural Earth** | Public domain | Free basemap vectors — coastlines, borders, no attribution or token |

---

# Part 8 — Networks & graph theory

| Library | License | Reach for it when |
|---|---|---|
| **Cytoscape.js** | MIT | Graph layout with real algorithms — flows, dependencies, contract routing |
| **force-graph / 3d-force-graph** | MIT | The floating-node cluster shot. Pre-bake the layout to fixed coordinates before rendering |
| **Sigma.js + graphology** | MIT | WebGL rendering of graphs with 10k+ nodes; graphology is the data structure |
| **NetworkX** | BSD-3 | Python analysis: centrality, communities, shortest paths. **Compute layout here, render in JS** |
| **igraph** | GPL-2 | Same job as NetworkX, much faster on large graphs |
| **ELK.js** / **Graphviz** | EPL-2.0 (both) | Deterministic hierarchical layout — flowcharts and logic trees that don't wobble between renders |

---

# Part 9 — Mathematical & algorithmic storytelling

| Library | License | Reach for it when |
|---|---|---|
| **Manim Community (`manim`)** | MIT | 3Blue1Brown-grade math animation. **Use ManimCE, not 3b1b's personal `manim`** — the latter is a personal repo with breaking changes and no support |
| **p5.js** | LGPL | Generative art, loops, creative coding |
| **MathBox** | MIT | WebGL presentation of equations and continuous physics |
| **KaTeX** / **MathJax** | MIT/Apache | Render LaTeX *inside* a Remotion component — KaTeX is faster and synchronous, which matters at frame time |
| **Typst** | Apache-2.0 | Modern typesetting, scriptable, far faster than LaTeX for document-style frames |

---

# Part 10 — Diagrams, typography & thumbnails

| Library | License | Reach for it when |
|---|---|---|
| **Satori** | MPL-2.0 | HTML/CSS → SVG without a browser. **The thumbnail engine** — batch-generate title cards in milliseconds |
| **resvg** / **sharp** | MPL/Apache | SVG → PNG, and fast image resizing for thumbnails |
| **opentype.js** | MIT | Convert glyphs to paths for letter-by-letter draw-on |
| **Mermaid** | MIT | Flowcharts/sequence diagrams from text. Fast, but styling ceiling is low |
| **D2** | MPL-2.0 | Better-looking diagrams-as-code than Mermaid, with real layout engines |
| **Excalidraw** | MIT | Hand-drawn diagram aesthetic |
| **chroma.js** / **culori** | BSD/MIT | Programmatic palettes, perceptual color interpolation, contrast checking |

---

# Part 11 — Domain engines (the truth sources)

## 11.1 Chess & board games

| Engine | License | Role |
|---|---|---|
| **Stockfish** ⚠️ | GPL-3.0 | Centipawn eval, best lines, blunder detection. **GPL:** running the binary via CLI to produce JSON is fine — the data is not a derivative work. Do not bundle the binary into a distributed product without a source offer |
| **python-chess** | GPL-3.0 | PGN/FEN parsing, legal move generation, engine transport (UCI). Same GPL note |
| **chess.js** | BSD-2 | Move validation in the renderer |
| **chessground** | GPL-3.0 | Lichess's board renderer — the reference for board look and piece animation |
| **chessops** | GPL-3.0 | Lichess's TypeScript rules/FEN library; stricter than chess.js |
| **Lc0** | GPL-3.0 | Neural eval — visualize *policy* (what the net considers) vs Stockfish's raw calculation. Network weights are large |
| **pgn-extract** | GPL-2.0 | Filter millions of games by pattern — how you *find* the brilliancy to feature |
| **Lichess open database** | CC0 | Billions of rated games, free, no key. The content firehose |
| **KataGo** | MIT | Go equivalent of Stockfish |
| **OpenSpiel** | Apache-2.0 | 70+ games with solvers — poker, backgammon, game theory |

## 11.2 Motorsport & telemetry

| Engine | License | Role |
|---|---|---|
| **FastF1** ✅ | MIT | Official F1 timing + telemetry: throttle, brake, steering, DRS, tyre. Side-by-side corner comparison. Caches to disk |
| **Jolpica-F1** ✅ | open API | **Replaces Ergast.** Historical results, standings, pit stops. Drop-in Ergast-compatible endpoints |
| **python-obd** — | MIT | Live OBD-II from a real car. *Check commit activity before depending on it* |

## 11.3 Esports replay parsers

| Engine | License | Role |
|---|---|---|
| **Awpy 2.0.2** ✅ | MIT | CS2 demos → Polars DataFrames: every footstep, grenade arc, coordinate. **Python ≥3.11**, backed by `demoparser2` |
| **demoparser2** | MIT | The parser itself (Rust). Use directly when you don't need Awpy's analytics |
| **Clarity** | BSD-3 | Dota 2 replay parsing (Java). Industry standard |
| **manta** | MIT | Dota 2 Source 2 replays in Go — lighter alternative to Clarity |
| **sc2reader** | MIT | StarCraft II: build orders, APM, unit movement |

## 11.4 Traditional sports

| Engine | License | Role |
|---|---|---|
| **mplsoccer** | MIT | Pitch plots, pass networks, xG shot maps, heatmaps |
| **statsbombpy** | MIT | StatsBomb free event data — the open competitions set |
| **kloppy** | BSD-3 | **Standardizes tracking/event data across providers** into one schema. Reach for it before writing a bespoke parser |
| **socceraction** | MIT | VAEP/xT — value every action, not just shots |
| **nflreadpy** ✅ | MIT | **Replaces nfl_data_py.** Play-by-play, EPA, win probability |
| **nba_api** ⚠️ | MIT | Shot charts, tracking, play-by-play. **Undocumented endpoints — rate-limited and commonly blocked from datacenter IPs.** Run from a residential machine, cache aggressively |
| **pybaseball** | MIT | Statcast pitch-level data — spin, movement, exit velocity |

## 11.5 Aviation & maritime

| Engine | License | Role |
|---|---|---|
| **traffic** ⚠️ | MIT | ADS-B trajectory processing — holding patterns, altitude profiles, ATC vectors. **OpenSky now requires OAuth2 (since 2026-03-18) and meters `/flights` + `/tracks` with credits** |
| **pyModeS** | MIT | Decode raw Mode-S/ADS-B yourself from an SDR |
| **pyais** | MIT | Decode AIS vessel tracking — supply chain chokepoints, blockades |

## 11.6 Physics, space & simulation

| Engine | License | Role |
|---|---|---|
| **pymunk** | MIT | 2D rigid body (Chipmunk). **Pre-bake positions per frame to JSON** |
| **Rapier** | Apache-2.0 | Deterministic 2D/3D physics, runs in-browser via WASM |
| **MuJoCo** | Apache-2.0 | Fast, accurate 3D — biomechanics, robotics, contact dynamics |
| **hapsira** ✅ | MIT | **Replaces poliastro.** Orbit propagation, Lambert's problem, transfers |
| **Skyfield** | MIT | Precise planet/satellite/star positions from real ephemerides. Simpler than astropy for "where was it at time T" |
| **SGP4** | MIT | TLE propagation — satellite tracks from public two-line elements |
| **astropy** | BSD-3 | The general astronomy stack: units, coordinates, FITS |

## 11.7 Finance & crypto order flow

| Engine | License | Role |
|---|---|---|
| **CCXT** | MIT | 100+ exchanges behind one API. Order books, trades, OHLCV |
| **cryptofeed** | XFree86 | Normalized *websocket* feeds — real tick-by-tick order flow, not polled snapshots |
| **yfinance** | Apache-2.0 | Free equities/ETF history. Unofficial endpoint; cache it |
| **OpenBB** | AGPL-3.0 | Broad financial data aggregation. **AGPL — fine for local data generation, a real constraint if ever embedded in a hosted product** |
| **backtesting.py** | AGPL-3.0 | Simple, maintained backtests. Same AGPL note |
| **NautilusTrader** | LGPL-3.0 | Serious event-driven backtesting and live trading |
| **pandas-ta** | MIT | Indicator library for overlay traces |
| **vectorbt** ⚠️ | Apache-2.0 | Pin `==0.28.1`. Free version is frozen; PRO is paid and closed |

---

# Part 12 — Audio, voice, captions & beat sync

**The layer every visualization list misses.** For faceless video this is most of the
perceived production value.

| Tool | License | Role |
|---|---|---|
| **whisper.cpp** ✅ | MIT | Local transcription + **word-level timestamps**. Drive it through `@remotion/install-whisper-cpp`; read `t_dtw`, not offsets |
| **faster-whisper** | MIT | CTranslate2 backend — several× faster than reference Whisper for the same models |
| **WhisperX** | BSD-2 | Forced alignment + diarization. Best word timing when captions must land on the syllable. **Diarization pulls pyannote models with their own gated HF terms** — alignment alone is unencumbered |
| **stable-ts** | MIT | Whisper with stabilized, regression-corrected timestamps |
| **Piper** | MIT | Fast local neural TTS. Runs comfortably on CPU — the fallback when hosted TTS credits run out |
| **Kokoro** | Apache-2.0 | Small, high-quality local TTS. Strong quality-per-MB |
| **Coqui TTS / XTTS** | MPL-2.0 | Voice cloning and multilingual. Heavier |
| **Rhubarb Lip Sync** | MIT | Audio → mouth-shape timeline for any animated presenter |
| **librosa** | ISC | Beat tracking, onset detection, tempo, spectral features |
| **madmom** ⚠️ | BSD/academic | Best-in-class downbeat tracking. **Check the license before commercial use — it is not plain BSD for all components** |
| **aubio** | GPL-3.0 | Fast onset/pitch/beat CLI |
| **Meyda** | MIT | Real-time audio features **in JS** — usable directly in a Remotion component |
| **Tone.js** | MIT | Synthesize audio programmatically — generate the sting instead of licensing it |
| **demucs** | MIT | Stem separation — isolate drums for a beat-locked cut |
| **wavesurfer.js** | BSD-3 | Waveform UI for review tooling |
| **ffmpeg `loudnorm`** | — | **EBU R128 to −14 LUFS integrated** — YouTube's normalization target. Do this on every export or the channel sounds quiet next to competitors |

**Music rights:** open-source tooling does not clear music. Content ID claims are the fastest
way to lose a monetized upload. Source music from CC0/public-domain or generate it with
Tone.js, and log the source per track.

---

# Part 13 — Post-production & packaging

| Tool | License | Role |
|---|---|---|
| **FFmpeg** | LGPL/GPL | Mux, concat, scale, crop to 9:16, extract verification frames, loudnorm |
| **auto-editor** | Unlicense | Strip silence and cut on speech automatically |
| **MoviePy v2** | MIT | Python-side editing when the pipeline is already Python |
| **OpenCV** | Apache-2.0 | Frame analysis, motion detection, template matching for QA |
| **ffprobe** | — | Verify duration/fps/codec before upload. Cheap insurance |
| **sharp** | Apache-2.0 | Thumbnail resizing and format conversion |

---

# Part 14 — Routing table

Script premise → engine → visual primitive. This is the lookup an agent should do first.

| If the video is about… | Truth source | Visual primitive |
|---|---|---|
| A chess game, blunder, or brilliancy | Stockfish + python-chess | chessground / custom SVG board + eval bar |
| An F1 lap or corner comparison | FastF1 | D3 line traces + MapLibre or SVG track path |
| F1 history, careers, standings | Jolpica-F1 | Visx / ECharts timelines |
| A CS2 round or tactic | Awpy 2 (Polars) | PixiJS or React-Konva minimap |
| A Dota 2 teamfight | Clarity / manta | React-Konva overlay + timeline |
| An NFL play or season trend | nflreadpy | field plot / Visx |
| A soccer match, xG, pressing | statsbombpy + kloppy + socceraction | mplsoccer (bake PNG) or D3 pitch |
| An NBA shot profile | nba_api (cached) | D3 hexbin shot chart |
| A flight path or aviation incident | traffic (OAuth2) | CesiumJS or deck.gl TripsLayer |
| A shipping route or chokepoint | pyais | MapLibre + deck.gl arcs |
| A city, street grid, or commute | OSMnx + GeoPandas | deck.gl / MapLibre |
| An orbit, launch window, transfer | hapsira + Skyfield | Three.js / CesiumJS |
| A collision, ballistic, or "what if" | pymunk or Rapier (**pre-baked**) | PixiJS / R3F |
| A market move, liquidation, order flow | CCXT + cryptofeed | TradingView Lightweight Charts |
| A trading strategy's history | backtesting.py / NautilusTrader | uPlot equity curve + drawdown |
| A blockchain flow or social network | NetworkX (layout) → JSON | force-graph / Sigma.js |
| A math proof, paradox, or algorithm | — | Manim CE, or KaTeX + GSAP DrawSVG in Remotion |
| A statistic, ranking, or comparison | pandas | Visx / ECharts, animated with `spring()` |
| A process, system, or architecture | — | D2 / ELK.js layout → animated SVG |

---

# Part 15 — Constrained-machine rules

This registry was built for, and battle-tested on, a small-memory Apple Silicon machine
(8 GB unified memory, ~15 GB free disk). If that sounds like your render box, these rules are
the difference between shipping weekly and thrashing:

1. **Never bulk-install this file.** Install per project, into that project's own `.venv` or
   `node_modules`, only what the current video needs. The registry is a *map*, not a manifest.
2. **Venvs bake absolute paths.** Moving a project directory breaks its venv — rebuild it.
3. **Long renders go in a detached `nohup` script**, never a foreground call. On an 8 GB M2,
   a 33-second 9:16 Remotion short renders in roughly 26 minutes.
4. **Whisper: `base.en` or `small.en`.** `medium.en` is ~1.5 GB and will thrash. `large` is out.
5. **Lc0 network weights are large** (hundreds of MB to GB). Stockfish is a few MB and covers
   95% of chess storytelling. Only pull Lc0 when the *story is about* how a neural net thinks.
6. **Blender, MuJoCo, Open3D, CesiumJS terrain caches, and CUDA-flavored anything** are the
   disk hogs. Install, use, and remove — or don't start.
7. **When local capacity is the wall, `@remotion/lambda` is the escape hatch** — not a bigger
   local model.

Run `./verify-stack.sh` to see what is actually present on your machine.

---

# Part 16 — License ledger

Everything here is usable on a monetized solo channel. These are the entries where *how* you
use them matters.

| License | Libraries | What it actually constrains |
|---|---|---|
| **Remotion custom** | Remotion | Free solo / ≤3 people, incl. commercial. 4+ people → $25/seat |
| **GPL-2/3** | Stockfish, python-chess, Lc0, chessground, chessops, aubio, pgn-extract, igraph | Running them to **produce data or video is unrestricted** — output is not a derivative work. The obligation attaches to *distributing the software itself*. Don't bundle these binaries into a shipped product without a source offer |
| **AGPL-3** | OpenBB, backtesting.py | Same as GPL locally, but network-serving a modified version triggers source disclosure. Fine for offline bakes; a real constraint if it ever backs a web product |
| **Proprietary** | **Mapbox GL JS v2+** | ❌ Not in this stack. Use MapLibre |
| **Free lib, paid service** | CesiumJS (ion tiles), VectorBT (PRO) | The library is free; the hosted assets/features are not |
| **Free but not OSI** | GSAP | Free for all use incl. commercial since Apr 2025, but a proprietary "no-charge" license, not open source — you cannot fork or redistribute it |
| **Check before commercial** | madmom | Not uniformly BSD across components |
| **Model terms ≠ code license** | WhisperX diarization | pyannote weights are gated on Hugging Face with their own terms; WhisperX code itself is BSD-2 |
| **Not a software license** | music, stock footage, fonts | Content ID and font EULAs are separate risk. Track sources per project |

---

## Maintenance

Re-verify the ❌ and ⚠️ rows **quarterly** — this list changed materially in the 18 months
before 2026-08-18 (Ergast died, nfl_data_py was archived, GSAP went free, OpenSky moved to
OAuth2, Graphviz relicensed to EPL-2.0). Anything marked `—` has never been verified here;
verify it before a channel depends on it.

*Last pressure test: 2026-08-18.*
