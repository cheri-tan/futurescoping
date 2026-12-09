# audio_manager.gd — Central audio controller.
# BGM:       Silver Palace loops continuously in the background.
# Footstep:  Walking on Grass plays while Ciel is moving, stops when idle.
# UI click:  Obj Inventory sound plays on any button/choice interaction.
extends Node

const BGM_PATH       := "res://assets/audio/silverpalace.mp3"
const FOOTSTEP_PATH  := "res://assets/audio/Walking on Grass.mp3"
const UI_CLICK_PATH  := "res://assets/audio/Obj Inventory 01.wav"

var _bgm:      AudioStreamPlayer
var _footstep: AudioStreamPlayer
var _ui:       AudioStreamPlayer

func _ready() -> void:
	_bgm = _make_player(BGM_PATH, 0.0, true)
	_footstep = _make_player(FOOTSTEP_PATH, -4.0, true)
	_ui = _make_player(UI_CLICK_PATH, 2.0, false)

	if _bgm and _bgm.stream:
		_bgm.play()

func _make_player(path: String, volume_db: float, looping: bool) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	if stream == null:
		return null
	# Enable looping for streams that support it.
	if looping:
		if stream is AudioStreamMP3:
			stream.loop = true
		elif stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = 0
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = "Master"
	add_child(player)
	return player

# --- Footstep control (called from player.gd) ----------------------------

func start_footstep() -> void:
	if _footstep and _footstep.stream and not _footstep.playing:
		_footstep.play()

func stop_footstep() -> void:
	if _footstep and _footstep.playing:
		_footstep.stop()

# --- UI click (called from any UI that has button interactions) -----------

func play_ui_click() -> void:
	if _ui and _ui.stream:
		_ui.stop()
		_ui.play()
