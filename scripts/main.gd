# main.gd — Orchestrates the scene: builds the town of Bramble Hollow,
# wires Ciel + NPCs + UI, registers the story/dialogue/paths, and
# triggers an ending resolved from hidden Path affinity + world state.
extends Node2D

var player: CharacterBody2D
var npcs: Array[Node] = []

var hud: CanvasLayer
var dialogue_box: CanvasLayer
var simulation_overlay: CanvasLayer
var book_ui: CanvasLayer
var ending_screen: CanvasLayer

var _is_dialogue_active := false

func _ready() -> void:
	_build_world()
	_build_ui()
	_register_story_data()
	_connect_signals()
	player.global_position = Vector2(450, 350)

# --- World (Bramble Hollow) ---------------------------------------------

func _build_world() -> void:
	var view_size: Vector2 = get_viewport_rect().size

	# Grass floor: seamless 33x33 pixel tile (from the Seamless Pixel Grass
	# Tiles pack), repeated and scaled 3x. Oversized so it fills the screen
	# at any window size / aspect ratio.
	const GRASS_PATH := "res://assets/tiles/grass_pixel.png"
	const GRASS_SCALE := 3.0
	const GRASS_OVERSCAN := 1200.0
	if ResourceLoader.exists(GRASS_PATH):
		var grass := Sprite2D.new()
		grass.texture = load(GRASS_PATH)
		grass.centered = false
		grass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		grass.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		grass.region_enabled = true
		grass.region_rect = Rect2(Vector2.ZERO, (view_size + Vector2.ONE * GRASS_OVERSCAN * 2.0) / GRASS_SCALE)
		grass.scale = Vector2.ONE * GRASS_SCALE
		grass.position = -Vector2.ONE * GRASS_OVERSCAN
		grass.z_index = -10
		add_child(grass)
	else:
		var fb := ColorRect.new()
		fb.color = Color(0.21, 0.55, 0.39)
		fb.position = -Vector2.ONE * 1200.0
		fb.size = view_size + Vector2.ONE * 2400.0
		fb.z_index = -10
		add_child(fb)

	# Buildings — pixel-art PNGs at 3x (matching the world's pixel grid).
	_make_building("res://assets/sprites/house.png", Vector2(20, 100), "House", 3.0)
	_make_building("res://assets/sprites/chapel.png", Vector2(960, 20), "Chapel", 3.0)
	_make_building("res://assets/sprites/market.png", Vector2(440, 540), "Market", 3.0)

	# Roads — dirt path tiles connecting buildings (at 3x, each tile = 24×18).
	_place_road_strip(Vector2(160, 160), 18, true)   # House -> east
	_place_road_strip(Vector2(160, 160), 10, false)   # House -> south fork
	_place_road_strip(Vector2(590, 160), 12, false)   # North road -> down to market
	_place_road_strip(Vector2(400, 160), 18, true)    # East-west connector to chapel
	_place_road_strip(Vector2(360, 555), 4, true)     # Road to market entrance
	_place_road_strip(Vector2(680, 555), 10, true)    # Market -> east

	# Trees — scattered around the map for decoration.
	var tree_positions := [
		Vector2(300, 80), Vector2(360, 60), Vector2(420, 90),
		Vector2(800, 80), Vector2(860, 100), Vector2(900, 60),
		Vector2(50, 280), Vector2(10, 340),
		Vector2(700, 480), Vector2(750, 500), Vector2(680, 510),
		Vector2(1050, 200), Vector2(1080, 260), Vector2(1100, 180),
		Vector2(300, 460), Vector2(340, 490),
		Vector2(550, 300), Vector2(610, 280),
		Vector2(180, 480), Vector2(220, 510),
		Vector2(850, 350), Vector2(880, 380),
	]
	for tp in tree_positions:
		_place_tree(tp)

	# Player (Ciel).
	player = CharacterBody2D.new()
	player.set_script(load("res://scripts/world/player.gd"))
	player.add_to_group("player")
	player.name = "Ciel"
	add_child(player)

	# NPCs with their pixel-art sprites — well spread across the map.
	npcs.append(_make_npc("Mira", "mira_intro", "res://assets/sprites/mira.png", Vector2(760, 345)))
	npcs.append(_make_npc("Aldric", "aldric_intro", "res://assets/sprites/aldric.png", Vector2(215, 375)))
	npcs.append(_make_npc("Wren", "wren_intro", "res://assets/sprites/wren.png", Vector2(990, 420)))
	# The Witch's Study: rest point + climax trigger (small desk prop).
	npcs.append(_make_npc("Study", "study_main", "res://assets/sprites/study.png", Vector2(125, 545), 0.75, -36.0, -88.0))

