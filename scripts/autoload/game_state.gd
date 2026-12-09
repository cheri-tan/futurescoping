# GameState.gd
# Holds the current timeline, world flags, intentions, and convergence values.
extends Node

signal flags_changed()
signal intention_changed(intention_id: String)
signal timeline_forked(new_timeline_id: String)

# A timeline is a Dictionary: { "id": String, "parent": String, "flags": Dictionary }
var timelines: Array[Dictionary] = []
var current_timeline_id: String = ""

# Intentions: id -> { subject, target_state, success_threshold, failure_threshold }
var intentions: Dictionary = {}
# Convergence: intention_id -> int
var convergence: Dictionary = {}

func _ready() -> void:
	# Root timeline at game start.
	var root: Dictionary = {
		"id": "root",
		"parent": "",
		"flags": {},
	}
	timelines.append(root)
	current_timeline_id = "root"

# --- Flags (live, on current timeline) ------------------------------------

func get_flag(key: String, default = false):
	var tl := _current_timeline()
	return tl.flags.get(key, default)

func set_flag(key: String, value) -> void:
	var tl := _current_timeline()
	tl.flags[key] = value
	flags_changed.emit()

# --- Timelines ------------------------------------------------------------

func fork_timeline(override_flags: Dictionary) -> String:
	var parent_id := current_timeline_id
	var new_id := "leaf_%d" % Time.get_ticks_msec()
	var new_tl: Dictionary = {
		"id": new_id,
		"parent": parent_id,
		"flags": _current_timeline().flags.duplicate(true),
	}
	for k in override_flags:
		new_tl.flags[k] = override_flags[k]
	timelines.append(new_tl)
	current_timeline_id = new_id
	timeline_forked.emit(new_id)
	flags_changed.emit()
	return new_id

func get_timeline(id: String) -> Dictionary:
	for tl in timelines:
		if tl.id == id:
			return tl
	return {}

func _current_timeline() -> Dictionary:
	return get_timeline(current_timeline_id)

# --- Intentions & Convergence --------------------------------------------

func register_intention(id: String, subject: String, target_state: String, success_th := 60, failure_th := -60) -> void:
	intentions[id] = {
		"subject": subject,
		"target_state": target_state,
		"success_threshold": success_th,
		"failure_threshold": failure_th,
	}
	if not convergence.has(id):
		convergence[id] = 0

func add_convergence(intention_id: String, delta: int) -> void:
	if not convergence.has(intention_id):
		convergence[intention_id] = 0
	convergence[intention_id] = clamp(int(convergence[intention_id]) + delta, -100, 100)
	intention_changed.emit(intention_id)

func get_intention_outcome(intention_id: String) -> String:
	# "success" | "failure" | "undecided"
	var c := int(convergence.get(intention_id, 0))
	var intent: Dictionary = intentions.get(intention_id, {})
	if c >= int(intent.get("success_threshold", 60)):
		return "success"
	if c <= int(intent.get("failure_threshold", -60)):
		return "failure"
	return "undecided"

# --- Serialization --------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"timelines": timelines,
		"current_timeline_id": current_timeline_id,
		"intentions": intentions,
		"convergence": convergence,
	}

func from_dict(d: Dictionary) -> void:
	timelines = []
	for t in d.get("timelines", []):
		timelines.append(t)
	current_timeline_id = String(d.get("current_timeline_id", "root"))
	intentions = d.get("intentions", {})
	convergence = d.get("convergence", {})
