extends Control

const ELEMENTS := [
	{"name": "AIR",   "desc": "Wind & Agility",    "color": Color(0.34, 0.62, 0.86)},
	{"name": "WATER", "desc": "Tides & Ice",       "color": Color(0.10, 0.48, 0.88)},
	{"name": "EARTH", "desc": "Stone & Power",     "color": Color(0.56, 0.42, 0.20)},
	{"name": "FIRE",  "desc": "Flame & Lightning", "color": Color(0.84, 0.26, 0.12)},
]
const DIFFICULTIES := ["Easy", "Normal", "Hard"]

static var _splash_shown := false

var screens := {}
var el_buttons: Array = []
var story_char_buttons: Array = []
var diff_buttons: Array = []
var quality_buttons: Array = []
var touch_buttons: Array = []
var time_buttons: Array = []
var _hub_char_btn: Button = null
var _hub_arena_btn: Button = null
var _bg_dim: ColorRect = null
var _ember_layer: Control = null
var _embers: Array = []
var _splash_ready := false
var _splash_prompt: Label = null
var _splash_bar: ProgressBar = null
var _splash_pct: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_splash()
	_build_hub()
	_build_story()
	_build_settings()

	var start_id := GameState.menu_start
	GameState.menu_start = "title"
	if start_id == "title" and not _splash_shown:
		_splash_shown = true
		_show("splash")
		_run_splash_intro()
	else:
		if start_id in ["mode", "arena", "character"]:
			start_id = "title"
		_show(start_id)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("music", "opening")


func _process(delta: float) -> void:
	var vp := get_viewport_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	for e in _embers:
		var node: ColorRect = e["node"]
		var spd: float = e["spd"]
		var drift: float = e["drift"]
		node.position.y -= spd * delta
		node.position.x += sin(Time.get_ticks_msec() * 0.0012 + drift) * 14.0 * delta
		if node.position.y < -12.0:
			node.position.y = vp.y + randf_range(8.0, 40.0)
			node.position.x = randf_range(0.0, vp.x)


func _unhandled_input(event: InputEvent) -> void:
	if screens.has("splash") and screens["splash"].visible and _splash_ready:
		if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed):
			_show("title")


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _build_background() -> void:
	var tex := _load_tex("res://assets/ui/splash_bg.jpg")
	if tex != null:
		var bg := TextureRect.new()
		bg.texture = tex
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
	else:
		var fallback := ColorRect.new()
		fallback.color = Color(0.05, 0.07, 0.13)
		fallback.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(fallback)

	# Atmospheric twilight vignette (lighter on splash, deeper on hub for crisp card readability)
	_bg_dim = ColorRect.new()
	_bg_dim.color = Color(0.03, 0.04, 0.08, 0.36)
	_bg_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_bg_dim)

	# Drifting golden sky-lantern embers
	_ember_layer = Control.new()
	_ember_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ember_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ember_layer)
	for i in 18:
		var dot := ColorRect.new()
		var sz := randf_range(3.0, 6.0)
		dot.custom_minimum_size = Vector2(sz, sz)
		dot.size = Vector2(sz, sz)
		dot.color = Color(1.0, randf_range(0.76, 0.92), 0.36, randf_range(0.35, 0.78))
		dot.position = Vector2(randf_range(0.0, 1280.0), randf_range(0.0, 720.0))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ember_layer.add_child(dot)
		_embers.append({"node": dot, "spd": randf_range(16.0, 38.0), "drift": randf() * TAU})


func _show(screen_id: String) -> void:
	for k in screens.keys():
		screens[k].visible = (k == screen_id)
	if _bg_dim != null:
		_bg_dim.color = Color(0.03, 0.04, 0.08, 0.30 if screen_id == "splash" else 0.68)
	if screen_id in ["title", "story"]:
		_refresh_selection()


