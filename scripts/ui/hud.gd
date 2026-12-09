# hud.gd — Pixel-styled HUD.
#   Top-left:  Mini-map showing player/NPC/building positions.
#   Below map: Aether meter, Fateful Threads, Intention, Blind indicator.
#   Top-right: Clickable book icon to open the Witch Manual menu.
#   Bottom:    Controls bar with key "chips".
# Path affinity is intentionally NOT shown — it is a hidden mechanic.
extends CanvasLayer

signal book_icon_pressed()

# Palette sampled from the pixel grass tiles.
const C_DARK := Color("0f3d3a")
const C_DEEP := Color("0f5552")
const C_LIME := Color("b3cd44")
const C_OLIVE := Color("709f39")
const C_CREAM := Color("ecf3ec")
const C_PINK := Color("f6a6b2")

const AETHER_BAR_WIDTH := 180
const AETHER_BAR_HEIGHT := 14

# Mini-map config.
const MAP_SIZE := 120
const MAP_WORLD_W := 1152.0
const MAP_WORLD_H := 648.0

var _aether_bar: ProgressBar
var _aether_label: Label
var _threads_label: Label
var _intention_label: Label
var _blind_label: Label
var _controls_bar: PanelContainer
var _minimap_panel: Panel
var _minimap_canvas: Control
var _book_btn: Button

func _ready() -> void:
	layer = 10
	_build_ui()
	AetherManager.aether_changed.connect(_on_aether_changed)
	AetherManager.threads_changed.connect(_on_threads_changed)
	AetherManager.blind_state_entered.connect(_on_blind_entered)
	AetherManager.blind_state_exited.connect(_on_blind_exited)
	DialogueManager.dialogue_started.connect(func(): _controls_bar.visible = false)
	DialogueManager.dialogue_ended.connect(func(): _controls_bar.visible = true)
	_on_aether_changed(AetherManager.aether, AetherManager.aether_max)
	_on_threads_changed(AetherManager.threads, AetherManager.FATEFUL_THREAD_MAX)
	_blind_label.visible = AetherManager.is_blind

# --- Pixel style helpers -------------------------------------------------

