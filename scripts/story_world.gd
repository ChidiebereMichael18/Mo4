extends Node3D

const PLAYER_SCENE := "res://scenes/player.tscn"
const FIGHTER_SCENES := [
	"res://scenes/fighter.tscn",    # 0: Kachujin (Water)
	"res://scenes/fighter2.tscn",   # 1: Exo Red (Fire)
	"res://scenes/fighter3.tscn",   # 2: Lola B Styperek (Earth)
	"res://scenes/fighter4.tscn",   # 3: Knight D Pelegrini (Fire)
	"res://scenes/fighter5.tscn",   # 4: Abe (Air)
]

const CHAPTERS := [
	{
		"id": "air_temple",
		"title": "CHAPTER 1: SKYREACH MONASTERY",
		"subtitle": "Cloud-Peak Wind Sanctuary",
		"intro": "High above the clouds stands Skyreach Monastery.\nProve your mastery against the Wind Wardens before facing Grandmaster Kaelen!",
		"boss_intro": "GRANDMASTER KAELEN glides onto the upper sanctuary court!\n\"The wind obeys only a free spirit. Show me if you can command the sky!\"",
		"victory": "Skyreach Monastery bows in respect! Next destination: the frozen spires of Frostveil Citadel.",
		"floor_color": Color(0.54, 0.50, 0.44),
		"trim_color": Color(0.92, 0.62, 0.18),
		"wall_color": Color(0.46, 0.42, 0.38),
		"lantern_color": Color(1.0, 0.72, 0.24),
		"guards": [
			{"name": "Gate Wind Acolyte", "element": 0, "hp": 85.0, "diff": 0, "variant": 0, "role": "vanguard", "pos": Vector3(-7.0, 0.2, -10.0), "aggro": 28.0},
			{"name": "Cloud Flanker", "element": 0, "hp": 85.0, "diff": 0, "variant": 1, "role": "flanker", "pos": Vector3(11.0, 0.2, -16.0), "aggro": 28.0},
			{"name": "West Gale Sentinel", "element": 0, "hp": 95.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(-20.0, 0.2, -58.0), "aggro": 30.0},
			{"name": "East Gale Sentinel", "element": 0, "hp": 95.0, "diff": 0, "variant": 1, "role": "sentinel", "pos": Vector3(20.0, 0.2, -60.0), "aggro": 30.0},
			{"name": "Skyreach Wind Captain", "element": 0, "hp": 135.0, "diff": 1, "variant": 0, "role": "flanker", "pos": Vector3(0.0, 0.2, -82.0), "aggro": 32.0},
		],
		"boss": {"name": "Grandmaster Kaelen", "element": 0, "hp": 260.0, "diff": 1, "scale": 1.10, "variant": 1, "role": "boss"},
	},
	{
		"id": "water_tribe",
		"title": "CHAPTER 2: FROSTVEIL CITADEL",
		"subtitle": "Glacier Palace & Moonlit Basin",
		"intro": "You have reached the frozen walls of Frostveil Citadel.\nTide Guardians hold the Moonlit Basin—break their line and challenge High Warden Korrin!",
		"boss_intro": "HIGH WARDEN KORRIN rises above the glacier court!\n\"The tide spares no one. Show me if your craft can endure the storm!\"",
		"victory": "Frostveil Citadel honors your strength! Next destination: the jade terraces of Stoneheart Bastion.",
		"floor_color": Color(0.68, 0.80, 0.90),
		"trim_color": Color(0.18, 0.56, 0.88),
		"wall_color": Color(0.48, 0.70, 0.86),
		"lantern_color": Color(0.42, 0.84, 1.00),
		"guards": [
			{"name": "Ice Gate Guard", "element": 1, "hp": 90.0, "diff": 0, "variant": 0, "role": "vanguard", "pos": Vector3(-8.0, 0.2, -10.0), "aggro": 28.0},
			{"name": "Glacier Skirmisher", "element": 1, "hp": 90.0, "diff": 0, "variant": 0, "role": "flanker", "pos": Vector3(12.0, 0.2, -16.0), "aggro": 28.0},
			{"name": "West Frost Sentinel", "element": 1, "hp": 100.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(-20.0, 0.2, -58.0), "aggro": 30.0},
			{"name": "East Frost Sentinel", "element": 1, "hp": 100.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(20.0, 0.2, -60.0), "aggro": 30.0},
			{"name": "Basin Tide Captain", "element": 1, "hp": 140.0, "diff": 1, "variant": 0, "role": "vanguard", "pos": Vector3(0.0, 0.2, -82.0), "aggro": 32.0},
		],
		"boss": {"name": "High Warden Korrin", "element": 1, "hp": 310.0, "diff": 1, "scale": 1.14, "variant": 0, "role": "boss"},
	},
	{
		"id": "ba_sing_se",
		"title": "CHAPTER 3: STONEHEART BASTION",
		"subtitle": "Jade Wall & Terraced Courtyard",
		"intro": "You have arrived at the towering walls of Stoneheart Bastion.\nIron-Clad Earth Sentinels block the grand stairs—shatter their stone defense!",
		"boss_intro": "WARLORD GARREK cracks the upper courtyard tiles!\n\"No challenger climbs Stoneheart without facing the strongest earth-shaper alive!\"",
		"victory": "The gates of Stoneheart Bastion open before you! Next destination: Cinderpeak Capital.",
		"floor_color": Color(0.42, 0.39, 0.32),
		"trim_color": Color(0.20, 0.56, 0.30),
		"wall_color": Color(0.35, 0.33, 0.28),
		"lantern_color": Color(0.95, 0.44, 0.14),
		"guards": [
			{"name": "Outer Wall Soldier", "element": 2, "hp": 95.0, "diff": 0, "variant": 0, "role": "vanguard", "pos": Vector3(-8.0, 0.2, -10.0), "aggro": 28.0},
			{"name": "Jade Shadow Flanker", "element": 2, "hp": 95.0, "diff": 0, "variant": 1, "role": "flanker", "pos": Vector3(12.0, 0.2, -18.0), "aggro": 28.0},
			{"name": "West Bastion Sentinel", "element": 2, "hp": 105.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(-20.0, 0.2, -58.0), "aggro": 30.0},
			{"name": "East Bastion Sentinel", "element": 2, "hp": 105.0, "diff": 0, "variant": 1, "role": "sentinel", "pos": Vector3(20.0, 0.2, -60.0), "aggro": 30.0},
			{"name": "Royal Stone Captain", "element": 2, "hp": 150.0, "diff": 1, "variant": 1, "role": "vanguard", "pos": Vector3(0.0, 0.2, -82.0), "aggro": 32.0},
		],
		"boss": {"name": "Warlord Garrek", "element": 2, "hp": 350.0, "diff": 1, "scale": 1.15, "variant": 0, "role": "boss"},
	},
	{
		"id": "fire_nation",
		"title": "CHAPTER 4: CINDERPEAK CAPITAL",
		"subtitle": "Obsidian Caldera Courtyard",
		"intro": "You have entered Cinderpeak Capital.\nCrimson Flame Soldiers guard the obsidian stairs—fight through them to face Emperor Ignis!",
		"boss_intro": "EMPEROR IGNIS descends the volcanic sanctum steps!\n\"Step into the flames. Only the true Master of Four walks away from this duel!\"",
		"victory": "Cinderpeak Capital yields! Final destination: the Harbor of Four Winds.",
		"floor_color": Color(0.22, 0.19, 0.20),
		"trim_color": Color(0.78, 0.16, 0.12),
		"wall_color": Color(0.26, 0.14, 0.14),
		"lantern_color": Color(0.98, 0.18, 0.10),
		"guards": [
			{"name": "Imperial Ember Guard", "element": 3, "hp": 100.0, "diff": 0, "variant": 0, "role": "vanguard", "pos": Vector3(-8.0, 0.2, -10.0), "aggro": 28.0},
			{"name": "Crimson Flame Flanker", "element": 3, "hp": 100.0, "diff": 0, "variant": 1, "role": "flanker", "pos": Vector3(12.0, 0.2, -18.0), "aggro": 28.0},
			{"name": "West Caldera Sentinel", "element": 3, "hp": 110.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(-20.0, 0.2, -58.0), "aggro": 30.0},
			{"name": "East Caldera Sentinel", "element": 3, "hp": 110.0, "diff": 0, "variant": 1, "role": "sentinel", "pos": Vector3(20.0, 0.2, -60.0), "aggro": 30.0},
			{"name": "Obsidian Flame Captain", "element": 3, "hp": 160.0, "diff": 1, "variant": 0, "role": "flanker", "pos": Vector3(0.0, 0.2, -82.0), "aggro": 32.0},
		],
		"boss": {"name": "Emperor Ignis", "element": 3, "hp": 410.0, "diff": 2, "scale": 1.18, "variant": 1, "role": "boss"},
	},
	{
		"id": "republic_city",
		"title": "CHAPTER 5: HARBOR OF FOUR WINDS",
		"subtitle": "Grand Crescent Plaza",
		"intro": "The Harbor of Four Winds is under lockdown. Elite Crescent Task Force benders hold the plaza.\nBreak through the garrison and defeat Commander Vaelor!",
		"boss_intro": "COMMANDER VAELOR steps onto the moonlit upper plaza!\n\"This city answers to me. Show me if you truly deserve the title Master of Four!\"",
		"victory": "VICTORY! You have mastered every realm—Skyreach, Frostveil, Stoneheart, Cinderpeak, and the Harbor of Four Winds!",
		"floor_color": Color(0.32, 0.34, 0.38),
		"trim_color": Color(0.18, 0.42, 0.72),
		"wall_color": Color(0.24, 0.28, 0.36),
		"lantern_color": Color(0.98, 0.62, 0.18),
		"guards": [
			{"name": "Harbor Gate Guard", "element": 1, "hp": 105.0, "diff": 0, "variant": 0, "role": "vanguard", "pos": Vector3(-8.0, 0.2, -10.0), "aggro": 28.0},
			{"name": "Crescent Flanker", "element": 1, "hp": 105.0, "diff": 0, "variant": 0, "role": "flanker", "pos": Vector3(12.0, 0.2, -18.0), "aggro": 28.0},
			{"name": "West Dock Sentinel", "element": 1, "hp": 115.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(-20.0, 0.2, -58.0), "aggro": 30.0},
			{"name": "East Dock Sentinel", "element": 1, "hp": 115.0, "diff": 0, "variant": 0, "role": "sentinel", "pos": Vector3(20.0, 0.2, -60.0), "aggro": 30.0},
			{"name": "Plaza Task Captain", "element": 1, "hp": 165.0, "diff": 1, "variant": 0, "role": "vanguard", "pos": Vector3(0.0, 0.2, -82.0), "aggro": 32.0},
		],
		"boss": {"name": "Commander Vaelor", "element": 1, "hp": 430.0, "diff": 2, "scale": 1.15, "variant": 0, "role": "boss"},
	},
]

