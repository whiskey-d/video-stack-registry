# video-stack-registry

**The dependency brain for programmatic video.** A curated, *verified* registry of 130+
open-source visualization libraries and domain engines for building automated video pipelines
with coding agents (Claude Code, Cursor, etc.) — plus the corrections to the "standard list"
that circulates in every programmatic-video blog post.

Point your agent at [`STACK_REGISTRY.md`](STACK_REGISTRY.md) and it knows which package to
reach for, which ones are dead, and which ones will get a monetized channel in license trouble.

## Why this exists

If you ask an LLM for a programmatic-video stack, you get the same 25 libraries every time —
and as of a 2026-08-18 verification pass, **six of them are wrong**:

| Common pick | Reality (verified 2026-08-18) | Use instead |
|---|---|---|
| Mapbox GL JS | Proprietary since v2 (Dec 2020) — token + billing required | **MapLibre GL JS** |
| Ergast F1 API | Shut down at the start of 2025 | **Jolpica-F1** (drop-in) |
| poliastro | Archived Oct 2023 | **hapsira** |
| nfl_data_py | Repo archived Sep 2025 | **nflreadpy** |
| VectorBT | Free version frozen at 0.28.1; PRO is paid + closed | pin it, or backtesting.py |
| DefinedMotion | Real, but new and single-maintainer | prototype only |

Meanwhile the same lists *miss* the best news (GSAP went 100% free including SplitText,
MorphSVG and DrawSVG in April 2025) and omit the entire **audio layer** — voice, forced
alignment, word-timed captions, beat sync, loudness — which for faceless video is most of the
perceived production value.

## The architecture

Everything in the registry serves one pipeline shape, battle-tested on live faceless channels:

```
domain engine  →  data/*.json  →  Remotion component  →  MP4
(computes truth)   (frozen)       (pure function of props)
```

The engine (Stockfish, FastF1, awpy, CCXT…) computes what is *true*, once, offline. The render
reads frozen JSON and nothing else — no API calls, no RNG, no clock at frame time. Remotion
renders frames concurrently and out of order, so anything nondeterministic becomes flicker
that looks like a render bug and is actually a data bug.

## What frames from this stack look like

Each example below is a static HTML file in [`examples/`](examples/) — deterministic data,
seeded RNG, styled as a 1280×720 video frame. Open them in a browser; screenshot what you see.

### Chess: `stockfish → data/scene.json → render`
The board is drawn *from the FEN string* — the same contract a Remotion component gets as
props. Eval, best move, and highlight squares all derive from engine output.

![chess eval frame](screenshots/chess-eval.png)

### Finance: `ccxt + cryptofeed → data/cascade.json → lightweight-charts`
Candles, volume, and the event marker come from one seeded dataset — the epoch is even chosen
so the first liquidation candle lands at the 3:47 AM the title claims.

![liquidation cascade frame](screenshots/liquidation-cascade.png)

### Motorsport: `fastf1 → data/turn4.json → echarts / d3`
Two drivers' throttle and brake traces vs distance, smoothstepped so they read as human
inputs. With real FastF1 data the shape of this chart is identical — only the JSON changes.

![f1 telemetry frame](screenshots/f1-telemetry.png)

## What's in the registry

| Part | Covers |
|---|---|
| 0 | **Pressure test** — corrections to the common list, with dates |
| 1–2 | Render substrate: Remotion + its full first-party ecosystem, FFmpeg, Motion Canvas, Revideo, Mediabunny |
| 3 | Motion runtimes: GSAP (now fully free), Motion, Theatre.js, Lottie, Rive |
| 4 | Data viz: D3-as-math-library, Visx, ECharts, uPlot, TradingView Lightweight Charts |
| 5–6 | 3D and high-performance 2D: Three.js/R3F (with the `useFrame()` desync trap), PixiJS, Konva |
| 7 | Maps and globes: MapLibre, deck.gl, CesiumJS (and its paid-tiles trap), OSMnx |
| 8 | Graphs: Cytoscape.js, force-graph, Sigma, NetworkX ("compute layout in Python, render in JS") |
| 9–10 | Math storytelling, diagrams, and the Satori thumbnail engine |
| 11 | **Domain engines**: chess, motorsport, esports replays, sports analytics, aviation/maritime, physics/space, finance |
| 12 | **The audio layer**: whisper.cpp word timestamps, WhisperX alignment, Piper/Kokoro TTS, librosa beat tracking, −14 LUFS loudnorm |
| 13 | Post-production and packaging |
| 14 | **Routing table** — script premise → engine → visual primitive |
| 15 | Constrained-machine rules (proven on an 8 GB M2 Mac mini) |
| 16 | **License ledger** — GPL/AGPL realities, the Remotion 3-person threshold, "free but not OSI" |

## Using it with a coding agent

Drop `STACK_REGISTRY.md` in your project and add to your agent instructions
(`CLAUDE.md` or equivalent):

```markdown
Before choosing any charting, animation, 3D, mapping, audio or data-parsing
dependency, read STACK_REGISTRY.md. It routes by job (Part 14) and flags dead
or non-open-source libraries. Do not add a visual dependency that is not in it
without adding it there first, with a verification date.
```

Then prompt by job, not by library:

> Read STACK_REGISTRY.md. I want a video explaining how Verstappen took Turn 4 in Abu Dhabi.
> Pick the data engine, bake the telemetry to JSON, then build the Remotion throttle-trace scene.

Expected route: FastF1 → `data/turn4.json` → D3 scale math + React SVG in Remotion. The
routing table makes that answer deterministic instead of a guess.

Also run `./verify-stack.sh [projects-root]` — it reports which of the registry's CLIs,
Python engines and Remotion projects actually exist on the machine, and flags disk/memory
constraints that should change your choices.

## Verification policy

Every entry carries a mark: ✅ verified on the stated date, ⚠️ verified with a caveat,
❌ do-not-use with a replacement, or — not yet verified here. **A false ✅ is worse than an
honest —.** The ❌/⚠️ rows get re-checked quarterly; in the 18 months before the last pass,
Ergast died, nfl_data_py was archived, GSAP went free, OpenSky moved to OAuth2, and Graphviz
relicensed to EPL-2.0. A registry that isn't re-checked is worse than none — it is
confidently wrong.

## License

MIT for everything in this repo (registry text, examples, screenshots). The libraries the
registry *describes* each have their own licenses — that's what Part 16 is for.