static func pixel_box(fill: Color, border: Color, border_w := 3, pad := 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_offset = Vector2(3, 3)
	sb.shadow_size = 0
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.5
	sb.content_margin_bottom = pad * 0.5
	return sb

func _label(text: String, color: Color, size := 14) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_font_size_override("font_size", size)
	return l

# --- Build ----------------------------------------------------------------

func _build_ui() -> void:
	_build_minimap()
	_build_status_panel()
	_build_book_icon()
	_build_controls_bar()

func _build_minimap() -> void:
	_minimap_panel = Panel.new()
	_minimap_panel.custom_minimum_size = Vector2(MAP_SIZE + 8, MAP_SIZE + 8)
	_minimap_panel.position = Vector2(10, 10)
	_minimap_panel.add_theme_stylebox_override("panel", pixel_box(Color(C_DARK, 0.92), C_LIME, 2))
	add_child(_minimap_panel)

	# Map background (dark green).
	var bg := ColorRect.new()
	bg.color = Color(0.12, 0.28, 0.18)
	bg.position = Vector2(4, 4)
	bg.size = Vector2(MAP_SIZE, MAP_SIZE)
	_minimap_panel.add_child(bg)

	# Canvas for drawing dots.
	_minimap_canvas = Control.new()
	_minimap_canvas.position = Vector2(4, 4)
	_minimap_canvas.custom_minimum_size = Vector2(MAP_SIZE, MAP_SIZE)
	_minimap_canvas.size = Vector2(MAP_SIZE, MAP_SIZE)
	_minimap_canvas.connect("draw", _draw_minimap)
	_minimap_panel.add_child(_minimap_canvas)

	# "MAP" label.
	var lbl := _label("MAP", C_CREAM, 10)
	lbl.position = Vector2(MAP_SIZE / 2 - 8, MAP_SIZE + 4)
	_minimap_panel.add_child(lbl)

func _build_status_panel() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", pixel_box(Color(C_DARK, 0.92), C_LIME))
	panel.position = Vector2(10, MAP_SIZE + 28)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vbox.add_child(row)

	_aether_label = _label("AETHER 100/100", C_CREAM)
	row.add_child(_aether_label)

	_aether_bar = ProgressBar.new()
	_aether_bar.custom_minimum_size = Vector2(AETHER_BAR_WIDTH, AETHER_BAR_HEIGHT)
	_aether_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_aether_bar.show_percentage = false
	_aether_bar.min_value = 0
	_aether_bar.max_value = 100
	_aether_bar.value = 100
	_aether_bar.add_theme_stylebox_override("background", pixel_box(C_DEEP, Color.BLACK, 2, 0))
	var fill := pixel_box(C_LIME, C_OLIVE, 2, 0)
	fill.shadow_color = Color(0, 0, 0, 0)
	_aether_bar.add_theme_stylebox_override("fill", fill)
	row.add_child(_aether_bar)

	_threads_label = _label("THREADS 2/2", C_PINK)
	row.add_child(_threads_label)

	_intention_label = _label("INTENTION: —", C_LIME, 13)
	vbox.add_child(_intention_label)

	_blind_label = _label("BLIND — cannot simulate", Color(1, 0.35, 0.35), 13)
	_blind_label.visible = false
	vbox.add_child(_blind_label)

func _build_book_icon() -> void:
	_book_btn = Button.new()
	_book_btn.custom_minimum_size = Vector2(48, 48)
	var screen_w := get_viewport().get_visible_rect().size.x
	_book_btn.position = Vector2(screen_w - 62, 10)
	_book_btn.add_theme_stylebox_override("normal", pixel_box(Color("3b2517", 0.92), Color("c8a832"), 3, 4))
	_book_btn.add_theme_stylebox_override("hover", pixel_box(Color("5a3a22", 0.95), Color("c8a832"), 3, 4))
	_book_btn.add_theme_stylebox_override("pressed", pixel_box(Color("2a1810"), Color("c8a832"), 3, 4))
	_book_btn.add_theme_color_override("font_color", Color("c8a832"))
	_book_btn.add_theme_font_size_override("font_size", 24)
	_book_btn.text = "B"
	_book_btn.tooltip_text = "Witch Manual [B]"
	_book_btn.pressed.connect(func(): AudioManager.play_ui_click(); book_icon_pressed.emit())
	add_child(_book_btn)

	# Small "BOOK" label under it.
	var lbl := _label("BOOK", C_CREAM, 10)
	lbl.position = Vector2(screen_w - 58, 60)
	add_child(lbl)

func _build_controls_bar() -> void:
	_controls_bar = PanelContainer.new()
	_controls_bar.add_theme_stylebox_override("panel", pixel_box(Color(C_DARK, 0.92), C_LIME))
	_controls_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_controls_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_controls_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_controls_bar.offset_top = -10
	_controls_bar.offset_bottom = -10
	add_child(_controls_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	_controls_bar.add_child(hbox)

	for pair in [["WASD", "Move"], ["F", "Interact"], ["Q", "Simulate"], ["B", "Book"], ["ESC", "Close"]]:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", pixel_box(C_LIME, C_DEEP, 2, 6))
		var key := _label(String(pair[0]), C_DARK, 13)
		key.remove_theme_color_override("font_shadow_color")
		chip.add_child(key)
		item.add_child(chip)
		item.add_child(_label(String(pair[1]), C_CREAM, 13))
		hbox.add_child(item)

# --- Mini-map drawing -----------------------------------------------------

func _process(_delta: float) -> void:
	if _minimap_canvas:
		_minimap_canvas.queue_redraw()

func _draw_minimap() -> void:
	var main_node := get_tree().current_scene
	if main_node == null:
		return
	# Draw buildings as small brown rects.
	var building_positions := [
		[Vector2(20, 100), Vector2(96, 84)],     # House
		[Vector2(960, 20), Vector2(96, 108)],     # Chapel
		[Vector2(440, 540), Vector2(168, 60)],    # Market
	]
	for bp in building_positions:
		var bpos: Vector2 = bp[0]
		var bsize: Vector2 = bp[1]
		var mx := bpos.x / MAP_WORLD_W * MAP_SIZE
		var my := bpos.y / MAP_WORLD_H * MAP_SIZE
		var mw := bsize.x / MAP_WORLD_W * MAP_SIZE
		var mh := bsize.y / MAP_WORLD_H * MAP_SIZE
		_minimap_canvas.draw_rect(Rect2(mx, my, maxf(mw, 3), maxf(mh, 3)), Color(0.6, 0.4, 0.25))

	# Draw NPCs as blue dots.
	var npcs_node: Array = main_node.get("npcs") if main_node.get("npcs") != null else []
	for npc in npcs_node:
		if npc is Node2D and npc.name != "Study":
			var np: Vector2 = npc.global_position
			var mx := np.x / MAP_WORLD_W * MAP_SIZE
			var my := np.y / MAP_WORLD_H * MAP_SIZE
			_minimap_canvas.draw_rect(Rect2(mx - 2, my - 2, 4, 4), Color(0.3, 0.6, 1.0))

	# Draw player as a bright green dot.
	var player_node = main_node.get("player")
	if player_node and player_node is Node2D:
		var pp: Vector2 = player_node.global_position
		var mx := pp.x / MAP_WORLD_W * MAP_SIZE
		var my := pp.y / MAP_WORLD_H * MAP_SIZE
		_minimap_canvas.draw_rect(Rect2(mx - 3, my - 3, 6, 6), C_LIME)

# --- Updates --------------------------------------------------------------

func set_intention(text: String) -> void:
	_intention_label.text = "INTENTION: " + text

func _on_aether_changed(new_val: int, max_val: int) -> void:
	_aether_label.text = "AETHER %d/%d" % [new_val, max_val]
	_aether_bar.max_value = max_val
	_aether_bar.value = new_val

func _on_threads_changed(new_val: int, max_val: int) -> void:
	_threads_label.text = "THREADS %d/%d" % [new_val, max_val]

func _on_blind_entered() -> void:
	_blind_label.visible = true

func _on_blind_exited() -> void:
	_blind_label.visible = false