# ---------- Opening Splash Screen ----------
func _build_splash() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)

	var title := UiKit.label("MASTER OF FOUR", 72, Color(1.0, 0.96, 0.86))
	title.add_theme_constant_override("outline_size", 10)
	vb.add_child(title)
	vb.add_child(UiKit.divider(340.0, Color(0.98, 0.80, 0.36, 0.88)))
	vb.add_child(UiKit.label("Mo4  •  CHRONICLES OF THE FOUR ELEMENTS", 19, Color(0.96, 0.84, 0.56)))

	# Bottom loading bar & tap-to-enter prompt
	var bot := CenterContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = -135
	bot.offset_bottom = -32
	root.add_child(bot)

	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 8)
	bot.add_child(bvb)

	_splash_pct = UiKit.label("AWAKENING THE FOUR ELEMENTS... 0%", 15, Color(0.92, 0.94, 0.98))
	bvb.add_child(_splash_pct)

	_splash_bar = ProgressBar.new()
	_splash_bar.custom_minimum_size = Vector2(320, 10)
	_splash_bar.max_value = 100.0
	_splash_bar.value = 0.0
	_splash_bar.show_percentage = false
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.06, 0.08, 0.14, 0.82)
	sbg.set_corner_radius_all(5)
	_splash_bar.add_theme_stylebox_override("background", sbg)
	var sfill := StyleBoxFlat.new()
	sfill.bg_color = Color(0.98, 0.80, 0.34)
	sfill.set_corner_radius_all(5)
	_splash_bar.add_theme_stylebox_override("fill", sfill)
	bvb.add_child(_splash_bar)

	_splash_prompt = UiKit.label("TAP OR CLICK ANYWHERE TO ENTER", 18, Color(1.0, 0.88, 0.46))
	_splash_prompt.visible = false
	bvb.add_child(_splash_prompt)

	screens["splash"] = root


func _run_splash_intro() -> void:
	_splash_ready = false
	var tw := create_tween()
	tw.tween_method(func(v: float):
		if is_instance_valid(_splash_bar):
			_splash_bar.value = v
		if is_instance_valid(_splash_pct):
			_splash_pct.text = "AWAKENING THE FOUR ELEMENTS... %d%%" % int(v)
	, 0.0, 100.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_splash_ready = true
		if is_instance_valid(_splash_bar):
			_splash_bar.visible = false
		if is_instance_valid(_splash_pct):
			_splash_pct.visible = false
		if is_instance_valid(_splash_prompt):
			_splash_prompt.visible = true
			var pulse := _splash_prompt.create_tween().set_loops()
			pulse.tween_property(_splash_prompt, "modulate:a", 0.35, 0.7)
			pulse.tween_property(_splash_prompt, "modulate:a", 1.0, 0.7)
	)


# ---------- Unique Split-Hero Sanctuary Hub (Mobile & PC Ready) ----------
func _build_hub() -> void:
	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_right", 24)
	root.add_theme_constant_override("margin_top", 16)
	root.add_theme_constant_override("margin_bottom", 16)
	add_child(root)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	root.add_child(outer)

	# --- HEADER STRIP: Brand Emblem + Settings/Quit ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	outer.add_child(header)

	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", 0)
	var brand := UiKit.label("MASTER OF FOUR (Mo4)", 28, Color(0.99, 0.85, 0.40))
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand_vb.add_child(brand)
	var sub_brand := UiKit.label("CHRONICLES OF THE FOUR ELEMENTS", 11, Color(0.84, 0.88, 0.96))
	sub_brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand_vb.add_child(sub_brand)
	header.add_child(brand_vb)

	var h_sp := Control.new()
	h_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(h_sp)

	header.add_child(UiKit.button("TRAINING DOJO", _start_dojo, Color(0.18, 0.42, 0.34), Vector2(152, 42), 14))
	header.add_child(UiKit.button("SETTINGS", func(): _show("settings"), Color(0.16, 0.21, 0.31), Vector2(118, 42), 14))
	if not OS.has_feature("web"):
		header.add_child(UiKit.button("QUIT", func(): get_tree().quit(), Color(0.32, 0.12, 0.14), Vector2(80, 42), 14))

	# --- MAIN 2-COLUMN SPLIT BODY ---
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	outer.add_child(split)

	# LEFT COLUMN (42%): Tall Featured Story Campaign Hero Panel
	var story_hero := _story_hero_card()
	story_hero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_hero.size_flags_stretch_ratio = 0.42
	split.add_child(story_hero)

	# RIGHT COLUMN (58%): Loadout Bar + 3 Wide Horizontal Versus Mode Strips
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.58
	right_col.add_theme_constant_override("separation", 12)
	split.add_child(right_col)

	# Loadout & Element Panel
	var load_panel := PanelContainer.new()
	var lp_st := StyleBoxFlat.new()
	lp_st.bg_color = Color(0.06, 0.08, 0.13, 0.88)
	lp_st.border_color = Color(0.95, 0.78, 0.36, 0.42)
	lp_st.set_border_width_all(2)
	lp_st.set_corner_radius_all(14)
	lp_st.content_margin_left = 14
	lp_st.content_margin_right = 14
	lp_st.content_margin_top = 10
	lp_st.content_margin_bottom = 10
	load_panel.add_theme_stylebox_override("panel", lp_st)
	right_col.add_child(load_panel)

	var lp_vb := VBoxContainer.new()
	lp_vb.add_theme_constant_override("separation", 8)
	load_panel.add_child(lp_vb)

	var el_row := HBoxContainer.new()
	el_row.add_theme_constant_override("separation", 8)
	lp_vb.add_child(el_row)
	var el_tag := UiKit.label("ELEMENT", 12, Color(0.95, 0.82, 0.48))
	el_tag.custom_minimum_size = Vector2(70, 0)
	el_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	el_row.add_child(el_tag)
	for i in ELEMENTS.size():
		var e: Dictionary = ELEMENTS[i]
		var eb := UiKit.button(str(e["name"]), _pick_element.bind(i), e["color"], Vector2(96, 36), 14)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		el_row.add_child(eb)
		el_buttons.append(eb)

	var cfg_row := HBoxContainer.new()
	cfg_row.add_theme_constant_override("separation", 8)
	lp_vb.add_child(cfg_row)
	_hub_char_btn = UiKit.button("Ninja  ›", _cycle_character, Color(0.16, 0.22, 0.34), Vector2(160, 38), 14)
	_hub_char_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_hub_char_btn)
	_hub_arena_btn = UiKit.button("Arena  ›", _cycle_arena, Color(0.16, 0.22, 0.34), Vector2(150, 38), 14)
	_hub_arena_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cfg_row.add_child(_hub_arena_btn)
	for i in DIFFICULTIES.size():
		var db := UiKit.button(DIFFICULTIES[i], _pick_difficulty.bind(i), Color(0.16, 0.20, 0.30), Vector2(72, 38), 13)
		cfg_row.add_child(db)
		diff_buttons.append(db)

	# 3 Stacked Wide Horizontal Versus Mode Strips
	right_col.add_child(_versus_strip(
		"1v1 DUEL", "Tactical Master vs Master Showdown", "PLAY 1v1",
		"res://assets/ui/card_duel.jpg", Color(0.14, 0.46, 0.82),
		func(): _quick_play_versus(1)
	))
	right_col.add_child(_versus_strip(
		"2v2 TEAM CLASH", "Allied Tag-Team Elemental Combat", "PLAY 2v2",
		"res://assets/ui/card_team.jpg", Color(0.20, 0.54, 0.34),
		func(): _quick_play_versus(2)
	))
	right_col.add_child(_versus_strip(
		"GRAND BRAWL", "3v3 All-Out Four Nations Battle", "PLAY 3v3",
		"res://assets/ui/card_brawl.jpg", Color(0.66, 0.32, 0.14),
		func(): _quick_play_versus(3)
	))

	screens["title"] = root


