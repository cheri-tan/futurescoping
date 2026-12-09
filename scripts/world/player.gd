# player.gd — Ciel. Top-down movement + interaction + sim/book triggers.
extends CharacterBody2D

signal interact_pressed()
signal simulate_requested()
signal book_requested()

const SPEED := 160.0
const INTERACT_RANGE := 60.0
# Standardized pixel-art sprite: 22px-tall art grid shared by every character,
# displayed at an integer 3x so each art pixel matches the world's 3px grid
# (see the grass tile). Feet are anchored to the node origin.
const SPRITE_SCALE := 3.0
const SPRITE_Y_OFFSET := -33.0   # -(22 / 2) * 3
const LABEL_Y_OFFSET := -86.0

@export var interact_target: Node = null

var _sprite: Sprite2D
var _facing: Vector2 = Vector2.DOWN
var input_blocked := false

const SPRITE_PATH := "res://assets/sprites/ciel.png"

func _ready() -> void:
	var tw := 96.0
	var th := 144.0
	if ResourceLoader.exists(SPRITE_PATH):
		var tex: Texture2D = load(SPRITE_PATH)
		tw = float(tex.get_width())
		th = float(tex.get_height())
		_sprite = Sprite2D.new()
		_sprite.texture = tex
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		_sprite.centered = true
		_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
		_sprite.position = Vector2(0, SPRITE_Y_OFFSET)
		_sprite.z_index = 1
		add_child(_sprite)
	else:
		var body := ColorRect.new()
		body.size = Vector2(24, 32)
		body.color = Color(0.8, 0.4, 0.9)
		body.position = -body.size / 2
		add_child(body)
	# Drop shadow under the sprite for grounding.
	var shadow := ColorRect.new()
	shadow.color = Color(0, 0, 0, 0.3)
	shadow.size = Vector2(tw * SPRITE_SCALE * 0.6, 5.0)
	shadow.position = -shadow.size / 2.0
	shadow.z_index = 0
	add_child(shadow)
	# Name label — sits just above the head.
	var label := Label.new()
	label.text = "Ciel"
	label.position = Vector2(-22, LABEL_Y_OFFSET)
	label.add_theme_color_override("font_color", Color("ecf3ec"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", 16)
	label.z_index = 5
	add_child(label)

func _is_ui_focused() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused != null and (focused is TextEdit or focused is LineEdit)

func _physics_process(_delta: float) -> void:
	if input_blocked or _is_ui_focused():
		velocity = Vector2.ZERO
		move_and_slide()
		AudioManager.stop_footstep()
		return
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input * SPEED
	move_and_slide()
	if input != Vector2.ZERO:
		_facing = input.normalized()
		AudioManager.start_footstep()
	else:
		AudioManager.stop_footstep()

func _unhandled_input(event: InputEvent) -> void:
	if input_blocked or _is_ui_focused():
		return
	if event.is_action_pressed("interact"):
		AudioManager.play_ui_click()
		interact_pressed.emit()
	if event.is_action_pressed("simulate"):
		AudioManager.play_ui_click()
		emit_signal("simulate_requested")
	if event.is_action_pressed("open_book"):
		AudioManager.play_ui_click()
		emit_signal("book_requested")

func get_facing_direction() -> Vector2:
	return _facing

# Used by NPCs to check proximity.
func is_near(target_pos: Vector2) -> bool:
	return global_position.distance_to(target_pos) <= INTERACT_RANGE
