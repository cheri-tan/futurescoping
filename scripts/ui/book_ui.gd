# book_ui.gd — The Witch Manual menu: a leather-bound book with tabbed pages.
# Tabs: Manual (clue entries), Status (Ciel's stats), Notes (free text),
#        Relationships (NPC rapport).
extends CanvasLayer

signal closed()

# Book palette.
const C_LEATHER := Color("3b2517")
const C_LEATHER_EDGE := Color("5a3a22")
const C_PARCHMENT := Color("f0e6d2")
const C_PARCH_SHADOW := Color("d9ccb4")
const C_INK := Color("1a120b")
const C_INK_FADED := Color("6b5c4a")
const C_ACCENT := Color("8b2500")
const C_GOLD := Color("c8a832")

var _book: Panel
var _tab_container: Control
var _pages: Array[Control] = []
var _tab_buttons: Array[Button] = []
var _current_tab := 0
const TAB_NAMES := ["Manual", "Status", "Notes", "Relations"]

# Manual page widgets.
var _entry_list: ItemList
var _detail_title: Label
var _detail_clue: Label
var _detail_meta: Label
var _selected_entry_id: String = ""
var _timeline_label: Label
var _deductions_label: Label
const TAGS := ["Person", "Place", "Event", "Timeline"]
var _tag_buttons: Dictionary = {}

# Status page widgets.
var _status_label: Label

# Notes page widgets.
var _free_notes: TextEdit

# Relationships page widgets.
var _rel_container: VBoxContainer

var _hud_script: GDScript

func _ready() -> void:
	layer = 40
	visible = false
	_build_ui()
	BookManager.entry_added.connect(_refresh_manual_list)
	BookManager.entry_updated.connect(_on_entry_updated)