func _story_hero_card() -> Control:
	var card := PanelContainer.new()
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.06, 0.08, 0.13, 0.96)
	cst.border_color = Color(0.98, 0.80, 0.36, 0.72)
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(18)
	cst.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	cst.shadow_size = 20
	cst.shadow_offset = Vector2(0, 8)
	card.add_theme_stylebox_override("panel", cst)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW

	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.add_child(layer)

	var tex := _load_tex("res://assets/ui/card_story.jpg")
	if tex != null:
		var art := TextureRect.new()
		art.texture = tex
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(art)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.04, 0.05, 0.09, 0.08), Color(0.04, 0.05, 0.09, 0.50), Color(0.04, 0.05, 0.09, 0.95)])
	grad.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var shade := TextureRect.new()
	shade.texture = gtex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)

	# Top featured badge
	var badge := PanelContainer.new()
	badge.position = Vector2(18, 18)
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.76, 0.20, 0.12, 0.92)
	bst.border_color = Color(1.0, 0.84, 0.42, 0.85)
	bst.set_border_width_all(1)
	bst.set_corner_radius_all(8)
	bst.content_margin_left = 10
	bst.content_margin_right = 10
	bst.content_margin_top = 4
	bst.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", bst)
	badge.add_child(UiKit.label("FEATURED CAMPAIGN", 12, Color(1.0, 0.96, 0.86)))
	layer.add_child(badge)

	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pad.offset_top = -185
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_bottom", 20)
	layer.add_child(pad)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pad.add_child(vb)

	var t_lbl := UiKit.label("STORY SAGA", 34, Color(1.0, 0.92, 0.62))
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(t_lbl)
	var s_lbl := UiKit.label("5 Nations · Multi-Zone Strongholds · Tactical Guards & Bosses", 14, Color(0.86, 0.90, 0.96))
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	s_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(s_lbl)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	vb.add_child(sp)
	vb.add_child(UiKit.button("ENTER STORY SAGA", func(): _show("story"), Color(0.78, 0.22, 0.12), Vector2(240, 56), 20))
	return card