func _make_npc(name: String, dlg_id: String, sprite: String, pos: Vector2, scale: float = 3.0, yoff: float = -33.0, labely: float = -86.0) -> Area2D:
	var npc := Area2D.new()
	npc.set_script(load("res://scripts/world/npc.gd"))
	npc.npc_name = name
	npc.dialogue_id = dlg_id
	npc.sprite_path = sprite
	npc.sprite_scale = scale
	npc.sprite_y_offset = yoff
	npc.label_y_offset = labely
	npc.name = name
	npc.global_position = pos
	add_child(npc)
	return npc

func _make_building(sprite_path: String, pos: Vector2, label_text: String, bscale: float = 3.0) -> void:
	if ResourceLoader.exists(sprite_path):
		var tex: Texture2D = load(sprite_path)
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		spr.centered = false
		spr.scale = Vector2(bscale, bscale)
		spr.position = pos
		spr.z_index = -1
		add_child(spr)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.position = Vector2(pos.x + 4, pos.y - 20)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color("ecf3ec"))
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	add_child(lbl)

func _place_tree(pos: Vector2) -> void:
	const TREE_PATH := "res://assets/sprites/tree.png"
	if not ResourceLoader.exists(TREE_PATH):
		return
	var spr := Sprite2D.new()
	spr.texture = load(TREE_PATH)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	spr.centered = false
	spr.scale = Vector2(3.0, 3.0)
	spr.position = pos
	spr.z_index = -2
	add_child(spr)

func _place_road_strip(start: Vector2, count: int, horizontal: bool) -> void:
	const ROAD_PATH := "res://assets/sprites/road_h.png"
	if not ResourceLoader.exists(ROAD_PATH):
		return
	var tex: Texture2D = load(ROAD_PATH)
	var tw := tex.get_width() * 3.0
	var th := tex.get_height() * 3.0
	for i in count:
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		spr.centered = false
		spr.scale = Vector2(3.0, 3.0)
		if horizontal:
			spr.position = start + Vector2(tw * i, 0)
		else:
			spr.rotation = PI / 2.0
			spr.position = start + Vector2(tw, th * i)
		spr.z_index = -8
		add_child(spr)

# --- UI -------------------------------------------------------------------

func _build_ui() -> void:
	hud = CanvasLayer.new()
	hud.set_script(load("res://scripts/ui/hud.gd"))
	hud.name = "HUD"
	add_child(hud)

	dialogue_box = CanvasLayer.new()
	dialogue_box.set_script(load("res://scripts/ui/dialogue_box.gd"))
	dialogue_box.name = "DialogueBox"
	add_child(dialogue_box)

	simulation_overlay = CanvasLayer.new()
	simulation_overlay.set_script(load("res://scripts/ui/simulation_overlay.gd"))
	simulation_overlay.name = "SimulationOverlay"
	add_child(simulation_overlay)

	book_ui = CanvasLayer.new()
	book_ui.set_script(load("res://scripts/ui/book_ui.gd"))
	book_ui.name = "BookUI"
	add_child(book_ui)

	ending_screen = CanvasLayer.new()
	ending_screen.set_script(load("res://scripts/ui/ending_screen.gd"))
	ending_screen.name = "EndingScreen"
	add_child(ending_screen)

# --- Story data: intentions, signposts, deductions, dialogue -------------

