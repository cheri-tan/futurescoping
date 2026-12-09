# npc.gd — An interactable NPC with a full-resolution pixel-art sprite.
extends Area2D

class_name NPC

signal interacted(npc: NPC)

@export var npc_name: String = "NPC"
@export var dialogue_id: String = ""
@export var sprite_path: String = ""
# Standardized pixel-art sprite: 22px-tall art grid shared by every character,
# displayed at an integer 3x so each art pixel matches the world's 3px grid.
# Feet are anchored to the node origin.
@export var sprite_scale: float = 3.0
@export var sprite_y_offset: float = -33.0   # -(22 / 2) * 3
@export var label_y_offset: float = -86.0

var _body: ColorRect
var _prompt_label: Label

func _ready() -> void:
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		var tex: Texture2D = load(sprite_path)
		var tw := float(tex.get_width())
		var th := float(tex.get_height())

		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		sprite.centered = true
		sprite.scale = Vector2(sprite_scale, sprite_scale)
		sprite.position = Vector2(0, sprite_y_offset)
		sprite.z_index = 1
		add_child(sprite)

		# Ground shadow, sized to the sprite footprint.
		var shadow := ColorRect.new()
		shadow.color = Color(0, 0, 0, 0.28)
		shadow.size = Vector2(tw * sprite_scale * 0.6, 5.0)
		shadow.position = -shadow.size / 2.0
		shadow.z_index = 0
		add_child(shadow)
	else:
		_body = ColorRect.new()
		_body.size = Vector2(24, 32)
		_body.color = Color(0.4, 0.7, 0.9)
		_body.position = -_body.size / 2
		add_child(_body)

	var label := Label.new()
	label.text = npc_name
	label.position = Vector2(-28, label_y_offset)
	label.add_theme_color_override("font_color", Color("ecf3ec"))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.add_theme_font_size_override("font_size", 16)
	label.z_index = 5
	add_child(label)

	_prompt_label = Label.new()
	_prompt_label.text = "[F] Talk"
	_prompt_label.position = Vector2(-32, label_y_offset - 22)
	_prompt_label.visible = false
	_prompt_label.add_theme_color_override("font_color", Color("b3cd44"))
	_prompt_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	_prompt_label.add_theme_constant_override("shadow_offset_y", 2)
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.z_index = 5
	add_child(_prompt_label)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.is_inside_tree():
		_prompt_label.visible = player.is_near(global_position)
	else:
		_prompt_label.visible = false
