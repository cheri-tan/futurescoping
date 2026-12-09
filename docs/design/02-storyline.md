# WitchManual — Storyline & Endings

## Setting

**Bramble Hollow** — a remote town where the old faith is fading and a new cult, the **Veiled Eye**, rises. Ciel, a young witch who can simulate past and future events, returns home to find the town fractured. Every choice she makes nudges the world toward one of three cosmic **Paths** — and toward one of three endings.

## Characters

| Character | Role | Allegorical pull |
|---|---|---|
| **Ciel** | Protagonist, witch, the player. | Decides which Path the world follows. |
| **Mira** | Ciel's childhood friend. Wants to leave town. | Follows whichever path Ciel models. |
| **Brother Aldric** | Charismatic leader of the Veiled Eye cult. | Pulls toward **Devotion**. |
| **Elder Wren** | Aging town elder, keeper of the old ways. | Pulls toward **Abundance** (and away from Destruction). |

## The Three Paths (inspired by Honkai: Star Rail)

| Path | Philosophy |
|---|---|
| **Abundance** | Growth, nurture, healing. |
| **Destruction** | Entropy, ruin, ending. |
| **Devotion** | Zealotry, surrender, single faith. |

Ciel accumulates **Path affinity** through dialogue choices. **The Paths are hidden** — the player never sees them. They weigh on the ending but do not decide it alone: NPC outcomes (convergence) and how often Ciel forks the timeline with Reweave also count (see mechanics spec §6.5).

## Story Flow

1. **Arrival** — Ciel enters Bramble Hollow. The HUD shows Aether, Threads and the current Intention.
2. **Conversations** — Talk to **Mira**, **Brother Aldric**, and **Elder Wren**. Each offers three choices, one leaning toward each Path. Choices grant Path affinity (and, where relevant, Intention convergence + signposts).
3. **Simulations** — At any time, press **Q** to simulate (Echo / Glimpse / Reweave). Findings are auto-drafted into the Witch Manual; player-typed notes unlock Deductions (signposts).
4. **The Climax** — At the **Witch's Study**, choose *"Commit the threads — decide the world's fate."* The world state resolves into an ending.

## Conversations & Options

### Mira

> *"I'm leaving Bramble Hollow. The cult grows, the land sickens, and there's nothing left for me here."*

| Choice | Path delta | Effect |
|---|---|---|
| "Stay. I'll help you find what you lost and heal this town." | **Abundance +15** | Signpost `sp_mira_help` (Mira leans to stay). |
| "Go. The world is ending anyway — why cling to it?" | **Destruction +15** | Signpost `sp_mira_dismiss` (Mira leaves). |
| "The Veiled Eye might give you purpose. Join them with me." | **Devotion +15** | Mira considers the cult. |

### Brother Aldric

> *"The Veiled Eye sees what's coming. Only through surrender will the world be spared."*

| Choice | Path delta | Effect |
|---|---|---|
| "Your cult divides us. There's a gentler way through this." | **Abundance +15** | Signpost `sp_aldric_resist`. |
| "Burn it all down then. Let the old world end in fire." | **Destruction +10** | Aldric sees a kindred spirit of ruin. |
| "I'll open my eyes to the Veiled Eye. Show me the way." | **Devotion +20** | Signpost `sp_aldric_join` (Ciel kneels). |

### Elder Wren

> *"The old ways fade. Aldric's followers grow bolder. Can you hold the town together?"*

| Choice | Path delta | Effect |
|---|---|---|
| "I'll stand with you. We'll heal what's broken." | **Abundance +20** | Signpost `sp_wren_help`. |
| "The old ways are dead. Let the town fall and start anew." | **Destruction +15** | Signpost `sp_wren_dismiss`. |
| "Perhaps the new faith is what this town needs now." | **Devotion +10** | Wren worries for Ciel. |

### The Witch's Study

> *"Your old desk waits. The threads of Bramble Hollow hum in your grimoire."*

| Choice | Effect |
|---|---|
| Rest here | Restores Aether to full (also exits Blind state). |
| Commit the threads — decide the world's fate | Triggers the ending resolved from hidden Paths + world state. |
| Leave | Returns to exploration. |

## The Three Endings

### 1. The Verdant Dawn (peace)
Ciel's kindness heals the town. Mira stays. Old and new faith find harmony. The land greenes. Bramble Hollow becomes a beacon — the world remembers how to heal.

### 2. The Final Flame (apocalypse)
Every thread Ciel pulls unravels another. Mira leaves. The cult's zeal turns to blood. The old ways crumble to ash. By the time Ciel sees the end, the town is already burning — and the fire does not stop there.

### 3. The Veiled Dominion (cult rule)
Ciel surrenders her sight to the Veiled Eye. Aldric's cult sweeps the town, then the valley, then beyond. Every knee bows. Mira is given a place in the new order; Wren is given silence. The world finds its purpose — and loses everything else.

## Reaching an Ending

- Path affinity is the biggest single weight, but it does not lock an ending. Examples:
  - Kind (Abundance) choices, but heavy Reweave use → the forks can tip the world into **The Final Flame**.
  - Kind choices, but Ciel never challenges Aldric → his faith spreads unopposed and can lead to **The Veiled Dominion**.
  - Destructive words, but Mira stays and Wren is heeded → peace may still win.
- The **Study** climax is always available, so the player can end at any time once they've made their choices.