func _register_story_data() -> void:
	# --- Intentions & signposts (per-NPC convergence) ---
	GameState.register_intention("mira_stay", "Mira", "stays in town", 60, -60)
	GameState.register_intention("aldric_checked", "Aldric", "is reined in", 60, -60)
	GameState.register_intention("wren_heeded", "Wren", "is heeded", 60, -60)
	hud.set_intention("Steer Bramble Hollow's fate")

	# Signposts: action -> convergence delta.
	DialogueManager.register_signpost("sp_mira_help", "mira_stay", 40)
	DialogueManager.register_signpost("sp_mira_dismiss", "mira_stay", -30)
	DialogueManager.register_signpost("sp_aldric_resist", "aldric_checked", 40)
	DialogueManager.register_signpost("sp_aldric_join", "aldric_checked", -40)
	DialogueManager.register_signpost("sp_wren_help", "wren_heeded", 40)
	DialogueManager.register_signpost("sp_wren_dismiss", "wren_heeded", -30)

	# Deductions revealed through note-taking in the Witch Manual.
	BookManager.register_deduction("Mira", "sp_mira_help")
	BookManager.register_deduction("Aldric", "sp_aldric_resist")
	BookManager.register_deduction("Wren", "sp_wren_help")

	# =========================================================================
	# PAST ECHO dialogues — observed only, no effect on ending.
	# Ciel witnesses a memory. Characters speak from the past tense.
	# =========================================================================

	# Past Echo: Mira
	DialogueManager.register_dialogue("mira_past_echo", [
		{
			"id": "pe_m1", "speaker": "Echo — Young Mira",
			"text": "[A memory surfaces: Mira and Ciel, sixteen, laughing by the fountain. The water is clear then.]\n\n\"You'll never leave, will you, Ciel? Promise me we'll always be here.\"",
			"next": "pe_m2",
		},
		{
			"id": "pe_m2", "speaker": "Echo — Young Ciel",
			"text": "\"As long as the fountain runs, I'll stay.\"",
			"next": "pe_m3",
		},
		{
			"id": "pe_m3", "speaker": "Ciel",
			"text": "[The memory blurs. You see Mira three weeks ago — alone at the fountain, the water stagnant. She cradles her mother's locket and weeps quietly.]\n\n[Observation only. Nothing here can be changed from the past.]",
			"next": [
				{ "text": "\"She was already grieving long before I returned.\"", "next": "pe_m4" },
				{ "text": "\"The locket. That's what she lost.\"", "next": "pe_m4" },
				{ "text": "\"I should have come home sooner.\"", "next": "pe_m4" },
			],
		},
		{
			"id": "pe_m4", "speaker": "Ciel",
			"text": "[The vision fades. You carry the memory back to the present. The Witch Manual records what you witnessed.]",
			"next": "",
		},
	])

	# Past Echo: Aldric
	DialogueManager.register_dialogue("aldric_past_echo", [
		{
			"id": "pe_a1", "speaker": "Echo — Brother Aldric",
			"text": "[You see Aldric two years ago — a wandering preacher turned away from every inn in the valley. He sleeps in the chapel doorway, rain-soaked.]\n\n\"They will all see, in time. Every closed door is a gate the Eye will open.\"",
			"next": "pe_a2",
		},
		{
			"id": "pe_a2", "speaker": "Echo — Aldric (a year later)",
			"text": "[Now he stands before thirty followers in the chapel. The same man, but his eyes have changed — something hollow has replaced the hunger.]\n\n\"The Eye does not ask. It sees. And what it sees, it keeps.\"",
			"next": "pe_a3",
		},
		{
			"id": "pe_a3", "speaker": "Ciel",
			"text": "[The Veiled Eye didn't corrupt him. He chose this. The faith grew into something he could no longer control — or perhaps no longer wanted to.]\n\n[Observation only. Nothing here can be changed from the past.]",
			"next": [
				{ "text": "\"He was a lost man once. Part of him still is.\"", "next": "pe_a4" },
				{ "text": "\"He built this. He wanted power, not salvation.\"", "next": "pe_a4" },
				{ "text": "\"The cult is real to him. That makes it more dangerous.\"", "next": "pe_a4" },
			],
		},
		{
			"id": "pe_a4", "speaker": "Ciel",
			"text": "[The vision fades. The Witch Manual records what you witnessed.]",
			"next": "",
		},
	])

	# Past Echo: Wren
	DialogueManager.register_dialogue("wren_past_echo", [
		{
			"id": "pe_w1", "speaker": "Echo — Elder Wren",
			"text": "[A decade ago. Wren leads the Harvest Rite — the whole town is there. Aldric is not yet a name anyone knows.]\n\n\"The land gives what it is given. We tend it. We remember. That is enough.\"",
			"next": "pe_w2",
		},
		{
			"id": "pe_w2", "speaker": "Echo — Wren (last year)",
			"text": "[The Rite is thin now. Half the attendees wear the Eye's symbol beneath their cloaks. Wren sees them. She says nothing.]\n\n\"The old ways do not need defending. They need living.\"",
			"next": "pe_w3",
		},
		{
			"id": "pe_w3", "speaker": "Ciel",
			"text": "[She knew. She's known for months. She chose patience over confrontation and the cult grew in the silence.]\n\n[Observation only. Nothing here can be changed from the past.]",
			"next": [
				{ "text": "\"Her patience became permission.\"", "next": "pe_w4" },
				{ "text": "\"She still believes the old ways will outlast the Eye.\"", "next": "pe_w4" },
				{ "text": "\"She's afraid. And she's hiding it.\"", "next": "pe_w4" },
			],
		},
		{
			"id": "pe_w4", "speaker": "Ciel",
			"text": "[The vision fades. The Witch Manual records what you witnessed.]",
			"next": "",
		},
	])

	# =========================================================================
	# FUTURE GLIMPSE dialogues — probable, not certain. No effect on ending.
	# =========================================================================

	DialogueManager.register_dialogue("mira_future_glimpse", [
		{
			"id": "fg_m1", "speaker": "Glimpse — Possible Mira",
			"text": "[A thread of probability: Mira at the city gates, three days from now. Her pack is light. Her face is set.]\n\n\"I told myself I'd look back. I don't.\"",
			"next": "fg_m2",
		},
		{
			"id": "fg_m2", "speaker": "Glimpse — Another thread",
			"text": "[A second thread: Mira still in Bramble Hollow, sitting by the dry fountain. She holds the locket — but now she looks like she's decided something.]\n\n\"If Ciel stays... maybe I can too.\"",
			"next": "fg_m3",
		},
		{
			"id": "fg_m3", "speaker": "Ciel",
			"text": "[Both futures are possible. The thread between them is thin — and it runs through you.]\n\n[Observation only. What you do in the present decides which future holds.]",
			"next": [
				{ "text": "\"She could still choose either path.\"", "next": "fg_m4" },
				{ "text": "\"She's waiting to see what I do.\"", "next": "fg_m4" },
				{ "text": "\"The locket matters more than I realized.\"", "next": "fg_m4" },
			],
		},
		{
			"id": "fg_m4", "speaker": "Ciel",
			"text": "[The glimpse dissolves. The Witch Manual records what you witnessed — marked as uncertain.]",
			"next": "",
		},
	])

	DialogueManager.register_dialogue("aldric_future_glimpse", [
		{
			"id": "fg_a1", "speaker": "Glimpse — Possible Aldric",
			"text": "[A thread of probability: Aldric standing in the town square at dusk, the Eye's banner raised over every doorway. He looks tired — not triumphant.]\n\n\"This is what I asked for. I did not understand what I was asking.\"",
			"next": "fg_a2",
		},
		{
			"id": "fg_a2", "speaker": "Glimpse — Another thread",
			"text": "[A second thread: Aldric alone in the chapel, the banner folded, the pews empty. Something — perhaps a word, perhaps a moment — broke the pattern.]\n\n\"The Eye... does not see me anymore. And I find I am relieved.\"",
			"next": "fg_a3",
		},
		{
			"id": "fg_a3", "speaker": "Ciel",
			"text": "[There is something in him that could be reached. Whether you reach it or ignore it will shape which future takes hold.]\n\n[Observation only. What you do in the present decides which future holds.]",
			"next": [
				{ "text": "\"He regrets what he's building. He just can't stop it alone.\"", "next": "fg_a4" },
				{ "text": "\"Confronting him might crack the cult faster than undermining it.\"", "next": "fg_a4" },
				{ "text": "\"Either way, he ends up alone. I wonder if that's what he fears most.\"", "next": "fg_a4" },
			],
		},
		{
			"id": "fg_a4", "speaker": "Ciel",
			"text": "[The glimpse dissolves. The Witch Manual records what you witnessed — marked as uncertain.]",
			"next": "",
		},
	])

	DialogueManager.register_dialogue("wren_future_glimpse", [
		{
			"id": "fg_w1", "speaker": "Glimpse — Possible Wren",
			"text": "[A thread of probability: Wren leading the Harvest Rite alone. The town square is half-empty — but the half that remains is there by choice.]\n\n\"A smaller flame, perhaps. But it is mine.\"",
			"next": "fg_w2",
		},
		{
			"id": "fg_w2", "speaker": "Glimpse — Another thread",
			"text": "[A second thread: Wren's cottage is locked. Someone has nailed the Eye's symbol to the door. She is not seen in public again.]\n\n[The thread goes dark here.]",
			"next": "fg_w3",
		},
		{
			"id": "fg_w3", "speaker": "Ciel",
			"text": "[One future Wren endures. In another, she is silenced. The difference lies in how much power Aldric accumulates in the days ahead.]\n\n[Observation only. What you do in the present decides which future holds.]",
			"next": [
				{ "text": "\"I need to rein Aldric in before this goes further.\"", "next": "fg_w4" },
				{ "text": "\"Wren is tougher than she looks. I'll trust her.\"", "next": "fg_w4" },
				{ "text": "\"The cult's power isn't inevitable. But it will be, if I do nothing.\"", "next": "fg_w4" },
			],
		},
		{
			"id": "fg_w4", "speaker": "Ciel",
			"text": "[The glimpse dissolves. The Witch Manual records what you witnessed — marked as uncertain.]",
			"next": "",
		},
	])

	# =========================================================================
	# REWEAVE dialogues — changes world flags, unlocks new present options.
	# =========================================================================

	DialogueManager.register_dialogue("mira_reweave", [
		{
			"id": "rw_m1", "speaker": "Ciel",
			"text": "[You reach back through the threads. The night Mira dropped her locket — you redirect it. It lands in a patch of moss by the fountain step rather than the drain.]\n\n[The timeline shudders. A new branch forms.]",
			"next": "rw_m2",
		},
		{
			"id": "rw_m2", "speaker": "Echo — Mira (reweaved morning)",
			"text": "\"Oh — it was here all along. Under my nose.\"\n\n[She holds the locket to her chest. Something that was clenched in her loosens.]",
			"next": "rw_m3",
		},
		{
			"id": "rw_m3", "speaker": "Ciel",
			"text": "[The thread is changed. When you speak to Mira now, she will carry this small mercy with her — and it may change what she is willing to hear.]\n\n[Reweave complete. A new conversation option is now available with Mira in the present.]",
			"next": "",
			"flag_set": { "mira_locket_returned": true },
		},
	])

	DialogueManager.register_dialogue("aldric_reweave", [
		{
			"id": "rw_a1", "speaker": "Ciel",
			"text": "[You reach back through the threads. Last month's town council — Aldric presented falsified harvest records to stoke fear. You thread a copy of the original records into Elder Wren's memory.]\n\n[The timeline shudders. A new branch forms.]",
			"next": "rw_a2",
		},
		{
			"id": "rw_a2", "speaker": "Echo — Wren (reweaved morning)",
			"text": "\"...He changed the numbers. I have the original ledger.\" [She folds the papers carefully.] \"This changes things.\"",
			"next": "rw_a3",
		},
		{
			"id": "rw_a3", "speaker": "Ciel",
			"text": "[The thread is changed. When you confront Aldric now, he will know something has shifted. This opens a harder, more honest confrontation.]\n\n[Reweave complete. A new conversation option is now available with Aldric in the present.]",
			"next": "",
			"flag_set": { "aldric_exposed": true },
		},
	])

	DialogueManager.register_dialogue("wren_reweave", [
		{
			"id": "rw_w1", "speaker": "Ciel",
			"text": "[You reach back through the threads. Two months ago — the moment the spring silted up. A mudslide after the drought. You thread the rainfall one day earlier. The silt never accumulates.]\n\n[The timeline shudders. A new branch forms.]",
			"next": "rw_w2",
		},
		{
			"id": "rw_w2", "speaker": "Echo — The fountain (reweaved dawn)",
			"text": "[The water rises in the fountain. Children run to it. Someone hangs a garland on the edge.]\n\n\"The old spring is back,\" a voice says from a window. \"Maybe things aren't so bad after all.\"",
			"next": "rw_w3",
		},
		{
			"id": "rw_w3", "speaker": "Ciel",
			"text": "[The thread is changed. The running fountain is a symbol — Wren will feel it, and so will the town. When you speak to her, she will offer something she was holding back.]\n\n[Reweave complete. A new conversation option is now available with Wren in the present.]",
			"next": "",
			"flag_set": { "spring_restored": true },
		},
	])

	# =========================================================================
	# PRESENT dialogues (Mira, Aldric, Wren, Study) — ONLY these affect ending.
	# =========================================================================

	DialogueManager.register_dialogue("mira_intro", [
		{
			"id": "m1", "speaker": "Mira",
			"text": "Ciel... I'm leaving Bramble Hollow. The cult grows, the land sickens, and there's nothing left for me here.",
			"next": "m2",
		},
		{
			"id": "m2", "speaker": "Ciel",
			"text": "What do you want me to do?",
			"next": [
				{
					"text": "Stay. I'll help you find what you lost and heal this town.",
					"next": "m3", "signpost_id": "sp_mira_help",
					"path_deltas": { "abundance": 15 },
				},
				{
					"text": "Go. The world is ending anyway — why cling to it?",
					"next": "m4", "signpost_id": "sp_mira_dismiss",
					"path_deltas": { "destruction": 15 },
				},
				{
					"text": "The Veiled Eye might give you purpose. Join them with me.",
					"next": "m5",
					"path_deltas": { "devotion": 15 },
				},
			],
		},
		{
			"id": "m3", "speaker": "Mira",
			"text": "You always did see the good in things. I'll stay — but you have to mean it, Ciel.",
			"next": "",
		},
		{
			"id": "m4", "speaker": "Mira",
			"text": "...Maybe you're right. I'll go before the dark gets here.",
			"next": "",
		},
		{
			"id": "m5", "speaker": "Mira",
			"text": "Brother Aldric has been kind to me. I'll think about it.",
			"next": "",
		},
	])

	# --- Aldric's dialogue (cult leader) ---
	DialogueManager.register_dialogue("aldric_intro", [
		{
			"id": "a1", "speaker": "Brother Aldric",
			"text": "Ciel. The Veiled Eye sees what's coming. Only through surrender will the world be spared.",
			"next": "a2",
		},
		{
			"id": "a2", "speaker": "Ciel",
			"text": "And if I don't surrender?",
			"next": [
				{
					"text": "Your cult divides us. There's a gentler way through this.",
					"next": "a3", "signpost_id": "sp_aldric_resist",
					"path_deltas": { "abundance": 15 },
				},
				{
					"text": "Burn it all down then. Let the old world end in fire.",
					"next": "a4",
					"path_deltas": { "destruction": 10 },
				},
				{
					"text": "I'll open my eyes to the Veiled Eye. Show me the way.",
					"next": "a5", "signpost_id": "sp_aldric_join",
					"path_deltas": { "devotion": 20 },
				},
			],
		},
		{
			"id": "a3", "speaker": "Brother Aldric",
			"text": "Soft words won't stop what's coming, witch. But I'll remember your kindness.",
			"next": "",
		},
		{
			"id": "a4", "speaker": "Brother Aldric",
			"text": "A kindred spirit of ruin. The fire purifies all it touches.",
			"next": "",
		},
		{
			"id": "a5", "speaker": "Brother Aldric",
			"text": "Excellent. Kneel, child, and let the Eye look through you.",
			"next": "",
		},
	])

	# --- Wren's dialogue (town elder) ---
	DialogueManager.register_dialogue("wren_intro", [
		{
			"id": "w1", "speaker": "Elder Wren",
			"text": "Ciel... the old ways fade. Aldric's followers grow bolder. Can you hold the town together?",
			"next": "w2",
		},
		{
			"id": "w2", "speaker": "Ciel",
			"text": "What would you have me do?",
			"next": [
				{
					"text": "I'll stand with you. We'll heal what's broken.",
					"next": "w3", "signpost_id": "sp_wren_help",
					"path_deltas": { "abundance": 20 },
				},
				{
					"text": "The old ways are dead. Let the town fall and start anew.",
					"next": "w4", "signpost_id": "sp_wren_dismiss",
					"path_deltas": { "destruction": 15 },
				},
				{
					"text": "Perhaps the new faith is what this town needs now.",
					"next": "w5",
					"path_deltas": { "devotion": 10 },
				},
			],
		},
		{
			"id": "w3", "speaker": "Elder Wren",
			"text": "Good. Together we may yet see another spring.",
			"next": "",
		},
		{
			"id": "w4", "speaker": "Elder Wren",
			"text": "...So be it. I'll tend what little remains alone.",
			"next": "",
		},
		{
			"id": "w5", "speaker": "Elder Wren",
			"text": "I hope you know what you're trading for that comfort, child.",
			"next": "",
		},
	])

	# --- The Study: rest + decide the world's fate (climax) ---
	DialogueManager.register_dialogue("study_main", [
		{
			"id": "s1", "speaker": "The Witch's Study",
			"text": "Your old desk waits. The threads of Bramble Hollow hum in your grimoire.",
			"next": [
				{
					"text": "Rest here (restore Aether to full).",
					"next": "s_rest", "flag_set": { "just_rested": true },
				},
				{
					"text": "Commit the threads — decide the world's fate.",
					"next": "s_fate", "flag_set": { "trigger_ending": true },
				},
				{
					"text": "Leave.",
					"next": "",
				},
			],
		},
		{
			"id": "s_rest", "speaker": "Ciel",
			"text": "I close my eyes. The threads settle. Aether returns.",
			"next": "",
		},
		{
			"id": "s_fate", "speaker": "Ciel",
			"text": "I bind the threads I have woven. Whatever comes next, I chose it.",
			"next": "",
		},
	])

