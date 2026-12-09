# dialogue_box.gd — Bottom dialogue panel: speaker, text, choice buttons.
extends CanvasLayer

signal choice_selected(index: int)

var _panel: Panel
var _speaker_label: Label
var _text_scroll: ScrollContainer
var _text_label: Label
var _choice_scroll: ScrollContainer
var _choice_container: VBoxContainer
var _continue_hint: Label

var _hud_script: GDScript
var _num_choices: int = 0

func _ready() -> void:
	layer = 20
	visible = false
	_build_ui()
	DialogueManager.dialogue_line.connect(_on_line)
	DialogueManager.dialogue_choices.connect(_on_choices)
	DialogueManager.dialogue_started.connect(_on_started)
	DialogueManager.dialogue_ended.connect(_on_ended)

func _build_ui() -> void:
	_hud_script = load("res://scripts/ui/hud.gd")
	var C_DEEP := Color("0f5552")
	var C_LIME := Color("b3cd44")
	var C_OLIVE := Color("709f39")
	var C_CREAM := Color("ecf3ec")

	var margin := 20
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	var panel_height := 220
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", _hud_script.pixel_box(Color(Color("0f3d3a"), 0.95), C_LIME))
	_panel.custom_minimum_size = Vector2(screen_size.x - margin * 2, panel_height)
	_panel.position = Vector2(margin, screen_size.y - panel_height - 20)
	_panel.clip_contents = true
	add_child(_panel)

	_speaker_label = Label.new()
	_speaker_label.position = Vector2(20, 16)
	_speaker_label.add_theme_font_size_override("font_size", 20)
	_speaker_label.add_theme_color_override("font_color", C_LIME)
	_speaker_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_speaker_label.add_theme_constant_override("shadow_offset_x", 1)
	_speaker_label.add_theme_constant_override("shadow_offset_y", 1)
	_panel.add_child(_speaker_label)

	# Scrollable text area so long dialogue doesn't overflow.
	_text_scroll = ScrollContainer.new()
	_text_scroll.position = Vector2(20, 48)
	_text_scroll.custom_minimum_size = Vector2(_panel.custom_minimum_size.x - 40, 80)
	_text_scroll.size = Vector2(_panel.custom_minimum_size.x - 40, 80)
	_text_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_text_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_panel.add_child(_text_scroll)

	_text_label = Label.new()
	_text_label.custom_minimum_size = Vector2(_panel.custom_minimum_size.x - 50, 0)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_color_override("font_color", C_CREAM)
	_text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_text_label.add_theme_constant_override("shadow_offset_x", 1)
	_text_label.add_theme_constant_override("shadow_offset_y", 1)
	_text_scroll.add_child(_text_label)

	_continue_hint = Label.new()
	_continue_hint.text = "[Space/Enter] continue"
	_continue_hint.position = Vector2(_panel.custom_minimum_size.x - 200, 12)
	_continue_hint.add_theme_color_override("font_color", C_OLIVE)
	_panel.add_child(_continue_hint)

	# Scrollable choice area so many options don't overflow.
	_choice_scroll = ScrollContainer.new()
	_choice_scroll.position = Vector2(20, 134)
	_choice_scroll.custom_minimum_size = Vector2(_panel.custom_minimum_size.x - 40, 76)
	_choice_scroll.size = Vector2(_panel.custom_minimum_size.x - 40, 76)
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_panel.add_child(_choice_scroll)

	_choice_container = VBoxContainer.new()
	_choice_container.custom_minimum_size = Vector2(_panel.custom_minimum_size.x - 50, 0)
	_choice_scroll.add_child(_choice_container)

func _on_started() -> void:
	visible = true

func _on_ended() -> void:
	visible = false

func _on_line(speaker: String, text: String) -> void:
	_speaker_label.text = speaker
	_text_label.text = text
	_clear_choices()
	_continue_hint.visible = true
	# Auto-scroll to bottom after text updates.
	await get_tree().process_frame
	_text_scroll.scroll_vertical = int(_text_scroll.get_v_scroll_bar().max_value)

func _on_choices(choices: Array) -> void:
	var C_DEEP := Color("0f5552")
	var C_OLIVE := Color("709f39")
	var C_CREAM := Color("ecf3ec")
	var C_LIME := Color("b3cd44")

	_clear_choices()
	_continue_hint.visible = false
	_num_choices = choices.size()
	for i in choices.size():
		var c: Dictionary = choices[i]
		var btn := Button.new()
		btn.text = "%d. %s" % [i + 1, String(c.get("text", ""))]
		btn.custom_minimum_size = Vector2(_choice_container.custom_minimum_size.x, 22)
		btn.add_theme_stylebox_override("normal", _hud_script.pixel_box(C_DEEP, C_OLIVE))
		btn.add_theme_stylebox_override("hover", _hud_script.pixel_box(C_DEEP, C_LIME))
		btn.add_theme_color_override("font_color", C_CREAM)
		var idx := i
		btn.pressed.connect(func(): AudioManager.play_ui_click(); choice_selected.emit(idx))
		_choice_container.add_child(btn)
	# Auto-scroll choices to top.
	await get_tree().process_frame
	_choice_scroll.scroll_vertical = 0

func _clear_choices() -> void:
	for c in _choice_container.get_children():
		c.queue_free()
	_num_choices = 0

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("dialogue_advance") or event.is_action_pressed("interact"):
		# Only advance if no choices are shown.
		if _choice_container.get_child_count() == 0:
			AudioManager.play_ui_click()
			DialogueManager.advance()
	# Number keys 1-9 to select choices.
	if _num_choices > 0 and event is InputEventKey and event.pressed and not event.echo:
		var key_num := -1
		match event.keycode:
			KEY_1: key_num = 0
			KEY_2: key_num = 1
			KEY_3: key_num = 2
			KEY_4: key_num = 3
			KEY_5: key_num = 4
			KEY_6: key_num = 5
			KEY_7: key_num = 6
			KEY_8: key_num = 7
			KEY_9: key_num = 8
		if key_num >= 0 and key_num < _num_choices:
			AudioManager.play_ui_click()
			choice_selected.emit(key_num)
