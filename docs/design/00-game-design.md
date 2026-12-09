# WitchManual — Game Design Document

## 1. Concept & Pitch

**Ciel** is a young witch who can *read* the threads of past and future events. She uses a finite, exhausting power to simulate what was and what might be — then returns to the real world and talks to people to steer them toward the outcome she wants.

The catch: every simulation costs **Aether**. When Aether runs out, Ciel is **Blind** — she can no longer see beyond the present and must play the game normally, relying on wits and the notes she has written.

Every finding can be transcribed into the **Witch Manual**, Ciel's book of timelines. The better her notes, the more connections she (and the player) can see between events.

**Tone:** quiet, investigative, consequence-driven. **Style:** 2D pixel art, top-down exploration + dialogue/choice scenes. **Combat:** none.

## 2. Core Fantasy & Pillars

1. **Foresight is costly** — knowing the future drains you; exhaustion forces you to live in the present.
2. **Knowledge changes how you talk to people** — the clues you gather open new dialogue branches and reveal signposts.
3. **You write the truth down or lose it** — typed notes in the Witch Manual are mechanically meaningful, not cosmetic.

## 3. Core Loop

```
Explore → Talk to NPC → Simulate (gain clues)
   ↓                                  ↑
Act on clues (dialogue/world) ← Read Witch Manual
   ↓
Aether depletes → Blind (no sim) → recover → repeat
```

**One sentence:** *Gather clues through costly simulations, then use them in real conversations to push people along the path you chose.*

## 4. Player Character: Ciel

- **Avatar:** top-down, walks the scene, interacts.
- **Verbs:** *Talk*, *Observe*, *Simulate*, *Write* (open the Manual).
- **Simulation pose:** Ciel stands still while a vision plays as an overlay.
- **No combat.** Progression is narrative and knowledge-based.

## 5. The Two Layers

- **Present Layer (always active):** the real world — exploration, dialogue, choices, consequences.
- **Simulation Layer (overlay):** a vision showing either a **Past Echo**, a **Future Glimpse**, or — rarely — a **Reweave** that changes an event.

## 6. Directed Path (Goals & Convergence)

- The player picks an **Intention** (e.g., *"Make Mira stay in the town"*).
- Simulations reveal **Signposts** — causal statements: *"If you return Mira's locket, she will stay."*
- Acting on a signpost moves a hidden **Convergence** value. Crossing a threshold commits an outcome (success / failure) at chapter end.

See mechanics spec §4 for exact numbers.

## 7. Story Structure

- **Chapter-per-location.** Each chapter has a small cast of NPCs, one main Intention, and 1–3 optional ones.
- Branch outcomes resolve at chapter end; some flags persist into later chapters.
- **Timeline leaves** forked by Reweave are archived and browsable in the Witch Manual.

## 8. Art & Audio Direction

- **Pixel art**, top-down. Default tile size **32×32**. Single-screen scenes (no scrolling) for v1.
- **Color language:** warm present (real world), cool blue/desaturated (simulation overlay), amber accents (the Manual).
- **Audio:** ambient loop per location + a soft "reading" SFX on simulation; UI clicks.

## 9. UI / UX

- **HUD:** Aether meter, Fateful Thread count, current Intention, Blind-state indicator.
- **Overlays:** Simulation overlay, Dialogue box, **Witch Manual** book UI.
- **Controls (v1):** WASD/arrows to move, E to interact, Q to simulate, B to open Manual, Esc to pause/close.

## 10. Scope Boundaries (v1)

**In:** exploration, dialogue/choices, the three simulation types, Aether/Blind economy, the Witch Manual (typed notes, tags, links, timelines), Intentions/Signposts/Convergence, save/load, one playable chapter.

**Out:** combat, inventory/crafting, open world, multiplayer, voice acting, multiple chapters.