var chapter_idx := 0
var phase := 0            # 0 = intro, 1 = guards wave, 2 = boss wave, 3 = finished
var player: Node3D = null
var active_enemies: Array = []
var boss_node: Node3D = null
var boss_enraged := false
var total_wave := 0
var _check_t := 0.0
var _paused_for_story := false

var ui_layer: CanvasLayer
var objective_label: Label
var boss_bar_box: VBoxContainer
var boss_name_label: Label
var boss_bar: ProgressBar
var story_panel: Control
var story_title: Label
var story_body: Label
var story_btn: Button
var story_cb: Callable
var pause_panel: Control
var touch: Control = null


func _ready() -> void:
	chapter_idx = clampi(GameState.story_chapter, 0, CHAPTERS.size() - 1)
	_build_environment(CHAPTERS[chapter_idx])
	_spawn_player()
	_build_ui()

	if has_node("/root/Audio"):
		var aud := get_node("/root/Audio")
		aud.call("music", "battle_theme")
		aud.call("sfx", "round_gong", Vector3.INF, -2.0, 0.02)

	var ch: Dictionary = CHAPTERS[chapter_idx]
	_show_story_card(str(ch["title"]), str(ch["intro"]), "BEGIN BATTLE", _start_guard_wave)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _paused_for_story and phase < 3:
		_toggle_pause()


func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_panel.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if touch != null and is_instance_valid(touch):
		var t_on := GameState.touch_enabled() and not _paused_for_story and phase < 3 and not get_tree().paused
		touch.visible = t_on
		touch.call("set_enabled", t_on)
	if _paused_for_story or phase == 0 or phase == 3:
		return
	if player != null and is_instance_valid(player) and player.get("dead"):
		phase = 3
		_show_end_delayed("DEFEATED", "Your journey in %s was cut short. Rise again!" % str(CHAPTERS[chapter_idx]["subtitle"]), false, 1.8)
		return

	if boss_node != null and is_instance_valid(boss_node) and boss_bar_box.visible:
		var hp: float = float(boss_node.get("health"))
		var max_hp: float = maxf(float(boss_node.get("max_health")), 1.0)
		boss_bar.value = maxf(hp, 0.0)
		if not boss_enraged and hp > 0.0 and hp <= max_hp * 0.5:
			_trigger_boss_enrage()

	_check_t += delta
	if _check_t < 0.25:
		return
	_check_t = 0.0

	var alive := 0
	for e in active_enemies:
		if is_instance_valid(e) and not e.get("dead"):
			alive += 1

	var ch: Dictionary = CHAPTERS[chapter_idx]
	if phase == 1:
		var defeated := total_wave - alive
		objective_label.text = "%s   |   Defeat Guards: %d / %d" % [str(ch["title"]), defeated, total_wave]
		if alive == 0:
			phase = 2
			boss_bar_box.visible = false
			_show_story_card("BOSS APPROACHING", str(ch["boss_intro"]), "FIGHT BOSS", _start_boss_wave)
	elif phase == 2:
		var bname := str(ch["boss"]["name"])
		objective_label.text = "%s   |   BOSS: %s" % [str(ch["title"]), bname]
		if alive == 0:
			phase = 3
			boss_bar_box.visible = false
			GameState.mark_chapter_cleared(chapter_idx)
			if has_node("/root/Audio"):
				get_node("/root/Audio").call("sfx", "round_gong", Vector3.INF, -1.0, 0.02)
			_show_end_delayed("CHAPTER COMPLETE!", str(ch["victory"]), true, 1.8)


func _trigger_boss_enrage() -> void:
	boss_enraged = true
	if boss_node == null or not is_instance_valid(boss_node):
		return
	var ch: Dictionary = CHAPTERS[chapter_idx]
	var bname := str(ch["boss"]["name"]).to_upper()
	var el_id := int(ch["boss"].get("element", 3))
	boss_node.set("difficulty", 2)
	boss_node.set("special_cd", 0.0)
	boss_node.set("heavy_cd", 0.0)
	boss_name_label.text = "%s  —  PHASE 2 ENRAGED!" % bname
	var col: Color = Fx.COLORS[el_id] if el_id >= 0 and el_id < Fx.COLORS.size() else Color(1.0, 0.5, 0.2)
	Fx.ring(self, boss_node.global_position + Vector3(0.0, 0.2, 0.0), Color(col, 0.92), 6.5, 0.45)
	Fx.burst(self, boss_node.global_position + Vector3(0.0, 1.2, 0.0), el_id, true, 0, true)
	if player != null and is_instance_valid(player) and player.has_method("_show_toast"):
		player.call("_show_toast", "%s PHASE 2!" % bname, Color(1.0, 0.72, 0.28))
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", el_id, boss_node.global_position)


