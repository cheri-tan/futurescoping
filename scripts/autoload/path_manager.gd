# path_manager.gd
# The Paths system (HIDDEN from the player): Ciel's interactions quietly
# accumulate affinity toward Abundance, Destruction, or Devotion.
# Paths are only one influence on the ending — the final outcome is
# resolved from path affinity *and* the state of the world (who Ciel
# convinced, who she abandoned, how much she tore the timeline).
extends Node

signal affinity_changed(path_id: String, value: int)

# Three Paths (inspired by Honkai: Star Rail's Aeon/Path concept).
const PATHS: Dictionary = {
	"abundance": { "name": "Path of Abundance", "desc": "Growth, nurture, and the flourishing of all things." },
	"destruction": { "name": "Path of Destruction", "desc": "Entropy, ruin, and the ending of all things." },
	"devotion": { "name": "Path of Devotion", "desc": "Zealotry, surrender, and rule by a single faith." },
}

# Endings are world outcomes, not paths.
const ENDINGS: Dictionary = {
	"peace": {
		"title": "THE VERDANT DAWN",
		"subtitle": "— A world of peace and plenty —",
		"color": Color(0.55, 0.9, 0.5),
		"icon": "res://assets/ui/path_abundance.jpg",
		"text": (
			"The threads Ciel wove held. Mira stayed. The old faith and the new "
			+ "found a fragile harmony. The land greened, the crops grew, and "
			+ "Bramble Hollow became a beacon. The world remembered how to heal.\n\n"
			+ "Somewhere in the Witch Manual, the last page is left blank — on purpose."
		),
	},
	"apocalypse": {
		"title": "THE FINAL FLAME",
		"subtitle": "— A world unmade —",
		"color": Color(1.0, 0.45, 0.35),
		"icon": "res://assets/ui/path_destruction.jpg",
		"text": (
			"Every thread Ciel pulled unraveled another. Mira left and never "
			+ "returned. The cult's zeal turned to blood, and the old ways "
			+ "crumbled into ash. By the time Ciel saw the end, the town was "
			+ "already burning — and the fire did not stop there.\n\n"
			+ "The Witch Manual's pages curl and blacken, one timeline at a time."
		),
	},
	"cult": {
		"title": "THE VEILED DOMINION",
		"subtitle": "— A world beneath one eye —",
		"color": Color(0.8, 0.6, 1.0),
		"icon": "res://assets/ui/path_devotion.jpg",
		"text": (
			"Brother Aldric's Veiled Eye swept the town, then the valley, then "
			+ "beyond. Every knee bowed. Mira was given a place in the new order; "
			+ "Wren was given silence. The world found its purpose — and lost "
			+ "everything else.\n\n"
			+ "The Witch Manual is confiscated. Its final entry is written in another hand."
		),
	},
}

var affinity: Dictionary = { "abundance": 0, "destruction": 0, "devotion": 0 }

func _ready() -> void:
	affinity = { "abundance": 0, "destruction": 0, "devotion": 0 }

# Apply a delta map like { "abundance": 10, "destruction": -5 }.
func apply_deltas(deltas: Dictionary) -> void:
	for k in deltas:
		if affinity.has(k):
			affinity[k] = int(affinity[k]) + int(deltas[k])
			affinity_changed.emit(k, int(affinity[k]))

# --- Ending resolution ----------------------------------------------------
# Each ending accumulates weight from several sources; the path is one of
# them. A devout Ciel who still reined Aldric in can avoid the cult; a kind
# Ciel who tore the timeline apart with Reweaves can still doom the world.

func resolve_ending_id() -> String:
	var conv: Dictionary = GameState.convergence
	var mira: int = int(conv.get("mira_stay", 0))
	var aldric: int = int(conv.get("aldric_checked", 0))
	var wren: int = int(conv.get("wren_heeded", 0))
	var forks: int = maxi(GameState.timelines.size() - 1, 0)

	# --- Score each ending ------------------------------------------------
	# peace  : needs both Abundance affinity AND real-world convergence (Mira
	#          stays, Wren is heeded, Aldric is at least challenged).
	# apocalypse : needs Destruction affinity OR heavy Reweave use.
	# cult   : needs Devotion affinity OR Aldric never challenged.
	#          Aldric unchallenged (aldric <= 0) gives cult a 40-pt bonus —
	#          big enough that a single Abundance/Destruction choice cannot
	#          accidentally beat it.

	var peace_score: int = (
		int(affinity.abundance)
		+ maxi(mira, 0)       # Mira stays   (full weight)
		+ maxi(wren, 0)       # Wren heeded  (full weight)
		+ maxi(aldric, 0)     # Aldric checked (full weight)
	)

	var apocalypse_score: int = (
		int(affinity.destruction)
		+ maxi(-mira, 0)      # Mira leaves
		+ maxi(-wren, 0)      # Wren ignored
		+ forks * 15          # Heavy Reweave use
	)

	var cult_score: int = (
		int(affinity.devotion)
		+ maxi(-aldric, 0)    # Aldric actively empowered
		+ (40 if aldric <= 0 else 0)  # Aldric never challenged at all
	)

	# When nothing is done: peace=0, apocalypse=0, cult=40 → cult wins.
	# To get peace you must BOTH accumulate Abundance affinity AND push
	# convergence (talk to NPCs with helpful choices), so that
	# peace_score > cult_score (> 40).

	var scores: Dictionary = {
		"peace": peace_score,
		"apocalypse": apocalypse_score,
		"cult": cult_score,
	}

	var best: String = "cult"
	var best_val: int = -999999
	for k in ["cult", "apocalypse", "peace"]:  # peace resolves ties last (hardest to earn)
		var v: int = int(scores[k])
		if v > best_val:
			best_val = v
			best = k
	return best

func get_ending() -> Dictionary:
	return ENDINGS[resolve_ending_id()]

# --- Serialization --------------------------------------------------------

func to_dict() -> Dictionary:
	return { "affinity": affinity }

func from_dict(d: Dictionary) -> void:
	affinity = d.get("affinity", { "abundance": 0, "destruction": 0, "devotion": 0 })
