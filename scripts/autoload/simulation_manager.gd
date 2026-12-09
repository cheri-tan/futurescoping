# SimulationManager.gd
# Runs Echo / Glimpse / Reweave simulations, computes costs,
# reveals clues, and forks timelines on Reweave.
extends Node

signal simulation_started(sim_type: String)
signal simulation_completed(sim_type: String, entry_id: String)
signal simulation_failed(reason: String)

const ECHO_BASE := 20
const GLIMPSE_BASE := 35
const REWEAVE_BASE := 60
const DEPTH_PER_BEAT := 0.25
const DEPTH_CAP := 3.0
const CLARITY_CLEAR := 1.5

var available_simulations: Array[Dictionary] = []

func _ready() -> void:
	available_simulations = [
		{
			"type": "echo",
			"name": "Past Echo",
			"desc": "Observe an event from the past. Certain.",
			"base": ECHO_BASE,
			"target": "past",
		},
		{
			"type": "glimpse",
			"name": "Future Glimpse",
			"desc": "Peek at a probable future. Uncertain.",
			"base": GLIMPSE_BASE,
			"target": "future",
		},
		{
			"type": "reweave",
			"name": "Reweave",
			"desc": "Change an event. Costs a Fateful Thread.",
			"base": REWEAVE_BASE,
			"target": "both",
			"thread": true,
		},
	]

# --- Cost computation -----------------------------------------------------

func compute_cost(sim_type: String, depth_beats: int = 0, clear: bool = false) -> int:
	var base: int
	match sim_type:
		"echo": base = ECHO_BASE
		"glimpse": base = GLIMPSE_BASE
		"reweave": base = REWEAVE_BASE
		_: base = 999
	var depth_factor: float = min(1.0 + depth_beats * DEPTH_PER_BEAT, DEPTH_CAP)
	var clarity_factor: float = 1.0
	if sim_type == "glimpse" and clear:
		clarity_factor = CLARITY_CLEAR
	return int(round(base * depth_factor * clarity_factor))

# --- Running a simulation -------------------------------------------------
# sim_data contains the content to reveal: {
#   "title", "clue_text", "subject", "certainty", "reweave_override_flags"
# }

func can_run(sim_type: String, depth_beats: int = 0, clear: bool = false) -> bool:
	if AetherManager.is_blind:
		return false
	var cost := compute_cost(sim_type, depth_beats, clear)
	if AetherManager.aether < cost:
		return false
	if sim_type == "reweave" and AetherManager.threads <= 0:
		return false
	return true

func run_simulation(sim_type: String, sim_data: Dictionary, depth_beats: int = 0, clear: bool = false) -> void:
	simulation_started.emit(sim_type)
	var cost := compute_cost(sim_type, depth_beats, clear)

	if not AetherManager.spend_aether(cost):
		simulation_failed.emit("Not enough Aether.")
		return

	if sim_type == "reweave":
		if not AetherManager.spend_thread():
			simulation_failed.emit("No Fateful Threads remaining.")
			return
		# Fork the timeline with the override flags.
		var override: Dictionary = sim_data.get("reweave_override_flags", {})
		GameState.fork_timeline(override)

	var timeline_id := GameState.current_timeline_id
	var title: String = sim_data.get("title", "Simulation")
	var clue_text: String = sim_data.get("clue_text", "")
	var subject: String = sim_data.get("subject", "")
	var certainty: String = sim_data.get("certainty", "certain")

	var entry_id := BookManager.add_entry(
		timeline_id, title, clue_text, subject, certainty, sim_type
	)
	simulation_completed.emit(sim_type, entry_id)

func get_shortfall(sim_type: String, depth_beats: int = 0, clear: bool = false) -> int:
	var cost := compute_cost(sim_type, depth_beats, clear)
	return max(0, cost - AetherManager.aether)