func _ink_label(text: String, size := 14, color: Color = C_INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	return l

static func _parchment_box(fill: Color = C_PARCHMENT, border: Color = C_LEATHER_EDGE, bw := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _build_ui() -> void:
	_hud_script = load("res://scripts/ui/hud.gd")
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	var book_w := 860
	var book_h := 540

	# Book cover.
	_book = Panel.new()
	_book.custom_minimum_size = Vector2(book_w, book_h)
	_book.position = Vector2((screen_size.x - book_w) / 2, (screen_size.y - book_h) / 2)
	_book.clip_contents = true
	var book_style := StyleBoxFlat.new()
	book_style.bg_color = C_LEATHER
	book_style.border_color = C_GOLD
	book_style.set_border_width_all(4)
	book_style.set_corner_radius_all(0)
	book_style.anti_aliasing = false
	book_style.shadow_color = Color(0, 0, 0, 0.5)
	book_style.shadow_offset = Vector2(6, 6)
	book_style.shadow_size = 0
	_book.add_theme_stylebox_override("panel", book_style)
	add_child(_book)

	# Book title.
	var title := _ink_label("~ The Witch Manual ~", 18, C_GOLD)
	title.position = Vector2(book_w / 2 - 100, 6)
	_book.add_child(title)

	# Tab bar.
	_tab_container = Control.new()
	_tab_container.position = Vector2(10, 30)
	_book.add_child(_tab_container)

	for i in TAB_NAMES.size():
		var btn := Button.new()
		btn.text = TAB_NAMES[i]
		btn.custom_minimum_size = Vector2(100, 28)
		btn.position = Vector2(i * 108, 0)
		btn.add_theme_font_size_override("font_size", 13)
		var idx := i
		btn.pressed.connect(func(): AudioManager.play_ui_click(); _switch_tab(idx))
		_tab_container.add_child(btn)
		_tab_buttons.append(btn)

	# Page area (parchment).
	var page_y := 66
	var page_w := book_w - 20
	var page_h := book_h - page_y - 44

	# Create all 4 pages.
	for i in TAB_NAMES.size():
		var page := Panel.new()
		page.position = Vector2(10, page_y)
		page.custom_minimum_size = Vector2(page_w, page_h)
		page.add_theme_stylebox_override("panel", _parchment_box())
		page.visible = (i == 0)
		_book.add_child(page)
		_pages.append(page)

	_build_manual_page(_pages[0], page_w, page_h)
	_build_status_page(_pages[1], page_w, page_h)
	_build_notes_page(_pages[2], page_w, page_h)
	_build_relationships_page(_pages[3], page_w, page_h)

	# Close button.
	var close_btn := Button.new()
	close_btn.text = "Close Book"
	close_btn.custom_minimum_size = Vector2(110, 28)
	close_btn.position = Vector2(book_w / 2 - 55, book_h - 38)
	close_btn.add_theme_stylebox_override("normal", _hud_script.pixel_box(C_LEATHER_EDGE, C_GOLD, 2, 4))
	close_btn.add_theme_stylebox_override("hover", _hud_script.pixel_box(C_LEATHER, C_GOLD, 2, 4))
	close_btn.add_theme_color_override("font_color", C_GOLD)
	close_btn.add_theme_font_size_override("font_size", 12)
	close_btn.pressed.connect(func(): AudioManager.play_ui_click(); _close())
	_book.add_child(close_btn)

	_update_tab_styles()

# --- Tab switching --------------------------------------------------------

func _switch_tab(idx: int) -> void:
	_current_tab = idx
	for i in _pages.size():
		_pages[i].visible = (i == idx)
	_update_tab_styles()
	if idx == 1:
		_refresh_status()
	elif idx == 3:
		_refresh_relationships()

func _update_tab_styles() -> void:
	for i in _tab_buttons.size():
		if i == _current_tab:
			_tab_buttons[i].add_theme_stylebox_override("normal", _parchment_box(C_PARCHMENT, C_GOLD))
			_tab_buttons[i].add_theme_color_override("font_color", C_INK)
		else:
			_tab_buttons[i].add_theme_stylebox_override("normal", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE))
			_tab_buttons[i].add_theme_color_override("font_color", C_INK_FADED)
		_tab_buttons[i].add_theme_stylebox_override("hover", _parchment_box(C_PARCHMENT, C_ACCENT))

# --- Page 1: Manual (clue entries from simulations) -----------------------

func _build_manual_page(page: Panel, pw: int, ph: int) -> void:
	var header := _ink_label("Recorded Visions", 16, C_ACCENT)
	header.position = Vector2(12, 8)
	page.add_child(header)

	var rule := ColorRect.new()
	rule.color = C_INK_FADED
	rule.position = Vector2(12, 30)
	rule.size = Vector2(pw - 44, 1)
	page.add_child(rule)

	# Left: entry list.
	_entry_list = ItemList.new()
	_entry_list.position = Vector2(12, 38)
	_entry_list.custom_minimum_size = Vector2(240, ph - 100)
	_entry_list.add_theme_stylebox_override("panel", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE))
	_entry_list.add_theme_color_override("font_color", C_INK)
	_entry_list.add_theme_font_size_override("font_size", 12)
	_entry_list.item_selected.connect(func(idx): AudioManager.play_ui_click(); _on_entry_selected(idx))
	page.add_child(_entry_list)

	# Right: detail.
	var rx := 268
	var rw := pw - rx - 24
	_detail_title = _ink_label("", 15, C_INK)
	_detail_title.position = Vector2(rx, 38)
	_detail_title.custom_minimum_size = Vector2(rw, 20)
	page.add_child(_detail_title)

	var clue_scroll := ScrollContainer.new()
	clue_scroll.position = Vector2(rx, 62)
	clue_scroll.custom_minimum_size = Vector2(rw, 80)
	clue_scroll.size = Vector2(rw, 80)
	clue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	page.add_child(clue_scroll)

	_detail_clue = _ink_label("", 13, C_INK_FADED)
	_detail_clue.custom_minimum_size = Vector2(rw - 10, 0)
	_detail_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue_scroll.add_child(_detail_clue)

	_detail_meta = _ink_label("", 11, C_INK_FADED)
	_detail_meta.position = Vector2(rx, 148)
	_detail_meta.custom_minimum_size = Vector2(rw, 18)
	page.add_child(_detail_meta)

	# Tags row (moved up — no notes section).
	var tag_y := 178
	var tag_lbl := _ink_label("Tags:", 12, C_INK_FADED)
	tag_lbl.position = Vector2(rx, tag_y)
	page.add_child(tag_lbl)
	for i in TAGS.size():
		var t: String = TAGS[i]
		var btn := Button.new()
		btn.text = t
		btn.custom_minimum_size = Vector2(68, 22)
		btn.position = Vector2(rx + 42 + i * 74, tag_y)
		btn.add_theme_font_size_override("font_size", 11)
		btn.add_theme_stylebox_override("normal", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE, 1))
		btn.add_theme_stylebox_override("hover", _parchment_box(C_PARCHMENT, C_ACCENT, 1))
		btn.add_theme_color_override("font_color", C_INK)
		btn.pressed.connect(func(): AudioManager.play_ui_click(); _toggle_tag(t))
		page.add_child(btn)
		_tag_buttons[t] = btn

	# Timelines row.
	_timeline_label = _ink_label("", 11, C_INK_FADED)
	_timeline_label.position = Vector2(12, ph - 54)
	_timeline_label.custom_minimum_size = Vector2(pw - 44, 20)
	_timeline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(_timeline_label)

	# Deductions.
	_deductions_label = _ink_label("", 11, C_INK_FADED)
	_deductions_label.position = Vector2(12, ph - 34)
	_deductions_label.custom_minimum_size = Vector2(pw - 44, 20)
	page.add_child(_deductions_label)