func _versus_strip(title: String, subtitle: String, btn_text: String, art_path: String, accent: Color, cb: Callable) -> Control:
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.06, 0.08, 0.13, 0.92)
	cst.border_color = Color(0.92, 0.76, 0.38, 0.42)
	cst.set_border_width_all(2)
	cst.set_corner_radius_all(14)
	cst.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	cst.shadow_size = 10
	cst.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", cst)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)

	# Side-cropped art thumbnail on the left
	var tex := _load_tex(art_path)
	if tex != null:
		var art := TextureRect.new()
		art.texture = tex
		art.custom_minimum_size = Vector2(148, 0)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)

	var text_vb := VBoxContainer.new()
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.add_theme_constant_override("separation", 4)
	row.add_child(text_vb)

	var tl := UiKit.label(title, 23, Color(1.0, 0.96, 0.88))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_vb.add_child(tl)
	var sl := UiKit.label(subtitle, 13, Color(0.78, 0.84, 0.92))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_vb.add_child(sl)

	var btn_pad := MarginContainer.new()
	btn_pad.add_theme_constant_override("margin_right", 16)
	btn_pad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn_pad.add_child(UiKit.button(btn_text, cb, accent, Vector2(138, 48), 16))
	row.add_child(btn_pad)
	return card


func _quick_play_versus(team_size: int) -> void:
	GameState.team_size = team_size
	var avail := GameState.available_arenas()
	if not avail.is_empty() and not (GameState.arena_index in avail):
		GameState.arena_index = avail[0]
	GameState.save_settings()
	MatchManager.start_match()


func _cycle_character() -> void:
	if GameState.CHARACTERS.is_empty():
		return
	var nxt := (GameState.player_character + 1) % GameState.CHARACTERS.size()
	_pick_character(nxt)


func _cycle_arena() -> void:
	var avail := GameState.available_arenas()
	if avail.is_empty():
		return
	var pos := avail.find(GameState.arena_index)
	GameState.arena_index = avail[(pos + 1) % avail.size()]
	_refresh_selection()


# ---------- Story Saga Screen ----------
func _build_story() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.card(36, 24)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	box.add_child(UiKit.label("STORY SAGA", 34, Color(0.99, 0.84, 0.38)))
	box.add_child(UiKit.label("Choose your bender and liberate the Five Realms", 15, Color(0.84, 0.88, 0.96)))
	box.add_child(UiKit.divider(420.0))

	var crow := GridContainer.new()
	crow.columns = 3
	crow.add_theme_constant_override("h_separation", 8)
	crow.add_theme_constant_override("v_separation", 8)
	var crow_c := CenterContainer.new()
	crow_c.add_child(crow)
	box.add_child(crow_c)
	for i in GameState.CHARACTERS.size():
		var cname: String = str(GameState.CHARACTERS[i]["name"])
		var cb := UiKit.button(cname, _pick_character.bind(i), Color(0.16, 0.20, 0.30), Vector2(176, 38), 14)
		crow.add_child(cb)
		story_char_buttons.append(cb)

	box.add_child(UiKit.divider(460.0, Color(0.95, 0.78, 0.36, 0.28)))
	var ch_specs := [
		["Chapter 1  ·  Skyreach Monastery  —  Grandmaster Kaelen", Color(0.62, 0.44, 0.16)],
		["Chapter 2  ·  Frostveil Citadel  —  High Warden Korrin", Color(0.12, 0.42, 0.72)],
		["Chapter 3  ·  Stoneheart Bastion  —  Warlord Garrek", Color(0.20, 0.44, 0.24)],
		["Chapter 4  ·  Cinderpeak Capital  —  Emperor Ignis", Color(0.66, 0.18, 0.12)],
		["Chapter 5  ·  Harbor of Four Winds  —  Commander Vaelor", Color(0.20, 0.30, 0.56)],
	]
	for ci in ch_specs.size():
		var ctitle: String = str(ch_specs[ci][0]) + ("   ✓ CLEARED" if GameState.is_chapter_cleared(ci) else "")
		var ccol: Color = ch_specs[ci][1]
		box.add_child(UiKit.button(ctitle, _start_story.bind(ci), ccol, Vector2(560, 48), 16))
	box.add_child(UiKit.button("Back to Hub", func(): _show("title"), Color(0.20, 0.22, 0.28), Vector2(240, 44), 17))

	screens["story"] = center


func _start_dojo() -> void:
	GameState.save_settings()
	MatchManager.match_active = false
	MatchManager.in_arena = false
	get_tree().paused = false
	get_tree().change_scene_to_file(GameState.DOJO_PATH)


