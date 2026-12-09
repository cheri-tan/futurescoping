# simulation_overlay.gd — Simulation mode.
# Phase 1 (chooser):  A small HUD strip at the top lets Ciel pick a sim type.
#                     The world is tinted purple with drifting snowflake particles.
# Phase 2 (active):   The book is dismissed; Ciel can walk and talk freely.
#                     All NPC interactions are tagged as happening in sim-time.
#                     A thin reminder bar stays at the top. ESC or the Exit button ends the sim.
extends CanvasLayer

signal closed()

# ---- Phase flags --------------------------------------------------------
enum Phase { NONE, CHOOSER, ACTIVE }
var _phase: Phase = Phase.NONE

# ---- Overlay nodes ------------------------------------------------------
var _purple_overlay: ColorRect       # full-screen purple tint
var _particles_node: Node2D          # parent for snowflake sprites

# ---- Chooser HUD strip --------------------------------------------------
var _chooser_panel: PanelContainer
var _sim_buttons: Array = []

# ---- Active-mode reminder bar -------------------------------------------
var _reminder_panel: PanelContainer
var _reminder_label: Label
var _exit_btn: Button

# ---- Particle bookkeeping -----------------------------------------------
var _flakes: Array = []
const FLAKE_COUNT := 55
const FLAKE_CHARS := ["*", "·", "✦", "❄", "✧", "+"]

# ---- Palette ------------------------------------------------------------
const C_PURPLE_TINT := Color(0.22, 0.04, 0.38, 0.52)
const C_DARK := Color("0f3d3a")
const C_LIME := Color("b3cd44")
const C_CREAM := Color("ecf3ec")
const C_GOLD := Color("c8a832")
const C_ACCENT_PURPLE := Color("b06aff")

var _hud_script: GDScript

func _ready() -> void:
	layer = 30
	visible = false
	_hud_script = load("res://scripts/ui/hud.gd")
	_build_ui()
	SimulationManager.simulation_completed.connect(_on_completed)
	SimulationManager.simulation_failed.connect(_on_failed)

# ---- UI build -----------------------------------------------------------

func _build_ui() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size

	# Full-screen purple overlay (always present while visible).
	_purple_overlay = ColorRect.new()
	_purple_overlay.color = C_PURPLE_TINT
	_purple_overlay.position = Vector2.ZERO
	_purple_overlay.size = screen
	_purple_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_purple_overlay)

	# Particle node (snowflakes drawn as Labels, animated in _process).
	_particles_node = Node2D.new()
	_particles_node.z_index = 5
	add_child(_particles_node)
	_spawn_flakes(screen)

	# --- Chooser strip (top of screen) ---
	_chooser_panel = PanelContainer.new()
	_chooser_panel.add_theme_stylebox_override("panel", _hud_script.pixel_box(Color(0.1, 0.0, 0.2, 0.93), C_ACCENT_PURPLE, 3, 10))
	_chooser_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_chooser_panel.offset_bottom = 64
	add_child(_chooser_panel)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 20)
	_chooser_panel.add_child(hbox)

	var prompt := Label.new()
	prompt.text = "Choose a Vision:"
	prompt.add_theme_color_override("font_color", C_ACCENT_PURPLE)
	prompt.add_theme_font_size_override("font_size", 15)
	hbox.add_child(prompt)

	for sim in SimulationManager.available_simulations:
		var cost := SimulationManager.compute_cost(sim.type)
		var extra := " [+Thread]" if sim.get("thread", false) else ""
		var btn := Button.new()
		btn.text = "%s  (%d Aether%s)" % [sim.name, cost, extra]
		btn.tooltip_text = sim.desc
		btn.custom_minimum_size = Vector2(180, 36)
		btn.add_theme_font_size_override("font_size", 13)
		btn.add_theme_stylebox_override("normal", _hud_script.pixel_box(Color(0.18, 0.04, 0.32), C_ACCENT_PURPLE, 2, 8))
		btn.add_theme_stylebox_override("hover", _hud_script.pixel_box(Color(0.3, 0.1, 0.5), C_GOLD, 2, 8))
		btn.add_theme_color_override("font_color", C_CREAM)
		btn.disabled = not SimulationManager.can_run(sim.type)
		var t: String = sim.type
		btn.pressed.connect(func(): AudioManager.play_ui_click(); _run(t))
		hbox.add_child(btn)
		_sim_buttons.append(btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.custom_minimum_size = Vector2(80, 36)
	cancel_btn.add_theme_font_size_override("font_size", 13)
	cancel_btn.add_theme_stylebox_override("normal", _hud_script.pixel_box(Color(0.25, 0.05, 0.05), Color(0.8, 0.3, 0.3), 2, 8))
	cancel_btn.add_theme_stylebox_override("hover", _hud_script.pixel_box(Color(0.4, 0.1, 0.1), Color(1, 0.5, 0.5), 2, 8))
	cancel_btn.add_theme_color_override("font_color", C_CREAM)
	cancel_btn.pressed.connect(func(): AudioManager.play_ui_click(); _close())
	hbox.add_child(cancel_btn)

	# --- Active-mode reminder bar (shown during active sim, hidden during chooser) ---
	_reminder_panel = PanelContainer.new()
	_reminder_panel.add_theme_stylebox_override("panel", _hud_script.pixel_box(Color(0.1, 0.0, 0.2, 0.90), C_ACCENT_PURPLE, 2, 6))
	_reminder_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_reminder_panel.offset_bottom = 38
	_reminder_panel.visible = false
	add_child(_reminder_panel)

	var rbox := HBoxContainer.new()
	rbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rbox.add_theme_constant_override("separation", 24)
	_reminder_panel.add_child(rbox)

	_reminder_label = Label.new()
	_reminder_label.text = "VISION ACTIVE — walk and talk; NPCs show simulated interactions"
	_reminder_label.add_theme_color_override("font_color", C_ACCENT_PURPLE)
	_reminder_label.add_theme_font_size_override("font_size", 13)
	rbox.add_child(_reminder_label)

	_exit_btn = Button.new()
	_exit_btn.text = "End Vision  [ESC]"
	_exit_btn.custom_minimum_size = Vector2(130, 26)
	_exit_btn.add_theme_font_size_override("font_size", 12)
	_exit_btn.add_theme_stylebox_override("normal", _hud_script.pixel_box(Color(0.25, 0.05, 0.05), Color(0.8, 0.3, 0.3), 2, 6))
	_exit_btn.add_theme_stylebox_override("hover", _hud_script.pixel_box(Color(0.4, 0.1, 0.1), Color(1, 0.5, 0.5), 2, 6))
	_exit_btn.add_theme_color_override("font_color", C_CREAM)
	_exit_btn.pressed.connect(func(): AudioManager.play_ui_click(); _close())
	rbox.add_child(_exit_btn)

# ---- Snowflakes ---------------------------------------------------------

func _spawn_flakes(screen: Vector2) -> void:
	for i in FLAKE_COUNT:
		var lbl := Label.new()
		lbl.text = FLAKE_CHARS[i % FLAKE_CHARS.size()]
		var sz := randf_range(10, 20)
		lbl.add_theme_font_size_override("font_size", int(sz))
		var alpha := randf_range(0.3, 0.9)
		lbl.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0, alpha))
		lbl.position = Vector2(randf_range(0, screen.x), randf_range(0, screen.y))
		_particles_node.add_child(lbl)
		_flakes.append({
			"label": lbl,
			"speed": randf_range(18, 55),
			"drift": randf_range(-18, 18),
			"screen_w": screen.x,
			"screen_h": screen.y,
		})

