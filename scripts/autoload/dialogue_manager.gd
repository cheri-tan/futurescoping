# DialogueManager.gd
# Drives the dialogue overlay: advances lines, presents choices,
# applies signpost deltas to convergence, and fires side-effect flags.
extends Node

signal dialogue_started()
signal dialogue_line(speaker: String, text: String)
signal dialogue_choices(choices: Array)
signal dialogue_ended()

# A dialogue is an Array of nodes. Each node is a Dictionary:
# {
#   "id": String,
#   "speaker": String,
#   "text": String,
#   "next": String | Array[choice],   # choice = { "text", "next", "signpost_id", "flag_set" }
# }
var dialogues: Dictionary = {}  # dialogue_id -> Array of nodes
var current_dialogue_id: String = ""
var current_node_id: String = ""
var is_active: bool = false

# When true (echo or glimpse sim), choices are read-only observations —
# they never apply signposts, path deltas, or world flags.
var sim_mode: bool = false

func start_dialogue(dialogue_id: String) -> void:
	if not dialogues.has(dialogue_id):
		return
	current_dialogue_id = dialogue_id
	is_active = true
	dialogue_started.emit()
	var nodes: Array = dialogues[dialogue_id]
	if nodes.size() > 0:
		current_node_id = String(nodes[0].id)
		_emit_node()

func advance() -> void:
	if not is_active:
		return
	var node = _get_current_node()
	if node == null:
		return
	var nxt = node.get("next", "")
	if typeof(nxt) == TYPE_ARRAY:
		# choices — handled by UI; do nothing on advance
		return
	if nxt == "" or nxt == null:
		end_dialogue()
		return
	current_node_id = String(nxt)
	_emit_node()

func choose(choice_index: int) -> void:
	var node = _get_current_node()
	if node == null:
		return
	var all_choices: Array = node.get("next", [])
	# Build the same filtered list that was shown to the player.
	var visible_choices: Array = []
	for c in all_choices:
		var req: String = c.get("require_flag", "")
		if req == "" or GameState.get_flag(req, false):
			visible_choices.append(c)
	if choice_index < 0 or choice_index >= visible_choices.size():
		return
	var choice: Dictionary = visible_choices[choice_index]
	# Apply signpost convergence delta if revealed — ONLY in present (non-sim) mode.
	if not sim_mode:
		var sp_id: String = choice.get("signpost_id", "")
		if sp_id != "":
			_apply_signpost(sp_id)
		# Apply Path affinity deltas (e.g. { "abundance": 10 }).
		var path_deltas: Dictionary = choice.get("path_deltas", {})
		if path_deltas.size() > 0:
			PathManager.apply_deltas(path_deltas)
		# Set a world flag if specified.
		var flag_set: Dictionary = choice.get("flag_set", {})
		for k in flag_set:
			GameState.set_flag(k, flag_set[k])
	else:
		# Sim mode: reweave flag_set IS allowed (it alters the timeline).
		# Echo/glimpse flag_sets are skipped by the caller never setting them.
		var flag_set: Dictionary = choice.get("flag_set", {})
		for k in flag_set:
			GameState.set_flag(k, flag_set[k])
	var nxt: String = choice.get("next", "")
	if nxt == "":
		end_dialogue()
		return
	current_node_id = nxt
	_emit_node()

func end_dialogue() -> void:
	is_active = false
	sim_mode = false
	current_node_id = ""
	current_dialogue_id = ""
	dialogue_ended.emit()

func _emit_node() -> void:
	var node = _get_current_node()
	if node == null:
		end_dialogue()
		return
	var nxt = node.get("next", "")
	if typeof(nxt) == TYPE_ARRAY:
		# Filter out choices whose require_flag is not set.
		var visible_choices: Array = []
		for c in nxt:
			var req: String = c.get("require_flag", "")
			if req == "" or GameState.get_flag(req, false):
				visible_choices.append(c)
		dialogue_line.emit(String(node.speaker), String(node.text))
		dialogue_choices.emit(visible_choices)
	else:
		dialogue_line.emit(String(node.speaker), String(node.text))

func _get_current_node() -> Variant:
	if not dialogues.has(current_dialogue_id):
		return null
	for n in dialogues[current_dialogue_id]:
		if String(n.id) == current_node_id:
			return n
	return null

func _apply_signpost(signpost_id: String) -> void:
	# Look up the signpost in registered data (injected at runtime by world init).
	if not signposts.has(signpost_id):
		return
	var sp: Dictionary = signposts[signpost_id]
	var intention_id: String = sp.get("intention_id", "")
	var delta: int = int(sp.get("delta", 0))
	GameState.add_convergence(intention_id, delta)

# Signpost registry (populated by world setup).
var signposts: Dictionary = {}

func register_signpost(signpost_id: String, intention_id: String, delta: int) -> void:
	signposts[signpost_id] = {
		"intention_id": intention_id,
		"delta": delta,
	}

func register_dialogue(dialogue_id: String, nodes: Array) -> void:
	dialogues[dialogue_id] = nodes

# --- Serialization (only runtime flags matter) ----------------------------

func to_dict() -> Dictionary:
	return {
		"signposts": signposts,
		"dialogues": dialogues,
	}

func from_dict(d: Dictionary) -> void:
	signposts = d.get("signposts", {})
	dialogues = d.get("dialogues", {})