# --- Page 2: Character Status ---------------------------------------------

func _build_status_page(page: Panel, pw: int, ph: int) -> void:
	var header := _ink_label("Ciel — Status", 16, C_ACCENT)
	header.position = Vector2(12, 8)
	page.add_child(header)

	var rule := ColorRect.new()
	rule.color = C_INK_FADED
	rule.position = Vector2(12, 30)
	rule.size = Vector2(pw - 44, 1)
	page.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 38)
	scroll.custom_minimum_size = Vector2(pw - 44, ph - 60)
	scroll.size = Vector2(pw - 44, ph - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	page.add_child(scroll)

	_status_label = _ink_label("", 13, C_INK)
	_status_label.custom_minimum_size = Vector2(pw - 64, 0)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(_status_label)

func _refresh_status() -> void:
	var aether_text := "Aether: %d / %d" % [AetherManager.aether, AetherManager.aether_max]
	var threads_text := "Fateful Threads: %d / %d" % [AetherManager.threads, AetherManager.FATEFUL_THREAD_MAX]
	var blind_text := "Blind State: %s" % ("YES — cannot simulate" if AetherManager.is_blind else "No")
	var timeline_text := "Current Timeline: %s" % GameState.current_timeline_id
	var total_tl := "Total Timelines: %d" % GameState.timelines.size()

	# Intention outcomes.
	var intentions_text := "Intentions:\n"
	for id in GameState.intentions:
		var intent: Dictionary = GameState.intentions[id]
		var conv: int = int(GameState.convergence.get(id, 0))
		var outcome := GameState.get_intention_outcome(id)
		intentions_text += "  %s %s: %d (%s)\n" % [intent.subject, intent.target_state, conv, outcome]

	# Visions cast.
	var visions_text := "Visions Cast: %d" % BookManager.entries.size()

	_status_label.text = "%s\n%s\n%s\n\n%s\n%s\n\n%s\n%s" % [
		aether_text, threads_text, blind_text,
		timeline_text, total_tl,
		intentions_text, visions_text
	]

# --- Page 3: Notes (free-form player journal) -----------------------------

func _build_notes_page(page: Panel, pw: int, ph: int) -> void:
	var header := _ink_label("Personal Journal", 16, C_ACCENT)
	header.position = Vector2(12, 8)
	page.add_child(header)

	var rule := ColorRect.new()
	rule.color = C_INK_FADED
	rule.position = Vector2(12, 30)
	rule.size = Vector2(pw - 44, 1)
	page.add_child(rule)

	var hint := _ink_label("Write your thoughts, plans, and observations here...", 12, C_INK_FADED)
	hint.position = Vector2(12, 36)
	page.add_child(hint)

	_free_notes = TextEdit.new()
	_free_notes.position = Vector2(12, 56)
	_free_notes.custom_minimum_size = Vector2(pw - 44, ph - 80)
	_free_notes.add_theme_stylebox_override("normal", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE))
	_free_notes.add_theme_color_override("font_color", C_INK)
	_free_notes.add_theme_font_size_override("font_size", 13)
	_free_notes.placeholder_text = "Dear journal..."
	page.add_child(_free_notes)

# --- Page 4: Relationships ------------------------------------------------