# --- Signal wiring --------------------------------------------------------

func _connect_signals() -> void:
	player.interact_pressed.connect(_on_interact)
	player.connect("simulate_requested", _on_simulate_requested)
	player.connect("book_requested", _on_book_requested)

	for npc in npcs:
		npc.interacted.connect(_on_npc_interacted)

	DialogueManager.dialogue_started.connect(func():
		_is_dialogue_active = true
		if not simulation_overlay.is_sim_active():
			player.input_blocked = true)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	dialogue_box.choice_selected.connect(func(idx): DialogueManager.choose(idx))

	simulation_overlay.closed.connect(func(): player.input_blocked = false)
	book_ui.closed.connect(func(): player.input_blocked = false)

	# HUD book icon opens the Witch Manual menu.
	hud.book_icon_pressed.connect(_on_book_requested)

# --- Interaction ----------------------------------------------------------

func _on_interact() -> void:
	if _is_dialogue_active:
		return
	var nearest: Node = null
	var best_dist: float = 60.0
	for npc in npcs:
		var d := player.global_position.distance_to(npc.global_position)
		if d <= best_dist:
			best_dist = d
			nearest = npc
	if nearest:
		nearest.interacted.emit(nearest)

func _on_npc_interacted(npc: Node) -> void:
	var npc_name: String = String(npc.get("npc_name"))
	var sim_type: String = simulation_overlay.current_sim_type

	if sim_type != "":
		# Simulation is active — route to the appropriate sim dialogue.
		var sim_dlg_id := ""
		match sim_type:
			"echo":
				match npc_name:
					"Mira":   sim_dlg_id = "mira_past_echo"
					"Aldric": sim_dlg_id = "aldric_past_echo"
					"Wren":   sim_dlg_id = "wren_past_echo"
			"glimpse":
				match npc_name:
					"Mira":   sim_dlg_id = "mira_future_glimpse"
					"Aldric": sim_dlg_id = "aldric_future_glimpse"
					"Wren":   sim_dlg_id = "wren_future_glimpse"
			"reweave":
				match npc_name:
					"Mira":   sim_dlg_id = "mira_reweave"
					"Aldric": sim_dlg_id = "aldric_reweave"
					"Wren":   sim_dlg_id = "wren_reweave"
		if sim_dlg_id != "":
			# Echo and glimpse are read-only; reweave applies its flag_set.
			DialogueManager.sim_mode = (sim_type != "reweave")
			DialogueManager.start_dialogue(sim_dlg_id)
			return
		# Study or unrecognised NPC during sim — fall through to normal dialogue.

	# Present (non-sim) dialogue — this is what affects the ending.
	var dlg_id: String = String(npc.get("dialogue_id"))
	DialogueManager.sim_mode = false
	DialogueManager.start_dialogue(dlg_id)

func _on_dialogue_ended() -> void:
	_is_dialogue_active = false
	player.input_blocked = false
	if GameState.get_flag("just_rested", false):
		GameState.set_flag("just_rested", false)
		AetherManager.rest()
	if GameState.get_flag("trigger_ending", false):
		GameState.set_flag("trigger_ending", false)
		player.input_blocked = true
		ending_screen.show_ending()

func _on_simulate_requested() -> void:
	if _is_dialogue_active:
		return
	player.input_blocked = true
	simulation_overlay.open()

func _on_book_requested() -> void:
	if _is_dialogue_active:
		return
	player.input_blocked = true
	book_ui.open()
