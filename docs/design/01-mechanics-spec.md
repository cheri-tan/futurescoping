# WitchManual — Mechanics Specification

Implements the systems in [`00-game-design.md`](./00-game-design.md). Engine: **Godot 4.4**.

---

## §1 Simulation System

Three simulation types. All consume **Aether**; **Reweave** also consumes a **Fateful Thread**.

| Type | Purpose | Temporal target | Base Aether | Extra cost |
|---|---|---|---|---|
| **Echo** | Observe a past event | Past | 20 | — |
| **Glimpse** | Observe a probable future (uncertain) | Future | 35 | Uncertainty band |
| **Reweave** | **Change** an event / force a branch (special) | Past or Future | 60 | **+1 Fateful Thread**, irreversible |

**Cost formula:**
```
cost = base[type] × depth_factor × clarity_factor
```
- `depth_factor`: distance in story-beats from the present. `1.0` at present, `+0.25` per beat, capped at `3.0`.
- `clarity_factor`: only Glimpse is adjustable — `1.0` (fuzzy) or `1.5` (clear). Echo/Reweave are always `1.0`.
- **Reweave** is *both* the highest Aether cost *and* rate-limited by Fateful Threads → the intended "highest cost" path.

## §2 Cost Economy

### Aether
- **Max:** `100` at start (extendable in later chapters).
- **Regen:** `+2` per scene transition; **Rest** (safe point) restores to max.
- **Blind state:** when Aether reaches `0`, the *Simulate* verb is disabled. The player explores/talks/writes normally. Aether still regenerates; Blind exits automatically once Aether ≥ the cheapest available sim cost.

### Fateful Thread
- **Max:** `2`. Refreshed only on chapter/story-beat completion (not by time). Gates Reweave.

### Feedback
- Cost preview before confirming.
- Refusal message with exact shortfall when unaffordable.
- Distinct visual cue when entering Blind state.

## §3 Knowledge, Clues, and Uncertainty

Each simulation reveals **Clues**:

| Field | Type | Notes |
|---|---|---|
| `id` | string | unique |
| `subject` | string | e.g. "Mira", "locket" |
| `text` | string | the finding |
| `certainty` | enum | `certain` (Echo), `likely`/`uncertain` (Glimpse, depends on clarity) |
| `timeline_id` | string | which leaf revealed it |

- **Anti-spam:** re-running a sim that has already revealed all its clues yields nothing new but still costs Aether.
- Clues feed the Book (§5) and the Signpost system (§4).

## §4 Directed Path: Intentions, Signposts, Convergence

| Concept | Fields |
|---|---|
| **Intention** | `id`, `subject`, `target_state`, `success_threshold` (default `+60`), `failure_threshold` (default `-60`) |
| **Signpost** | `id`, `action_ref`, `delta`, `intention_id`, `revealed` bool |
| **Convergence** | hidden int per Intention, range `-100..+100`, starts `0` |

- Performing an action referenced by a revealed Signpost adds its `delta` to that Intention's Convergence.
- Acting on an unrevealed signpost (blind guess) still moves Convergence but the player gets no confirmation.
- At chapter end, Convergence vs. thresholds commits the outcome.

## §5 The Witch Manual (Book)

- **Auto-draft:** every simulation stores its raw Clues as a drafted entry (nothing lost).
- **Player writes:** a free-text field per entry; typed notes persist.
- **Manual transcription rule:** auto-drafts are *cursorily* readable, but the player's own typed notes are what unlock **Links** — pure auto-play yields fewer connections.
- **Tags:** `Person` / `Place` / `Event` / `Timeline`.
- **Links:** two entries sharing a tag or clue subject auto-link. Enough links on a subject reveal a **Deduction** (a new Signpost or flag).
- **Timeline leaves:** each entry records its timeline branch. Reweave forks a new leaf; the Manual lists leaves with parent/child structure.

## §6 Timelines & Branching

- **TimelineState:** `timeline_id`, `parent_id`, `flags` (Dictionary).
- Actions mutate the *current* timeline's flags.
- **Reweave** forks a new `TimelineState` from the current one + applies an override; the new state becomes current; the previous is archived (read-only) and visible in the Book.
- Only the current timeline's flags gate live world state.

## §6.5 Paths & Endings (cosmic alignment)

