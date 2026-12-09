# AetherManager.gd
# Manages the simulation resource (Aether), Blind state, and Fateful Threads.
extends Node

signal aether_changed(new_value: int, max_value: int)
signal threads_changed(new_value: int, max_value: int)
signal blind_state_entered()
signal blind_state_exited()

const AETHER_MAX_DEFAULT := 100
const AETHER_REGEN_PER_TRANSITION := 2
const FATEFUL_THREAD_MAX := 2

var aether_max: int = AETHER_MAX_DEFAULT
var aether: int = AETHER_MAX_DEFAULT
var threads: int = FATEFUL_THREAD_MAX
var is_blind: bool = false

func _ready() -> void:
	# Start with full resources in the demo.
	aether = aether_max
	threads = FATEFUL_THREAD_MAX
	is_blind = false

# --- Aether ---------------------------------------------------------------

func spend_aether(amount: int) -> bool:
	if amount <= 0:
		return true
	if aether < amount:
		return false
	aether -= amount
	aether_changed.emit(aether, aether_max)
	if aether <= 0 and not is_blind:
		_enter_blind()
	return true

func add_aether(amount: int) -> void:
	if amount <= 0:
		return
	var before := aether
	aether = min(aether + amount, aether_max)
	aether_changed.emit(aether, aether_max)
	if is_blind and aether >= _cheapest_sim_cost():
		_exit_blind()

func on_scene_transition() -> void:
	add_aether(AETHER_REGEN_PER_TRANSITION)

func rest() -> void:
	# Restore Aether to full at a safe point.
	aether = aether_max
	aether_changed.emit(aether, aether_max)
	if is_blind and aether >= _cheapest_sim_cost():
		_exit_blind()

# --- Fateful Threads ------------------------------------------------------

func spend_thread() -> bool:
	if threads <= 0:
		return false
	threads -= 1
	threads_changed.emit(threads, FATEFUL_THREAD_MAX)
	return true

func refresh_threads() -> void:
	threads = FATEFUL_THREAD_MAX
	threads_changed.emit(threads, FATEFUL_THREAD_MAX)

# --- Blind state ----------------------------------------------------------

func _cheapest_sim_cost() -> int:
	# Echo is the cheapest simulation (see SimulationManager).
	return 20

func _enter_blind() -> void:
	is_blind = true
	blind_state_entered.emit()

func _exit_blind() -> void:
	is_blind = false
	blind_state_exited.emit()

# --- Serialization --------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"aether_max": aether_max,
		"aether": aether,
		"threads": threads,
		"is_blind": is_blind,
	}

func from_dict(d: Dictionary) -> void:
	aether_max = int(d.get("aether_max", AETHER_MAX_DEFAULT))
	aether = int(d.get("aether", aether_max))
	threads = int(d.get("threads", FATEFUL_THREAD_MAX))
	is_blind = bool(d.get("is_blind", false))
	aether_changed.emit(aether, aether_max)
	threads_changed.emit(threads, FATEFUL_THREAD_MAX)
