# ending_screen.gd — Shows the world outcome resolved by PathManager.
extends CanvasLayer

signal closed()

var _panel: Panel
var _title_label: Label
var _subtitle_label: Label
var _text_label: Label
var _path_icon: TextureRect

func _ready() -> void:
	layer = 100
	visible = false
	_build_ui()

func _styled_label(lbl: Label, color: Color) -> void:
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)

func _build_ui() -> void:
	var hud_script: GDScript = load("res://scripts/ui/hud.gd")
	var C_LIME := Color("b3cd44")
	var C_OLIVE := Color("709f39")
	var C_CREAM := Color("ecf3ec")

	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	_panel = Panel.new()
	_panel.custom_minimum_size = Vector2(screen_size.x, screen_size.y)
	_panel.position = Vector2.ZERO
	_panel.add_theme_stylebox_override("panel", hud_script.pixel_box(Color(0.03, 0.03, 0.05, 0.97), C_LIME, 0, 0))
	add_child(_panel)

	var cx := screen_size.x / 2.0

	_title_label = Label.new()
	_title_label.position = Vector2(cx - 300, 120)
	_title_label.custom_minimum_size = Vector2(600, 60)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 42)
	_styled_label(_title_label, C_CREAM)
	_panel.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.position = Vector2(cx - 300, 190)
	_subtitle_label.custom_minimum_size = Vector2(600, 30)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.add_theme_font_size_override("font_size", 20)
	_styled_label(_subtitle_label, C_CREAM)
	_panel.add_child(_subtitle_label)

	_path_icon = TextureRect.new()
	_path_icon.position = Vector2(cx - 64, 240)
	_path_icon.custom_minimum_size = Vector2(128, 128)
	_path_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_path_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_panel.add_child(_path_icon)

	var text_scroll := ScrollContainer.new()
	text_scroll.position = Vector2(cx - 360, 400)
	text_scroll.custom_minimum_size = Vector2(720, 180)
	text_scroll.size = Vector2(720, 180)
	text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	text_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_panel.add_child(text_scroll)

	_text_label = Label.new()
	_text_label.custom_minimum_size = Vector2(710, 0)
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_font_size_override("font_size", 18)
	_styled_label(_text_label, C_CREAM)
	text_scroll.add_child(_text_label)

	var restart_btn := Button.new()
	restart_btn.text = "Return to the beginning"
	restart_btn.custom_minimum_size = Vector2(240, 40)
	restart_btn.position = Vector2(cx - 120, 600)
	restart_btn.add_theme_stylebox_override("normal", hud_script.pixel_box(C_OLIVE, C_LIME))
	restart_btn.add_theme_stylebox_override("hover", hud_script.pixel_box(C_OLIVE, C_CREAM))
	restart_btn.add_theme_color_override("font_color", C_CREAM)
	restart_btn.pressed.connect(_close)
	_panel.add_child(restart_btn)

func show_ending() -> void:
	var ending: Dictionary = PathManager.get_ending()

	_title_label.text = String(ending.title)
	_title_label.modulate = ending.color
	_subtitle_label.text = String(ending.subtitle)
	_text_label.text = String(ending.text)

	var icon_path: String = String(ending.icon)
	if ResourceLoader.exists(icon_path):
		_path_icon.texture = load(icon_path)

	visible = true

func _close() -> void:
	visible = false
	closed.emit()
	get_tree().reload_current_scene()