Inspired by Honkai: Star Rail's Aeons/Paths, Ciel's choices accumulate affinity toward three cosmic Paths (Abundance, Destruction, Devotion). **Paths are a hidden mechanic** — never shown in the HUD, manual, or ending screen.

- **Affinity:** an integer per Path (`abundance`, `destruction`, `devotion`), starting at 0, fed by `path_deltas` on dialogue choices via `PathManager.apply_deltas()`.
- **Not 1:1 with endings:** a Path *weights* an outcome but does not pick it. `PathManager.resolve_ending_id()` scores each world outcome from several factors:

| Outcome | Score inputs |
|---|---|
| **Peace** (*The Verdant Dawn*) | Abundance + ½ positive convergence (Mira stays, Wren heeded, Aldric checked) |
| **Apocalypse** (*The Final Flame*) | Destruction + ½ negative convergence (Mira/Wren) + 12 per Reweave timeline fork |
| **Cult** (*The Veiled Dominion*) | Devotion + negative Aldric convergence + 20 if Aldric was never challenged |

  Highest score wins (ties: Peace > Apocalypse > Cult). So a strong Abundance player who over-uses Reweave or ignores Aldric can still end in fire or under the cult.
- **Climax trigger:** at the Witch's Study, choosing *"Commit the threads"* sets `trigger_ending`; the ending screen shows the outcome's title, icon and epilogue.

## §7 Godot 4.4 Technical Mapping

### Autoload singletons
| Name | Responsibility |
|---|---|
| `GameState` | current timeline, flags, chapter, intentions/convergence |
| `AetherManager` | Aether pool, Blind state, regen, Fateful Threads |
| `SimulationManager` | sim types, cost formula, clue reveal, Reweave forking |
| `BookManager` | entries, player notes, tags, links, deductions |
| `DialogueManager` | dialogue flow, choice dispatch, signpost application, Path affinity |
| `PathManager` | three Path affinities (Abundance/Destruction/Devotion, hidden), multi-factor ending resolution |
| `SaveManager` | JSON serialize/deserialize of all runtime state |

### Data as custom Resource classes (`.tres`)
`SimulationProfile`, `Clue`, `Signpost`, `Intention`, `TimelineState`, `BookEntry`, `DialogueLine`, `DialogueChoice`.

### Nodes
- Player = `CharacterBody2D`; NPCs = `Area2D` interactables; maps = `TileMapLayer`; UI overlays = `CanvasLayer`.

### Scene flow
`Boot → MainMenu → ExplorationScene → (interact) → DialogueBox / SimulationOverlay → BookUI (anytime) → Exploration`.

### Save format
JSON via `SaveManager` (timelines list + book entries + Aether/Threads + flags).

### Folder layout
```
addons/
assets/{tiles,sprites,audio,fonts}
data/{simulations,clues,signposts,intentions,dialogue}
scenes/{world,ui}
scripts/{autoload,world,ui,systems}
```

## §8 Tunables Table

| Tunable | Default | Lives in |
|---|---|---|
| Aether max | 100 | `AetherManager` |
| Aether regen per transition | 2 | `AetherManager` |
| Echo base cost | 20 | `SimulationManager` |
| Glimpse base cost | 35 | `SimulationManager` |
| Reweave base cost | 60 | `SimulationManager` |
| Glimpse clear clarity factor | 1.5 | `SimulationManager` |
| Depth factor per beat | +0.25 (cap 3.0) | `SimulationManager` |
| Fateful Thread max | 2 | `AetherManager` |
| Convergence success threshold | +60 | `GameState` |
| Convergence failure threshold | -60 | `GameState` |
| Blind exit threshold | ≥ cheapest sim cost | `AetherManager` |

## §9 Verification & Open Items

### Completeness checklist
- [x] Simulation system has types + cost formula + Godot mapping
- [x] Aether/Thread economy has values + Blind behavior + regen
- [x] Clues have structure + uncertainty + anti-spam
- [x] Intentions/Signposts/Convergence have fields + thresholds
- [x] Witch Manual has auto-draft, typing, tags, links, timelines
- [x] Timeline branching has state model + Reweave semantics
- [x] Save system defined (JSON)
- [x] All tunables listed in §8

### Open questions (for later review)
- Exact tile size (16×16 vs 32×32) — default 32×32.
- Chapter count.
- Whether Glimpse is available from chapter 1.
- Whether the Witch Manual is pausable during dialogue.