func _show_end_delayed(title: String, body: String, won: bool, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree():
		return
	_show_end_card(title, body, won)


# ---------- Wave Spawning ----------
func _start_guard_wave() -> void:
	phase = 1
	active_enemies.clear()
	var ch: Dictionary = CHAPTERS[chapter_idx]
	var guards: Array = ch["guards"]
	total_wave = guards.size()
	for i in guards.size():
		var g: Dictionary = guards[i]
		var pos: Vector3
		if g.has("pos"):
			pos = g["pos"]
		else:
			var angle := lerpf(-0.55, 0.55, float(i) / maxf(float(guards.size() - 1), 1.0))
			pos = Vector3(sin(angle) * 14.0, 0.2, -14.0 + absf(sin(angle)) * 3.0)
		var f := _spawn_enemy(g, pos)
		if f != null:
			active_enemies.append(f)


func _start_boss_wave() -> void:
	phase = 2
	boss_enraged = false
	active_enemies.clear()
	var ch: Dictionary = CHAPTERS[chapter_idx]
	var b: Dictionary = ch["boss"]
	var boss_z := -148.0
	if player != null and is_instance_valid(player):
		boss_z = clampf(minf(player.global_position.z - 28.0, -138.0), -175.0, -134.0)
	var pos := Vector3(0.0, StoryEnv.tier_y(boss_z) + 0.25, boss_z)
	boss_node = _spawn_enemy(b, pos)
	if boss_node != null:
		active_enemies.append(boss_node)
		boss_name_label.text = str(b["name"]).to_upper()
		boss_bar.max_value = float(b["hp"])
		boss_bar.value = float(b["hp"])
		boss_bar_box.visible = true
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "round_gong", Vector3.INF, -1.0, 0.02)


func _spawn_player() -> void:
	var ps: PackedScene = load(PLAYER_SCENE)
	if ps == null:
		return
	player = ps.instantiate() as Node3D
	player.position = Vector3(0.0, 0.2, 12.0)
	add_child(player)
	if player.has_method("_set_element"):
		player.call("_set_element", GameState.player_element)
	player.set_meta("team", 0)
	var m := player.get_node_or_null("Model")
	if m is Node3D:
		(m as Node3D).rotation.y = PI


func _spawn_enemy(cfg: Dictionary, pos: Vector3) -> Node3D:
	var path: String = FIGHTER_SCENES[0]
	var ps: PackedScene = load(path)
	if ps == null:
		return null
	var el_id := int(cfg.get("element", 3))
	var f := ps.instantiate() as Node3D
	f.set("team", 1)
	f.set("element", el_id)
	f.set("difficulty", int(cfg.get("diff", 1)))
	f.set("max_health", float(cfg.get("hp", 150.0)))
	f.set("respawn_after", 0.0)
	f.set("ai_role", str(cfg.get("role", "vanguard")))
	f.set("aggro_radius", float(cfg.get("aggro", 0.0)))
	pos.y = StoryEnv.tier_y(pos.z) + 0.25
	f.position = pos
	add_child(f)
	var variant := int(cfg.get("variant", -1))
	var model_path := GameState.pick_model_for_element(el_id, variant)
	if model_path != "" and f.has_method("apply_character_model"):
		f.call("apply_character_model", model_path)
	f.set_meta("team", 1)
	f.set("health", float(cfg.get("hp", 150.0)))
	f.set("post_pos", pos)
	f.set("alerted", float(cfg.get("aggro", 0.0)) <= 0.0)
	if cfg.has("scale"):
		f.scale = Vector3.ONE * float(cfg["scale"])
	if f.has_method("_update_hp_bar"):
		f.call("_update_hp_bar")
	JapaneseTheme.style_fighter(f, el_id)
	return f


# ---------- Solid Geometry Builders (100% real StaticBody3D collision on every wall, pillar & platform!) ----------
func _make_stone_mat(col: Color, tile := 14.0, rough := 0.86) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	noise.fractal_octaves = 3
	var ntex := NoiseTexture2D.new()
	ntex.width = 256
	ntex.height = 256
	ntex.seamless = true
	ntex.noise = noise
	mat.albedo_texture = ntex
	mat.uv1_scale = Vector3(tile, tile, tile)
	return mat


