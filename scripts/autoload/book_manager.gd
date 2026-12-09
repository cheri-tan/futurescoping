# BookManager.gd
# The Witch Manual: stores auto-drafted entries from simulations,
# player-typed notes, tags, and surfaces Links/Deductions.
extends Node

signal entry_added(entry_id: String)
signal entry_updated(entry_id: String)

# Entry: {
#   "id": String,
#   "timeline_id": String,
#   "title": String,
#   "clue_text": String,        # auto-drafted raw finding
#   "subject": String,          # clue subject (person/place/event)
#   "certainty": String,        # certain | likely | uncertain
#   "player_note": String,      # player-typed free text
#   "tags": Array[String],      # Person | Place | Event | Timeline
#   "sim_type": String,         # echo | glimpse | reweave
# }
var entries: Array[Dictionary] = []

# Deductions: auto-revealed Signposts from enough Links.
var revealed_signposts: Array[String] = []

var _next_id := 1

func add_entry(timeline_id: String, title: String, clue_text: String, subject: String, certainty: String, sim_type: String) -> String:
	var entry: Dictionary = {
		"id": "entry_%d" % _next_id,
		"timeline_id": timeline_id,
		"title": title,
		"clue_text": clue_text,
		"subject": subject,
		"certainty": certainty,
		"player_note": "",
		"tags": [],
		"sim_type": sim_type,
	}
	_next_id += 1
	entries.append(entry)
	entry_added.emit(entry.id)
	return entry.id

func set_note(entry_id: String, note: String) -> void:
	for e in entries:
		if e.id == entry_id:
			e.player_note = note
			entry_updated.emit(entry_id)
			_check_links(e)
			return

func toggle_tag(entry_id: String, tag: String) -> void:
	for e in entries:
		if e.id == entry_id:
			if tag in e.tags:
				e.tags.erase(tag)
			else:
				e.tags.append(tag)
			entry_updated.emit(entry_id)
			return

func get_entries_by_subject(subject: String) -> Array:
	var result: Array = []
	for e in entries:
		if e.subject == subject:
			result.append(e)
	return result

func get_entries_for_timeline(timeline_id: String) -> Array:
	var result: Array = []
	for e in entries:
		if e.timeline_id == timeline_id:
			result.append(e)
	return result

# --- Links & Deductions ---------------------------------------------------
# A Link exists between two entries sharing a tag OR a subject.
# When a subject accumulates enough player-typed-note entries,
# a Deduction (a Signpost id) is revealed.
const DEDUCTION_THRESHOLD := 2  # entries with notes on a subject
var deduction_map: Dictionary = {}  # subject -> signpost_id to reveal

func register_deduction(subject: String, signpost_id: String) -> void:
	deduction_map[subject] = signpost_id

func _check_links(updated_entry: Dictionary) -> void:
	if String(updated_entry.player_note).strip_edges() == "":
		return
	var subject: String = String(updated_entry.subject)
	var noted_count := 0
	for e in entries:
		if e.subject == subject and String(e.player_note).strip_edges() != "":
			noted_count += 1
	if noted_count >= DEDUCTION_THRESHOLD and deduction_map.has(subject):
		var sp_id: String = deduction_map[subject]
		if not sp_id in revealed_signposts:
			revealed_signposts.append(sp_id)

# --- Serialization --------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"entries": entries,
		"revealed_signposts": revealed_signposts,
		"deduction_map": deduction_map,
	}

func from_dict(d: Dictionary) -> void:
	entries = d.get("entries", [])
	revealed_signposts = d.get("revealed_signposts", [])
	deduction_map = d.get("deduction_map", {})
	_next_id = entries.size() + 1