func _start_story(chapter: int) -> void:
	GameState.story_chapter = chapter
	GameState.save_settings()
	MatchManager.match_active = false
	MatchManager.in_arena = false
	get_tree().paused = false
	get_tree().change_scene_to_file(GameState.STORY_PATH)


# ---------- Selection Sync ----------
func _pick_element(i: int) -> void:
	GameState.player_element = i
	_refresh_selection()


func _pick_character(i: int) -> void:
	GameState.player_character = i
	if i >= 0 and i < GameState.CHARACTERS.size() and GameState.CHARACTERS[i].has("element"):
		GameState.player_element = int(GameState.CHARACTERS[i]["element"])
	_refresh_selection()


func _pick_difficulty(i: int) -> void:
	GameState.difficulty = i
	_refresh_selection()


func _refresh_selection() -> void:
	for i in el_buttons.size():
		UiKit.set_selected(el_buttons[i], i == GameState.player_element)
	for i in story_char_buttons.size():
		UiKit.set_selected(story_char_buttons[i], i == GameState.player_character)
	for i in diff_buttons.size():
		UiKit.set_selected(diff_buttons[i], i == GameState.difficulty)
	if _hub_char_btn != null and not GameState.CHARACTERS.is_empty():
		var cidx := clampi(GameState.player_character, 0, GameState.CHARACTERS.size() - 1)
		_hub_char_btn.text = "%s  ›" % str(GameState.CHARACTERS[cidx]["name"])
	if _hub_arena_btn != null:
		var avail := GameState.available_arenas()
		if not avail.is_empty():
			var aidx: int = GameState.arena_index if GameState.arena_index in avail else int(avail[0])
			_hub_arena_btn.text = "%s  ›" % str(GameState.ARENAS[aidx]["name"])


# ---------- Settings ----------
func _build_settings() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := UiKit.card(40, 28)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	box.add_child(UiKit.label("SETTINGS", 34, Color(0.99, 0.84, 0.38)))
	box.add_child(UiKit.label("Audio, graphics & mobile controls", 15, Color(0.84, 0.88, 0.96)))
	box.add_child(UiKit.divider(340.0))

	box.add_child(UiKit.label("Master Volume", 17, Color(0.95, 0.84, 0.56)))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = GameState.master_volume
	s.custom_minimum_size = Vector2(360, 28)
	s.value_changed.connect(func(v: float):
		GameState.master_volume = v
		GameState.apply_settings())
	box.add_child(s)

	box.add_child(UiKit.label("Graphics Quality", 17, Color(0.95, 0.84, 0.56)))
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 12)
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(qrow)
	for i in 3:
		var b := UiKit.button(["Low", "Medium", "High"][i], _pick_quality.bind(i), Color(0.16, 0.20, 0.30), Vector2(115, 46), 17)
		qrow.add_child(b)
		quality_buttons.append(b)
	_refresh_quality()

	box.add_child(UiKit.label("Touch Controls", 17, Color(0.95, 0.84, 0.56)))
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 12)
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(trow)
	for i in 3:
		var tb := UiKit.button(["Auto", "On", "Off"][i], _pick_touch.bind(i), Color(0.16, 0.20, 0.30), Vector2(115, 46), 17)
		trow.add_child(tb)
		touch_buttons.append(tb)
	_refresh_touch()

	box.add_child(UiKit.label("Time of Day", 17, Color(0.95, 0.84, 0.56)))
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 12)
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(drow)
	for i in 3:
		var db := UiKit.button(["Auto", "Day", "Night"][i], _pick_time.bind(i), Color(0.16, 0.20, 0.30), Vector2(115, 44), 17)
		drow.add_child(db)
		time_buttons.append(db)
	_refresh_time()

	box.add_child(UiKit.button("Save & Back", _settings_back, Color(0.20, 0.28, 0.42), Vector2(260, 50), 19))
	screens["settings"] = center


func _pick_quality(i: int) -> void:
	GameState.quality = i
	GameState.apply_settings()
	_refresh_quality()


func _refresh_quality() -> void:
	for i in quality_buttons.size():
		UiKit.set_selected(quality_buttons[i], i == GameState.quality)


func _pick_touch(i: int) -> void:
	GameState.touch_mode = i
	_refresh_touch()


func _refresh_touch() -> void:
	for i in touch_buttons.size():
		UiKit.set_selected(touch_buttons[i], i == GameState.touch_mode)


func _pick_time(i: int) -> void:
	GameState.time_of_day = i
	_refresh_time()


func _refresh_time() -> void:
	for i in time_buttons.size():
		UiKit.set_selected(time_buttons[i], i == GameState.time_of_day)


func _settings_back() -> void:
	GameState.save_settings()
	_show("title")