func _add_solid_box(pos: Vector3, size: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	sb.position = pos
	sb.rotation_degrees = rot_deg
	add_child(sb)
	return sb


func _add_solid_cyl(pos: Vector3, top_r: float, bot_r: float, height: float, mat: Material, segs := 16) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = maxf(top_r, bot_r)
	cy.height = height
	cs.shape = cy
	sb.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	sb.add_child(mi)
	sb.position = pos
	add_child(sb)
	return sb


# ---------- 3D Unique Moonlit Story Worlds (Handcrafted East Asian Architecture + Real Photogrammetry Cliffs) ----------
func _build_environment(ch: Dictionary) -> void:
	StoryEnv.build_chapter(self, ch, chapter_idx)


func _legacy_build_environment_unused(ch: Dictionary) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	sun.light_color = Color(0.74, 0.84, 1.0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	add_child(sun)

	JapaneseTheme.apply_moonlit_night(self, Vector3.ZERO, chapter_idx)

	var fmat := _make_stone_mat(ch["floor_color"], 12.0, 0.86)
	var wall_mat := _make_stone_mat(ch["wall_color"], 4.0, 0.90)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = ch["trim_color"]
	trim_mat.roughness = 0.45
	var lcol: Color = ch.get("lantern_color", Color(0.98, 0.45, 0.15))

	var cid := str(ch["id"])
	if cid == "air_temple":
		_build_air_temple_world(fmat, wall_mat, trim_mat, lcol)
	elif cid == "water_tribe":
		_build_water_tribe_world(fmat, wall_mat, trim_mat, lcol)
	elif cid == "ba_sing_se":
		_build_ba_sing_se_world(fmat, wall_mat, trim_mat, lcol)
	elif cid == "fire_nation":
		_build_fire_nation_world(fmat, wall_mat, trim_mat, lcol)
	else:
		_build_republic_city_world(fmat, wall_mat, trim_mat, lcol)
	_build_tactical_compound_extension(fmat, wall_mat, trim_mat, lcol)


# Expands every chapter into a massive multi-zone stronghold: Outer Gate -> Corner Guard Courtyard -> Inner Boss Sanctum!
func _build_tactical_compound_extension(fmat: Material, wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	# Huge seamless northern compound floor (74m wide x 72m deep, from z=-20 to z=-92)
	_add_solid_box(Vector3(0.0, -0.5, -56.0), Vector3(74.0, 1.0, 72.0), fmat)

	# Perimeter fortress walls enclosing the expanded compound so nobody falls out
	_add_solid_box(Vector3(-37.0, 3.0, -56.0), Vector3(2.0, 6.0, 72.0), wall_mat)
	_add_solid_box(Vector3(37.0, 3.0, -56.0), Vector3(2.0, 6.0, 72.0), wall_mat)
	_add_solid_box(Vector3(0.0, 3.5, -92.0), Vector3(76.0, 7.0, 2.5), wall_mat)
	_add_solid_box(Vector3(0.0, 7.2, -92.0), Vector3(76.0, 0.7, 3.2), trim_mat)

	# 1. Grand Fortress Archway Gate at z=-24 separating Outer Approach from Corner Guard Courtyard
	for s in [-1.0, 1.0]:
		_add_solid_box(Vector3(s * 22.0, 3.0, -24.0), Vector3(28.0, 6.0, 2.2), wall_mat)
		_add_solid_cyl(Vector3(s * 8.5, 4.5, -24.0), 0.9, 1.05, 9.0, trim_mat, 12)
	_add_solid_box(Vector3(0.0, 8.8, -24.0), Vector3(22.0, 1.4, 2.8), trim_mat)

	# 2. West & East L-Shaped Corner Guard Bunkers (z=-38, x=±20) where Corner Sentinels take cover!
	for s in [-1.0, 1.0]:
		_add_solid_box(Vector3(s * 18.0, 1.25, -34.0), Vector3(8.5, 2.5, 1.2), wall_mat)
		_add_solid_box(Vector3(s * 18.0, 2.6, -34.0), Vector3(8.8, 0.3, 1.4), trim_mat)
		_add_solid_box(Vector3(s * 14.2, 1.25, -39.0), Vector3(1.2, 2.5, 9.0), wall_mat)
		_add_solid_box(Vector3(s * 14.2, 2.6, -39.0), Vector3(1.4, 0.3, 9.2), trim_mat)

	# 3. Mid-Courtyard Tactical Cover Pillars & Flanking Lanes (z=-46)
	for x_off in [-9.0, 0.0, 9.0]:
		_add_solid_box(Vector3(x_off, 1.5, -47.0), Vector3(2.8, 3.0, 2.4), wall_mat)
		_add_solid_box(Vector3(x_off, 3.1, -47.0), Vector3(3.1, 0.35, 2.7), trim_mat)

	# 4. 4 Corner Watchtowers with glowing nation lanterns
	for tx in [-31.0, 31.0]:
		for tz in [-34.0, -70.0]:
			_add_solid_box(Vector3(tx, 4.5, tz), Vector3(6.5, 9.0, 6.5), wall_mat)
			_add_solid_box(Vector3(tx, 9.3, tz), Vector3(8.2, 0.9, 8.2), trim_mat)
			var beacon := OmniLight3D.new()
			beacon.light_color = lcol
			beacon.light_energy = 2.6
			beacon.omni_range = 22.0
			beacon.position = Vector3(tx, 10.6, tz)
			add_child(beacon)

	# 5. Inner Sanctum Boss Shrine Dais at z=-82
	_add_solid_box(Vector3(0.0, 0.8, -83.0), Vector3(22.0, 1.6, 10.0), wall_mat)
	_add_solid_box(Vector3(0.0, 1.7, -83.0), Vector3(22.4, 0.3, 10.4), trim_mat)
	for sx in [-8.0, 8.0]:
		_add_solid_cyl(Vector3(sx, 5.2, -85.0), 0.75, 0.9, 8.0, trim_mat, 12)
		var sl := OmniLight3D.new()
		sl.light_color = lcol
		sl.light_energy = 3.0
		sl.omni_range = 24.0
		sl.position = Vector3(sx, 7.5, -83.0)
		add_child(sl)

	# 6. Lantern-lined Causeway Pillars leading all the way into the Inner Sanctum
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = lcol.lightened(0.25)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = lcol
	lamp_mat.emission_energy_multiplier = 2.2
	for lz in [-28.0, -42.0, -56.0, -70.0]:
		for s in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.12
			pm.bottom_radius = 0.16
			pm.height = 4.6
			post.mesh = pm
			post.material_override = wall_mat
			post.position = Vector3(s * 11.5, 2.3, lz)
			add_child(post)
			var orb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.34
			sm.height = 0.68
			orb.mesh = sm
			orb.material_override = lamp_mat
			orb.position = Vector3(s * 11.5, 4.75, lz)
			add_child(orb)

	# Add solid tactical cover barricades & flanking walls across every chapter's combat zone
	_add_tactical_barricades(wall_mat, trim_mat)


func _add_tactical_barricades(wall_mat: Material, trim_mat: Material) -> void:
	# Asymmetric waist-high & full-height solid barricades for ducking behind cover & flanking!
	var covers := [
		[Vector3(-9.5, 1.1, 3.0),   Vector3(4.6, 2.2, 1.2), Vector3(0, 18, 0)],
		[Vector3(9.5, 1.1, 3.0),    Vector3(4.6, 2.2, 1.2), Vector3(0, -18, 0)],
		[Vector3(0.0, 1.0, -3.5),   Vector3(5.2, 2.0, 1.2), Vector3(0, 0, 0)],
		[Vector3(-13.5, 1.5, -8.5), Vector3(3.8, 3.0, 1.4), Vector3(0, -25, 0)],
		[Vector3(13.5, 1.5, -8.5),  Vector3(3.8, 3.0, 1.4), Vector3(0, 25, 0)],
	]
	for c in covers:
		_add_solid_box(c[0], c[1], wall_mat, c[2])
		_add_solid_box(c[0] + Vector3(0.0, float(c[1].y) * 0.5 + 0.12, 0.0), Vector3(float(c[1].x) + 0.25, 0.24, float(c[1].z) + 0.25), trim_mat, c[2])


# ---------- CHAPTER 1: SOUTHERN AIR TEMPLE (Floating Mountain Peaks High Above Clouds!) ----------
func _build_air_temple_world(fmat: Material, wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	var cliff_mat := _make_stone_mat(Color(0.32, 0.30, 0.28), 3.0, 0.95)
	var roof_blue := StandardMaterial3D.new()
	roof_blue.albedo_color = Color(0.22, 0.44, 0.66)
	roof_blue.roughness = 0.5

	# Main floating mountain-peak sanctuary platform (radius 28m)
	_add_solid_cyl(Vector3(0.0, -1.0, 0.0), 28.0, 26.0, 2.0, fmat, 24)
	_add_solid_cyl(Vector3(0.0, -16.0, 0.0), 25.0, 5.0, 28.0, cliff_mat, 10)

	# 3 Satellite floating temple peaks connected by solid sky-bridges!
	var peaks := [
		Vector3(0.0, 0.0, -48.0),
		Vector3(-46.0, 0.0, -12.0),
		Vector3(46.0, 0.0, -12.0),
	]
	for p in peaks:
		_add_solid_cyl(p + Vector3(0.0, -1.0, 0.0), 16.0, 14.5, 2.0, fmat, 18)
		_add_solid_cyl(p + Vector3(0.0, -14.0, 0.0), 14.0, 3.0, 24.0, cliff_mat, 8)
		# Multi-tier solid Air Nomad Pagoda on each peak
		for t in 3:
			var w := 8.5 - float(t) * 1.8
			var y := 2.4 + float(t) * 4.8
			_add_solid_box(p + Vector3(0.0, y, 0.0), Vector3(w, 4.2, w), wall_mat)
			var roof := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.5 if t == 2 else w * 0.45
			rm.bottom_radius = w * 0.88
			rm.height = 2.0
			rm.radial_segments = 4
			roof.mesh = rm
			roof.material_override = roof_blue if t % 2 == 0 else trim_mat
			roof.rotation_degrees.y = 45.0
			roof.position = p + Vector3(0.0, y + 2.9, 0.0)
			add_child(roof)

	# Wide solid stone sky-bridges connecting the floating peaks
	_add_solid_box(Vector3(0.0, -0.5, -31.0), Vector3(8.0, 1.0, 16.0), fmat)
	_add_solid_box(Vector3(-4.2, 0.5, -31.0), Vector3(0.6, 1.2, 16.0), trim_mat)
	_add_solid_box(Vector3(4.2, 0.5, -31.0), Vector3(0.6, 1.2, 16.0), trim_mat)

	for sx in [-31.0, 31.0]:
		_add_solid_box(Vector3(sx, -0.5, -6.0), Vector3(16.0, 1.0, 7.5), fmat, Vector3(0.0, -15.0 if sx < 0.0 else 15.0, 0.0))

	# Saffron lantern arches around the sky sanctuary
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.52
		var arch := JapaneseTheme.make_lantern_arch(10.0, 5.8, lcol)
		add_child(arch)
		arch.position = Vector3(sin(a) * 23.0, 0.0, cos(a) * 23.0)
		arch.rotation.y = a

	# Sea of clouds drifting far below the floating Air Temple!
	var clouds := CPUParticles3D.new()
	clouds.amount = 65
	clouds.lifetime = 18.0
	clouds.preprocess = 9.0
	clouds.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	clouds.emission_box_extents = Vector3(90.0, 3.0, 90.0)
	clouds.direction = Vector3(1.0, 0.0, 0.2)
	clouds.spread = 10.0
	clouds.gravity = Vector3.ZERO
	clouds.initial_velocity_min = 1.5
	clouds.initial_velocity_max = 3.2
	var csp := SphereMesh.new()
	csp.radius = 8.5
	csp.height = 4.2
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.albedo_color = Color(0.68, 0.76, 0.90, 0.28)
	csp.material = cmat
	clouds.mesh = csp
	clouds.position = Vector3(0.0, -14.0, 0.0)
	add_child(clouds)


# ---------- CHAPTER 2: NORTHERN WATER TRIBE (Glacier Ice Bridges Over Dark Arctic Sea) ----------
func _build_water_tribe_world(fmat: Material, _wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	var ice_mat := StandardMaterial3D.new()
	ice_mat.albedo_color = Color(0.64, 0.88, 1.0, 0.86)
	ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice_mat.roughness = 0.08
	ice_mat.emission_enabled = true
	ice_mat.emission = Color(0.18, 0.52, 0.88)
	ice_mat.emission_energy_multiplier = 0.22

	# Dark moonlit Arctic ocean below
	var sea := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(260.0, 0.5, 260.0)
	sea.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.04, 0.12, 0.24)
	smat.roughness = 0.12
	smat.metallic = 0.25
	sea.material_override = smat
	sea.position = Vector3(0.0, -2.5, 0.0)
	add_child(sea)

	# Main snow-and-ice combat plaza (68m x 68m) + Northern Ice Palace platform connected by wide ice bridge
	_add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(64.0, 1.0, 58.0), fmat)
	_add_solid_box(Vector3(0.0, -0.5, -42.0), Vector3(14.0, 1.0, 26.0), ice_mat)
	_add_solid_box(Vector3(0.0, -0.5, -68.0), Vector3(44.0, 1.0, 28.0), fmat)

	# Solid sculpted glacier walls & ice palace towers
	for sx in [-32.5, 32.5]:
		_add_solid_box(Vector3(sx, 3.0, 0.0), Vector3(2.0, 6.0, 60.0), ice_mat)
	for x in [-18.0, -8.0, 8.0, 18.0]:
		_add_solid_cyl(Vector3(x, 6.5, -76.0), 0.8, 3.6, 13.0, ice_mat, 6)
	_add_solid_box(Vector3(0.0, 11.0, -76.0), Vector3(22.0, 1.8, 3.5), trim_mat)

	# Solid low ice cover barriers inside the arena
	for pos in [Vector3(-12.0, 1.2, -6.0), Vector3(12.0, 1.2, -6.0)]:
		_add_solid_box(pos, Vector3(5.0, 2.4, 1.4), ice_mat)

	# Spirit-cyan lantern arches
	for i in 6:
		var a := TAU * float(i) / 6.0
		var arch := JapaneseTheme.make_lantern_arch(12.0, 6.0, lcol)
		add_child(arch)
		arch.position = Vector3(sin(a) * 26.0, 0.0, cos(a) * 24.0)
		arch.rotation.y = a

	# Gentle Arctic snowfall
	var snow := CPUParticles3D.new()
	snow.amount = 90
	snow.lifetime = 8.0
	snow.preprocess = 4.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(36.0, 4.0, 36.0)
	snow.direction = Vector3(0.15, -1.0, 0.1)
	snow.spread = 20.0
	snow.gravity = Vector3(0.0, -1.2, 0.0)
	var sp := SphereMesh.new()
	sp.radius = 0.08
	sp.height = 0.16
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.92, 0.96, 1.0)
	sp.material = pmat
	snow.mesh = sp
	snow.position = Vector3(0.0, 14.0, 0.0)
	add_child(snow)


# ---------- CHAPTER 3: BA SING SE (Stepped Earth Kingdom Terraces & Solid Ramparts) ----------
func _build_ba_sing_se_world(fmat: Material, wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	# Wide carved Earth Kingdom stone courtyard (90m x 90m)
	_add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(92.0, 1.0, 92.0), fmat)

	# Raised upper Earth Palace terrace (+2.6m) with wide solid ramps on left & right!
	_add_solid_box(Vector3(0.0, 1.3, -30.0), Vector3(52.0, 2.6, 20.0), fmat)
	for sx in [-14.0, 14.0]:
		_add_solid_box(Vector3(sx, 0.8, -16.5), Vector3(9.0, 1.0, 10.0), fmat, Vector3(16.0, 0.0, 0.0))

	# Towering SOLID Ba Sing Se outer walls (impossible to walk through!)
	for x in [-34.0, -17.0, 0.0, 17.0, 34.0]:
		_add_solid_box(Vector3(x, 7.5, -46.0), Vector3(16.5, 15.0, 4.0), wall_mat)
		_add_solid_box(Vector3(x, 15.6, -46.0), Vector3(17.5, 1.4, 5.4), trim_mat)
	_add_solid_box(Vector3(-46.5, 5.0, 0.0), Vector3(3.0, 10.0, 94.0), wall_mat)
	_add_solid_box(Vector3(46.5, 5.0, 0.0), Vector3(3.0, 10.0, 94.0), wall_mat)
	_add_solid_box(Vector3(0.0, 5.0, 46.5), Vector3(94.0, 10.0, 3.0), wall_mat)

	# Solid jade-trimmed stone cover pillars in the courtyard
	for pos in [Vector3(-15.0, 2.5, -2.0), Vector3(15.0, 2.5, -2.0), Vector3(-15.0, 2.5, 14.0), Vector3(15.0, 2.5, 14.0)]:
		_add_solid_cyl(pos, 1.3, 1.5, 5.0, wall_mat, 8)
		_add_solid_box(pos + Vector3(0.0, 2.7, 0.0), Vector3(3.2, 0.5, 3.2), trim_mat)

	# Warm festival Chinese lantern arches
	for i in 8:
		var a := TAU * float(i) / 8.0
		var arch := JapaneseTheme.make_lantern_arch(14.0, 6.4, lcol)
		add_child(arch)
		arch.position = Vector3(sin(a) * 32.0, 0.0, cos(a) * 32.0)
		arch.rotation.y = a

	# Rolling Earth Kingdom green hills, Wulong Forest stone spires & real boulder clusters!
	var hill_mat := _make_stone_mat(Color(0.24, 0.36, 0.20), 6.0, 0.94)
	var cliff_mat := _make_stone_mat(Color(0.42, 0.36, 0.28), 4.0, 0.92)
	var hills := [
		[Vector3(-30.0, 0.0, -24.0), 15.0, 5.5],
		[Vector3(30.0, 0.0, -24.0),  16.0, 6.0],
		[Vector3(-34.0, 0.0, 22.0),  14.0, 4.8],
		[Vector3(34.0, 0.0, 22.0),   14.0, 5.2],
		[Vector3(-68.0, 0.0, -56.0), 32.0, 18.0],
		[Vector3(68.0, 0.0, -56.0),  34.0, 20.0],
		[Vector3(0.0, 0.0, -76.0),   40.0, 22.0],
	]
	for hl in hills:
		var r: float = float(hl[1])
		var h: float = float(hl[2])
		var p: Vector3 = hl[0]
		_add_solid_cyl(Vector3(p.x, h * 0.25, p.z), r * 0.45, r, h * 0.5, hill_mat, 14)
		_add_solid_cyl(Vector3(p.x, h * 0.65, p.z), r * 0.18, r * 0.48, h * 0.4, hill_mat, 12)

	# Iconic Avatar Wulong-Forest monolithic rock pillars rising around the outer valley
	for sp_pos in [
		Vector3(-56.0, 14.0, -18.0), Vector3(58.0, 16.0, -14.0),
		Vector3(-54.0, 12.0, 24.0),  Vector3(56.0, 13.0, 26.0),
	]:
		_add_solid_cyl(sp_pos, 3.2, 5.4, sp_pos.y * 2.0, cliff_mat, 7)

	# Scatter real textured Earth Kingdom rock boulders around the hills
	if Fx.rock_scenes.size() > 0:
		for bp in [
			Vector3(-22.0, 0.0, -18.0), Vector3(22.0, 0.0, -18.0),
			Vector3(-26.0, 0.0, 8.0),   Vector3(26.0, 0.0, 8.0),
			Vector3(-18.0, 0.0, 26.0),  Vector3(18.0, 0.0, 26.0),
		]:
			var rock := Fx.make_rock(Fx.rock_scenes[randi() % Fx.rock_scenes.size()], randf_range(2.6, 4.2), randf_range(0.9, 1.4))
			add_child(rock)
			rock.position = bp
			rock.rotation.y = randf() * TAU


# ---------- CHAPTER 4: FIRE NATION CAPITAL (Volcanic Obsidian Arena & Molten Lava Caldera) ----------
func _build_fire_nation_world(fmat: Material, wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	# Glowing molten lava caldera floor below!
	var lava := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(260.0, 0.5, 260.0)
	lava.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(0.92, 0.24, 0.05)
	lava.material_override = lmat
	lava.position = Vector3(0.0, -3.0, 0.0)
	add_child(lava)

	# Dark volcanic obsidian Royal Agni Kai arena plateau (74m x 74m)
	_add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(74.0, 1.0, 74.0), fmat)
	# Solid obsidian curb walls around the lava edge so you don't accidentally slide off
	for side in [
		[Vector3(0.0, 0.7, -37.2), Vector3(75.0, 1.4, 1.2)],
		[Vector3(0.0, 0.7, 37.2),  Vector3(75.0, 1.4, 1.2)],
		[Vector3(-37.2, 0.7, 0.0), Vector3(1.2, 1.4, 75.0)],
		[Vector3(37.2, 0.7, 0.0),  Vector3(1.2, 1.4, 75.0)],
	]:
		_add_solid_box(side[0], side[1], wall_mat)

	# Stepped solid obsidian royal throne staircase at the north end
	for s in 4:
		_add_solid_box(Vector3(0.0, 0.4 + float(s) * 0.7, -26.0 - float(s) * 2.5), Vector3(26.0, 0.7, 3.0), wall_mat)
	_add_solid_box(Vector3(0.0, 7.0, -40.0), Vector3(28.0, 14.0, 10.0), wall_mat)
	_add_solid_box(Vector3(0.0, 14.8, -40.0), Vector3(32.0, 1.6, 12.0), trim_mat)

	# Towering crimson Torii gate & imperial crimson lanterns
	var gate := JapaneseTheme._make_torii_gate()
	add_child(gate)
	gate.position = Vector3(0.0, 0.0, -22.0)
	gate.scale = Vector3.ONE * 1.45

	for i in 8:
		var a := TAU * float(i) / 8.0
		var arch := JapaneseTheme.make_lantern_arch(13.0, 6.2, lcol)
		add_child(arch)
		arch.position = Vector3(sin(a) * 31.0, 0.0, cos(a) * 31.0)
		arch.rotation.y = a

	# Rising volcanic fire embers!
	var embers := CPUParticles3D.new()
	embers.amount = 75
	embers.lifetime = 5.0
	embers.preprocess = 2.5
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(44.0, 1.0, 44.0)
	embers.direction = Vector3(0.1, 1.0, 0.0)
	embers.spread = 22.0
	embers.gravity = Vector3(0.0, 0.6, 0.0)
	embers.initial_velocity_min = 1.6
	embers.initial_velocity_max = 3.5
	var esp := SphereMesh.new()
	esp.radius = 0.07
	esp.height = 0.14
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(1.0, 0.55, 0.12)
	esp.material = emat
	embers.mesh = esp
	embers.position = Vector3(0.0, -1.5, 0.0)
	add_child(embers)


# ---------- CHAPTER 5: REPUBLIC CITY (Moonlit Harbor Promenade & Art-Deco Skyline) ----------
func _build_republic_city_world(fmat: Material, wall_mat: Material, trim_mat: Material, lcol: Color) -> void:
	# Moonlit bay water surrounding the harbor promenade
	var bay := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(260.0, 0.5, 260.0)
	bay.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.05, 0.10, 0.20)
	bmat.roughness = 0.12
	bay.material_override = bmat
	bay.position = Vector3(0.0, -2.2, 0.0)
	add_child(bay)

	# Grand Republic City Harbor Promenade (84m x 84m) with solid stone railings
	_add_solid_box(Vector3(0.0, -0.5, 0.0), Vector3(84.0, 1.0, 84.0), fmat)
	for side in [
		[Vector3(0.0, 0.6, -42.2), Vector3(85.0, 1.2, 1.0)],
		[Vector3(0.0, 0.6, 42.2),  Vector3(85.0, 1.2, 1.0)],
		[Vector3(-42.2, 0.6, 0.0), Vector3(1.0, 1.2, 85.0)],
		[Vector3(42.2, 0.6, 0.0),  Vector3(1.0, 1.2, 85.0)],
	]:
		_add_solid_box(side[0], side[1], wall_mat)

	# Solid Art-Deco golden-topped pillars on the plaza
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.88, 0.72, 0.28)
	gold.metallic = 0.55
	gold.roughness = 0.35
	for pos in [Vector3(-18.0, 3.0, -14.0), Vector3(18.0, 3.0, -14.0), Vector3(-18.0, 3.0, 14.0), Vector3(18.0, 3.0, 14.0)]:
		_add_solid_cyl(pos, 1.2, 1.4, 6.0, wall_mat, 10)
		_add_solid_cyl(pos + Vector3(0.0, 3.4, 0.0), 0.3, 1.5, 1.4, gold, 10)

	# Distant illuminated Republic City Art-Deco skyline towers across the bay
	var towers := [
		Vector3(-44, 18, -68), Vector3(-22, 24, -74), Vector3(0, 30, -78),
		Vector3(22, 22, -74), Vector3(44, 17, -68),
	]
	for tpos in towers:
		var t := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(10.0, tpos.y * 2.0, 10.0)
		t.mesh = tbm
		t.material_override = wall_mat
		t.position = tpos
		add_child(t)
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 4.5
		dm.height = 6.5
		dome.mesh = dm
		dome.material_override = gold
		dome.position = Vector3(tpos.x, tpos.y * 2.0, tpos.z)
		add_child(dome)

	# Golden harbor lantern arches
	for i in 8:
		var a := TAU * float(i) / 8.0
		var arch := JapaneseTheme.make_lantern_arch(14.0, 6.4, lcol)
		add_child(arch)
		arch.position = Vector3(sin(a) * 32.0, 0.0, cos(a) * 32.0)
		arch.rotation.y = a