func _process(delta: float) -> void:
	if _phase == Phase.NONE:
		return
	for f in _flakes:
		var lbl: Label = f.label
		lbl.position.y += f.speed * delta
		lbl.position.x += f.drift * delta
		if lbl.position.y > f.screen_h + 20:
			lbl.position.y = -20
			lbl.position.x = randf_range(0, f.screen_w)
		elif lbl.position.x < -20:
			lbl.position.x = f.screen_w + 10
		elif lbl.position.x > f.screen_w + 20:
			lbl.position.x = -10

# ---- Open / close -------------------------------------------------------

func open() -> void:
	_phase = Phase.CHOOSER
	visible = true
	_chooser_panel.visible = true
	_reminder_panel.visible = false
	_refresh_button_costs()

func _close() -> void:
	_phase = Phase.NONE
	current_sim_type = ""
	visible = false
	closed.emit()

# ---- Sim type selected: switch to active mode ---------------------------

func _run(sim_type: String) -> void:
	if not SimulationManager.can_run(sim_type):
		return
	var sim_data := _demo_data_for(sim_type)
	SimulationManager.run_simulation(sim_type, sim_data)
	_enter_active_phase(sim_type)

func _enter_active_phase(sim_type: String) -> void:
	_phase = Phase.ACTIVE
	current_sim_type = sim_type
	_chooser_panel.visible = false
	_reminder_panel.visible = true
	var type_names := {"echo": "Past Echo", "glimpse": "Future Glimpse", "reweave": "Reweave"}
	_reminder_label.text = "VISION: %s — walk and talk; NPCs show simulated interactions  [ESC to end]" % type_names.get(sim_type, sim_type)
	# Signal main so player input is unblocked during the active phase.
	closed.emit()   # re-use to unblock player movement
	# Keep the overlay visible (we don't go fully invisible).

# ---- Helpers ------------------------------------------------------------

func _refresh_button_costs() -> void:
	for i in _sim_buttons.size():
		var sim: Dictionary = SimulationManager.available_simulations[i]
		var btn: Button = _sim_buttons[i]
		var cost := SimulationManager.compute_cost(sim.type)
		var extra := " [+Thread]" if sim.get("thread", false) else ""
		btn.text = "%s  (%d Aether%s)" % [sim.name, cost, extra]
		btn.disabled = not SimulationManager.can_run(sim.type)

func _demo_data_for(sim_type: String) -> Dictionary:
	var base: Dictionary = { "subject": "Mira" }
	match sim_type:
		"echo":
			base.title = "Past Echo — Mira at the fountain"
			base.clue_text = "Mira dropped her locket by the fountain three nights ago. She has been distracted ever since."
			base.certainty = "certain"
		"glimpse":
			base.title = "Future Glimpse — Mira at the crossroads"
			base.clue_text = "If Mira leaves town tonight, she will reach the city by dawn. If she stays, she may mend things here."
			base.certainty = "likely"
		"reweave":
			base.title = "Reweave — The locket returns"
			base.clue_text = "You change the thread: the locket now rests on Mira's windowsill. She will find it at dawn."
			base.certainty = "certain"
			base.reweave_override_flags = { "mira_has_locket": true }
	return base

func _on_completed(_sim_type: String, _entry_id: String) -> void:
	pass   # Result is now experienced through NPC dialogue, not a book page.

func _on_failed(reason: String) -> void:
	# Flash the reminder bar text briefly.
	if _reminder_label:
		_reminder_label.text = "Vision Failed: " + reason
		_reminder_label.add_theme_color_override("font_color", Color(1, 0.4, 0.4))

func is_sim_active() -> bool:
	return _phase == Phase.ACTIVE

var current_sim_type: String = ""   # "echo" | "glimpse" | "reweave" | ""

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		AudioManager.play_ui_click()
		_close()