func _build_relationships_page(page: Panel, pw: int, ph: int) -> void:
	var header := _ink_label("Relationships", 16, C_ACCENT)
	header.position = Vector2(12, 8)
	page.add_child(header)

	var rule := ColorRect.new()
	rule.color = C_INK_FADED
	rule.position = Vector2(12, 30)
	rule.size = Vector2(pw - 44, 1)
	page.add_child(rule)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 38)
	scroll.custom_minimum_size = Vector2(pw - 44, ph - 60)
	scroll.size = Vector2(pw - 44, ph - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	page.add_child(scroll)

	_rel_container = VBoxContainer.new()
	_rel_container.custom_minimum_size = Vector2(pw - 64, 0)
	_rel_container.add_theme_constant_override("separation", 12)
	scroll.add_child(_rel_container)

func _refresh_relationships() -> void:
	# Clear old entries.
	for child in _rel_container.get_children():
		child.queue_free()

	# NPC relationship cards.
	var npc_data := [
		{
			"name": "Mira",
			"role": "Childhood friend — herbalist",
			"intention_id": "mira_stay",
			"desc": "A gentle soul who fears the town is dying. She wants to leave but part of her hopes Ciel will give her a reason to stay.",
		},
		{
			"name": "Brother Aldric",
			"role": "Cult leader — The Veiled Eye",
			"intention_id": "aldric_checked",
			"desc": "Charismatic and dangerous. He preaches surrender to a higher power, but his faith may be a tool for control.",
		},
		{
			"name": "Elder Wren",
			"role": "Town elder — keeper of old ways",
			"intention_id": "wren_heeded",
			"desc": "Wise but weary. Wren has watched the town change and fears Aldric's influence. She needs an ally.",
		},
	]

	for npc in npc_data:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE))

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		card.add_child(vbox)

		var name_lbl := _ink_label(npc.name, 15, C_ACCENT)
		vbox.add_child(name_lbl)

		var role_lbl := _ink_label(npc.role, 12, C_INK_FADED)
		vbox.add_child(role_lbl)

		var desc_lbl := _ink_label(npc.desc, 12, C_INK)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.custom_minimum_size = Vector2(700, 0)
		vbox.add_child(desc_lbl)

		# Convergence / rapport bar.
		var intention_id: String = npc.intention_id
		var conv: int = int(GameState.convergence.get(intention_id, 0))
		var outcome := GameState.get_intention_outcome(intention_id)
		var rapport_text := "Rapport: %d  |  Outcome: %s" % [conv, outcome]
		var rapport_lbl := _ink_label(rapport_text, 12, C_INK_FADED)
		vbox.add_child(rapport_lbl)

		# Visual bar.
		var bar_bg := ColorRect.new()
		bar_bg.custom_minimum_size = Vector2(200, 10)
		bar_bg.color = Color(C_LEATHER_EDGE, 0.3)
		vbox.add_child(bar_bg)

		var bar_fill := ColorRect.new()
		var fill_ratio := clampf((conv + 100.0) / 200.0, 0.0, 1.0)
		bar_fill.custom_minimum_size = Vector2(200.0 * fill_ratio, 10)
		if conv >= 0:
			bar_fill.color = Color(0.3, 0.6, 0.3)
		else:
			bar_fill.color = Color(0.7, 0.3, 0.2)
		vbox.add_child(bar_fill)

		_rel_container.add_child(card)

# --- Open / Close ---------------------------------------------------------

func open() -> void:
	visible = true
	_current_tab = 0
	_switch_tab(0)
	_refresh_manual_list()
	_refresh_manual_timelines()
	_refresh_manual_deductions()

func _close() -> void:
	visible = false
	closed.emit()

# --- Manual page logic ----------------------------------------------------

func _refresh_manual_list() -> void:
	_entry_list.clear()
	for e in BookManager.entries:
		_entry_list.add_item("%s  [%s]" % [String(e.title), String(e.sim_type)])

func _on_entry_selected(idx: int) -> void:
	if idx < 0 or idx >= BookManager.entries.size():
		return
	var entry: Dictionary = BookManager.entries[idx]
	_selected_entry_id = String(entry.id)
	_detail_title.text = String(entry.title)
	_detail_clue.text = String(entry.clue_text)
	_detail_meta.text = "Subject: %s   |   Certainty: %s   |   Timeline: %s" % [
		String(entry.subject), String(entry.certainty), String(entry.timeline_id)
	]
	_refresh_tag_highlights(entry)

func _refresh_tag_highlights(entry: Dictionary) -> void:
	for t in TAGS:
		var btn: Button = _tag_buttons[t]
		if t in entry.tags:
			btn.add_theme_stylebox_override("normal", _parchment_box(C_GOLD, C_ACCENT, 1))
		else:
			btn.add_theme_stylebox_override("normal", _parchment_box(C_PARCH_SHADOW, C_LEATHER_EDGE, 1))

func _on_note_changed() -> void:
	pass  # Notes section removed from Manual; free-form notes are on the Notes tab.

func _toggle_tag(tag: String) -> void:
	if _selected_entry_id == "":
		return
	BookManager.toggle_tag(_selected_entry_id, tag)
	var entry: Dictionary = {}
	for e in BookManager.entries:
		if e.id == _selected_entry_id:
			entry = e
			break
	if entry.size() > 0:
		_refresh_tag_highlights(entry)

func _on_entry_updated(_entry_id: String) -> void:
	_refresh_manual_deductions()

func _refresh_manual_timelines() -> void:
	var lines: Array = []
	for tl in GameState.timelines:
		var marker := "  (current)" if String(tl.id) == GameState.current_timeline_id else ""
		var parent := String(tl.parent)
		var parent_str := "  parent: %s" % parent if parent != "" else "  (root)"
		lines.append("%s%s%s" % [String(tl.id), parent_str, marker])
	_timeline_label.text = "Timelines: " + " | ".join(lines)

func _refresh_manual_deductions() -> void:
	if BookManager.revealed_signposts.size() == 0:
		_deductions_label.text = "Deductions: (type notes on a subject to uncover links)"
	else:
		_deductions_label.text = "Deductions revealed: " + ", ".join(BookManager.revealed_signposts)

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		AudioManager.play_ui_click()
		_close()