func _build_giant_spirit_tree(pos: Vector3, idx: int) -> void:
	var tree := Node3D.new()
	tree.position = pos
	add_child(tree)

	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.28, 0.20, 0.14)
	bark.roughness = 0.92

	var leaf_col := Color(0.46, 0.30, 0.78) if idx == 0 else (Color(0.24, 0.62, 0.34) if idx == 1 else Color(0.92, 0.50, 0.65))
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = leaf_col
	leaves.roughness = 0.78

	# Colossal arched roots (you can walk right between them!)
	for i in 5:
		var a := TAU * float(i) / 5.0
		var root := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 2.6
		rm.bottom_radius = 4.2
		rm.height = 18.0
		root.mesh = rm
		root.material_override = bark
		root.position = Vector3(cos(a) * 8.5, 7.5, sin(a) * 8.5)
		root.rotation = Vector3(sin(a) * 0.42, 0.0, -cos(a) * 0.42)
		tree.add_child(root)

	# Massive central trunk
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 5.5
	tm.bottom_radius = 7.2
	tm.height = 24.0
	trunk.mesh = tm
	trunk.material_override = bark
	trunk.position = Vector3(0.0, 18.0, 0.0)
	tree.add_child(trunk)

	# Huge layered Spirit Tree canopy
	var canopy_offsets := [
		[Vector3(0, 32, 0), 22.0, 12.0],
		[Vector3(-14, 29, 6), 15.0, 9.0],
		[Vector3(15, 30, -5), 16.0, 9.5],
		[Vector3(4, 30, 14), 14.0, 8.5],
		[Vector3(-8, 31, -13), 15.0, 9.0],
	]
	for co in canopy_offsets:
		var c := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = float(co[1])
		sp.height = float(co[2]) * 2.0
		c.mesh = sp
		c.material_override = leaves
		c.position = co[0]
		tree.add_child(c)


func _build_floating_islands() -> void:
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.38, 0.35, 0.32)
	rock_mat.roughness = 0.94

	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_color = Color(0.28, 0.56, 0.30)
	grass_mat.roughness = 0.85

	var islands := [
		[Vector3(-36.0, 32.0, -68.0), 1.2],
		[Vector3(14.0, 36.0, -76.0), 1.0],
		[Vector3(72.0, 30.0, -28.0), 1.35],
		[Vector3(-74.0, 34.0, 18.0), 1.1],
	]
	for isl in islands:
		var holder := Node3D.new()
		holder.position = isl[0]
		holder.scale = Vector3.ONE * float(isl[1])
		add_child(holder)

		# Inverted rocky cone
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 7.5
		cm.bottom_radius = 0.6
		cm.height = 14.0
		cm.radial_segments = 7
		cone.mesh = cm
		cone.material_override = rock_mat
		cone.position = Vector3(0.0, -7.0, 0.0)
		holder.add_child(cone)

		# Lush grass plateau on top
		var top := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 7.8
		tm.bottom_radius = 7.5
		tm.height = 1.6
		tm.radial_segments = 7
		top.mesh = tm
		top.material_override = grass_mat
		top.position = Vector3(0.0, 0.5, 0.0)
		holder.add_child(top)

		# Gentle floating bob animation
		var tw := holder.create_tween().set_loops()
		tw.tween_property(holder, "position:y", float(isl[0].y) + 2.2, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(holder, "position:y", float(isl[0].y) - 1.2, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _build_hillside_city(origin: Vector3, roof_mat: Material) -> void:
	# Tiered Avatar-style hillside town climbing up the ridge
	var stucco := StandardMaterial3D.new()
	stucco.albedo_color = Color(0.88, 0.85, 0.80)
	stucco.roughness = 0.82

	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color(0.28, 0.44, 0.26)
	hill_mat.roughness = 0.92

	# Stepped hillside base
	for tier in 4:
		var h := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(36.0, 6.0 + tier * 5.0, 68.0)
		h.mesh = hm
		h.material_override = hill_mat
		h.position = origin + Vector3(-tier * 11.0, (6.0 + tier * 5.0) * 0.5, 0.0)
		add_child(h)

		# Row of houses on each terrace
		for k in 6:
			var z_off := lerpf(-26.0, 26.0, float(k) / 5.0)
			var y_top := 6.0 + tier * 5.0
			var house := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(5.5, 4.2, 5.5)
			house.mesh = b
			house.material_override = stucco
			house.position = origin + Vector3(-tier * 11.0 + 4.0, y_top + 2.1, z_off)
			add_child(house)

			# Warm glowing paper shoji window facing the courtyard
			var win := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.12, 1.5, 2.6)
			win.mesh = wm
			var wmat := StandardMaterial3D.new()
			wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			wmat.albedo_color = Color(1.0, 0.80, 0.42)
			win.material_override = wmat
			win.position = house.position + Vector3(2.78, 0.2, 0.0)
			add_child(win)

			var roof := MeshInstance3D.new()
			var r := CylinderMesh.new()
			r.top_radius = 0.3
			r.bottom_radius = 4.6
			r.height = 2.6
			r.radial_segments = 4
			roof.mesh = r
			roof.material_override = roof_mat
			roof.rotation_degrees.y = 45.0
			roof.position = house.position + Vector3(0.0, 3.3, 0.0)
			add_child(roof)


func _build_distant_waterfall_citadel(pos: Vector3, wall_mat: Material, trim_mat: Material) -> void:
	# Distant cliff fortress + shimmering waterfall plunging down
	var cliff := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(52.0, 26.0, 18.0)
	cliff.mesh = cm
	cliff.material_override = wall_mat
	cliff.position = pos + Vector3(0.0, 13.0, 0.0)
	add_child(cliff)

	var keep := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(24.0, 18.0, 12.0)
	keep.mesh = km
	keep.material_override = trim_mat
	keep.position = pos + Vector3(0.0, 33.0, -1.0)
	add_child(keep)

	# Glowing waterfall sheet
	var wf := MeshInstance3D.new()
	var wfm := BoxMesh.new()
	wfm.size = Vector3(5.5, 25.0, 0.8)
	wf.mesh = wfm
	var wfmat := StandardMaterial3D.new()
	wfmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wfmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wfmat.albedo_color = Color(0.72, 0.90, 1.0, 0.78)
	wf.material_override = wfmat
	wf.position = pos + Vector3(-12.0, 12.5, 9.2)
	add_child(wf)


func _build_air_temple(wall_mat: Material, trim_mat: Material) -> void:
	# Southern Air Temple: soaring multi-tier Air Nomad pagodas & saffron banners
	var roof_blue := StandardMaterial3D.new()
	roof_blue.albedo_color = Color(0.24, 0.42, 0.62)
	roof_blue.roughness = 0.6

	for x in [-22.0, 0.0, 22.0]:
		var tiers := 4 if absf(x) < 1.0 else 3
		for t in tiers:
			var w := 10.0 - float(t) * 1.8
			var y := 2.5 + float(t) * 5.2
			var body := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, 4.4, w)
			body.mesh = bm
			body.material_override = wall_mat
			body.position = Vector3(x, y, -36.0)
			add_child(body)

			var roof := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.6 if t == tiers - 1 else w * 0.45
			rm.bottom_radius = w * 0.85
			rm.height = 2.2
			rm.radial_segments = 4
			roof.mesh = rm
			roof.material_override = roof_blue if t % 2 == 0 else trim_mat
			roof.rotation_degrees.y = 45.0
			roof.position = Vector3(x, y + 3.0, -36.0)
			add_child(roof)

	for sx in [-18.0, 18.0]:
		var b := JapaneseTheme._make_nation_banner(0)
		add_child(b)
		b.position = Vector3(sx, 0.0, -24.0)


func _build_republic_city(wall_mat: Material, trim_mat: Material) -> void:
	# Art-Deco Republic City skyline towers + golden Pro-Bending dome in the background
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.88, 0.72, 0.28)
	gold.metallic = 0.55
	gold.roughness = 0.35

	var towers := [
		Vector3(-28, 12, -36), Vector3(-14, 16, -40), Vector3(0, 19, -42),
		Vector3(15, 15, -39), Vector3(29, 11, -35),
		Vector3(-34, 10, -10), Vector3(34, 11, -12),
	]
	for tpos in towers:
		var t := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(7.0, tpos.y * 2.0, 7.0)
		t.mesh = bm
		t.material_override = wall_mat
		t.position = tpos
		add_child(t)

		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 3.2
		sm.height = 4.5
		dome.mesh = sm
		dome.material_override = gold
		dome.position = Vector3(tpos.x, tpos.y * 2.0, tpos.z)
		add_child(dome)

	# Harbor flags at corners
	for sx in [-18.0, 18.0]:
		for sz in [-18.0, 18.0]:
			var b := JapaneseTheme._make_nation_banner(1 if sx < 0 else 0)
			add_child(b)
			b.position = Vector3(sx, 0.0, sz)


func _build_water_tribe(_wall_mat: Material, trim_mat: Material) -> void:
	# Northern Water Tribe sculpted ice palace arches, glacier spires & Spirit Oasis pillars
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.68, 0.90, 1.0, 0.82)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.08
	ice.emission_enabled = true
	ice.emission = Color(0.24, 0.58, 0.92)
	ice.emission_energy_multiplier = 0.22

	# Grand glacier ice spires along the north side
	for x in [-26.0, -14.0, 0.0, 14.0, 26.0]:
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.4
		cm.bottom_radius = 4.2
		cm.height = 18.0 if absf(x) < 1.0 else 13.0
		cm.radial_segments = 6
		spire.mesh = cm
		spire.material_override = ice
		spire.position = Vector3(x, cm.height * 0.5, -34.0)
		add_child(spire)

	# Glowing ice bridge arch & Water Tribe banners
	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(18.0, 1.6, 3.0)
	arch.mesh = am
	arch.material_override = trim_mat
	arch.position = Vector3(0.0, 11.5, -34.0)
	add_child(arch)

	for sx in [-20.0, 20.0]:
		for sz in [-16.0, 0.0, 16.0]:
			var l := JapaneseTheme._make_stone_lantern()
			add_child(l)
			l.position = Vector3(sx, 0.0, sz)
		var b := JapaneseTheme._make_nation_banner(1)
		add_child(b)
		b.position = Vector3(sx * 0.85, 0.0, -24.0)


func _build_ba_sing_se(wall_mat: Material, trim_mat: Material) -> void:
	# Towering Ba Sing Se outer wall segments + green-tiled Earth Kingdom palace gate
	for x in [-26.0, -13.0, 0.0, 13.0, 26.0]:
		var wall := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(12.5, 14.0, 3.0)
		wall.mesh = bm
		wall.material_override = wall_mat
		wall.position = Vector3(x, 7.0, -28.0)
		add_child(wall)

		var roof := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(13.2, 1.2, 4.2)
		roof.mesh = rm
		roof.material_override = trim_mat
		roof.position = Vector3(x, 14.4, -28.0)
		add_child(roof)

	# Jade palace pillars & stone lanterns along the sides
	for sx in [-20.0, 20.0]:
		for sz in [-14.0, 0.0, 14.0]:
			var l := JapaneseTheme._make_stone_lantern()
			add_child(l)
			l.position = Vector3(sx, 0.0, sz)
	for sx in [-16.0, 16.0]:
		var b := JapaneseTheme._make_nation_banner(2)
		add_child(b)
		b.position = Vector3(sx, 0.0, -20.0)


func _build_fire_nation(_wall_mat: Material, trim_mat: Material) -> void:
	# Royal Fire Nation Torii Gate + obsidian steps + glowing flame braziers
	var gate := JapaneseTheme._make_torii_gate()
	add_child(gate)
	gate.position = Vector3(0.0, 0.0, -22.0)
	gate.scale = Vector3.ONE * 1.45

	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.14, 0.12, 0.14)
	dark.roughness = 0.7

	var palace := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(26.0, 12.0, 8.0)
	palace.mesh = pm
	palace.material_override = dark
	palace.position = Vector3(0.0, 6.0, -34.0)
	add_child(palace)

	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(30.0, 1.6, 10.0)
	roof.mesh = rm
	roof.material_override = trim_mat
	roof.position = Vector3(0.0, 12.6, -34.0)
	add_child(roof)

	# Flame braziers & Fire Nation imperial banners
	for sx in [-19.0, 19.0]:
		for sz in [-14.0, 0.0, 14.0]:
			var l := JapaneseTheme._make_stone_lantern()
			add_child(l)
			l.position = Vector3(sx, 0.0, sz)
		var b := JapaneseTheme._make_nation_banner(3)
		add_child(b)
		b.position = Vector3(sx * 0.85, 0.0, -20.0)


# ---------- Story Mode UI ----------
func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 60
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	# Top objective label (shifted clear of the top-left HP status card!)
	objective_label = UiKit.label(str(CHAPTERS[chapter_idx]["title"]), 19, Color(1.0, 0.92, 0.68))
	objective_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	objective_label.offset_left = 300
	objective_label.offset_right = -24
	objective_label.offset_top = 10
	objective_label.offset_bottom = 42
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(objective_label)

	# Mobile Touch Controls in Story Mode when Touch Mode is enabled
	if GameState.touch_enabled():
		var t_script = load("res://scripts/touch_controls.gd")
		if t_script != null:
			touch = t_script.new()
			touch.set_anchors_preset(Control.PRESET_FULL_RECT)
			touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			touch.process_mode = Node.PROCESS_MODE_ALWAYS
			ui_layer.add_child(touch)

	# Boss Health Bar
	boss_bar_box = VBoxContainer.new()
	boss_bar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	boss_bar_box.offset_top = 48
	boss_bar_box.offset_bottom = 104
	boss_bar_box.offset_left = 260
	boss_bar_box.offset_right = -260
	boss_bar_box.visible = false
	ui_layer.add_child(boss_bar_box)

	boss_name_label = UiKit.label("BOSS", 18, Color(1.0, 0.45, 0.35))
	boss_bar_box.add_child(boss_name_label)

	boss_bar = ProgressBar.new()
	boss_bar.custom_minimum_size = Vector2(360, 22)
	boss_bar.show_percentage = false
	var bbg := StyleBoxFlat.new()
	bbg.bg_color = Color(0.08, 0.06, 0.08, 0.88)
	bbg.set_corner_radius_all(6)
	boss_bar.add_theme_stylebox_override("background", bbg)
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color(0.92, 0.22, 0.18)
	bfill.set_corner_radius_all(6)
	boss_bar.add_theme_stylebox_override("fill", bfill)
	boss_bar_box.add_child(boss_bar)

	# Story Dialogue Card Overlay
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.08, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	ui_layer.add_child(dim)
	story_panel = dim

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(680, 290)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.09, 0.11, 0.17, 0.96)
	cst.set_corner_radius_all(14)
	cst.border_color = Color(0.95, 0.78, 0.38, 0.8)
	cst.set_border_width_all(3)
	cst.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", cst)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	story_title = UiKit.label("", 34, Color(1.0, 0.84, 0.36))
	vb.add_child(story_title)

	story_body = UiKit.label("", 20, Color(0.92, 0.94, 0.98))
	story_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(story_body)

	story_btn = UiKit.button("CONTINUE", _on_story_continue, Color(0.76, 0.20, 0.14), Vector2(280, 58), 24)
	var btn_center := CenterContainer.new()
	btn_center.add_child(story_btn)
	vb.add_child(btn_center)

	# Pause Overlay
	var pdim := ColorRect.new()
	pdim.color = Color(0, 0, 0, 0.7)
	pdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pdim.visible = false
	ui_layer.add_child(pdim)
	pause_panel = pdim
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pdim.add_child(pc)
	var pbox := VBoxContainer.new()
	pbox.add_theme_constant_override("separation", 14)
	pc.add_child(pbox)
	pbox.add_child(UiKit.label("STORY PAUSED", 52, Color(1.0, 0.8, 0.3)))
	pbox.add_child(UiKit.button("Resume", _toggle_pause))
	pbox.add_child(UiKit.button("Restart Chapter", _retry_chapter))
	pbox.add_child(UiKit.button("Main Menu", _go_menu))


func _show_story_card(title: String, body: String, btn_text: String, cb: Callable) -> void:
	_paused_for_story = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	story_title.text = title
	story_body.text = body
	story_btn.text = btn_text
	story_cb = cb
	story_panel.visible = true


func _on_story_continue() -> void:
	story_panel.visible = false
	_paused_for_story = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if story_cb.is_valid():
		var cb := story_cb
		story_cb = Callable()
		cb.call()


func _show_end_card(title: String, body: String, won: bool) -> void:
	_paused_for_story = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(c)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	c.add_child(vb)
	vb.add_child(UiKit.label(title, 54, Color(0.45, 0.95, 0.55) if won else Color(1.0, 0.35, 0.32)))
	var bl := UiKit.label(body, 22, Color(0.95, 0.95, 0.98))
	bl.custom_minimum_size = Vector2(640, 0)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(bl)
	if won and chapter_idx + 1 < CHAPTERS.size():
		vb.add_child(UiKit.button("NEXT CHAPTER  →", _next_chapter, Color(0.22, 0.58, 0.34), Vector2(340, 68), 26))
	vb.add_child(UiKit.button("Retry Chapter", _retry_chapter))
	vb.add_child(UiKit.button("Main Menu", _go_menu, Color(0.25, 0.25, 0.3)))


func _next_chapter() -> void:
	get_tree().paused = false
	GameState.story_chapter = chapter_idx + 1
	get_tree().change_scene_to_file(GameState.STORY_PATH)


func _retry_chapter() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(GameState.STORY_PATH)


func _go_menu() -> void:
	get_tree().paused = false
	MatchManager.go_menu("title")
