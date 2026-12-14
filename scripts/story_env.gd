class_name StoryEnv
extends RefCounted

# High-craft East Asian / Avatar Story World Architect
# Combines real 3D photogrammetry cliffs & boulders (assets/rocks/), procedural carved flagstone & water shaders,
# multi-tier illuminated pagodas, curved Torii archways, stone balustrades, hanging Chinese lanterns & gnarled trees.

static var _cliff_scene: PackedScene = null
static var _boulder_scene: PackedScene = null
static var _monolith_scene: PackedScene = null
static var _marble_scene: PackedScene = null


static func _load_rock_assets() -> void:
	if _cliff_scene == null and ResourceLoader.exists("res://assets/rocks/namaqualand_cliff_02_1k.gltf"):
		_cliff_scene = load("res://assets/rocks/namaqualand_cliff_02_1k.gltf")
	if _boulder_scene == null and ResourceLoader.exists("res://assets/rocks/scene.gltf"):
		_boulder_scene = load("res://assets/rocks/scene.gltf")
	if _monolith_scene == null and ResourceLoader.exists("res://assets/rocks/big_rock_1b/scene.gltf"):
		_monolith_scene = load("res://assets/rocks/big_rock_1b/scene.gltf")
	if _marble_scene == null and ResourceLoader.exists("res://assets/rocks/marble_rock_03_1k.gltf"):
		_marble_scene = load("res://assets/rocks/marble_rock_03_1k.gltf")


static func _flagstone_mat(col_a: Color, col_b: Color, grout: Color, crevice: Color, tile_scale := 0.36, rough := 0.76) -> Material:
	if ResourceLoader.exists("res://scripts/temple_stone.gdshader"):
		var sh: Shader = load("res://scripts/temple_stone.gdshader")
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("tile_color_a", col_a)
			sm.set_shader_parameter("tile_color_b", col_b)
			sm.set_shader_parameter("grout_color", grout)
			sm.set_shader_parameter("crevice_tint", crevice)
			sm.set_shader_parameter("tile_scale", tile_scale)
			sm.set_shader_parameter("rough_base", rough)
			return sm
	var m := StandardMaterial3D.new()
	m.albedo_color = col_a
	m.roughness = rough
	return m


static func _water_mat(deep: Color, shallow: Color, spec: Color, spd := 0.85) -> Material:
	if ResourceLoader.exists("res://scripts/spirit_water.gdshader"):
		var sh: Shader = load("res://scripts/spirit_water.gdshader")
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("deep_col", deep)
			sm.set_shader_parameter("shallow_col", shallow)
			sm.set_shader_parameter("moon_spec", spec)
			sm.set_shader_parameter("wave_speed", spd)
			return sm
	var m := StandardMaterial3D.new()
	m.albedo_color = deep
	m.roughness = 0.15
	return m


static func _std_mat(col: Color, rough := 0.72, metal := 0.0, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


static func _solid_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> StaticBody3D:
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
	parent.add_child(sb)
	return sb


static func _make_staircase(parent: Node3D, bottom_center: Vector3, width: float, rise_h: float, run_l: float, rot_y_deg: float, step_mat: Material, rail_mat: Material, lantern_col := Color.BLACK) -> Node3D:
	# Carved multi-step visual staircase + smooth invisible sloped collision ramp so CharacterBody3D sprints/surfs up & down seamlessly!
	var root := Node3D.new()
	root.position = bottom_center
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	var steps := clampi(int(round(rise_h / 0.28)), 8, 22)
	var step_h := rise_h / float(steps)
	var step_d := run_l / float(steps)
	for i in steps:
		var h := step_h * float(i + 1)
		var z := -step_d * (float(i) + 0.5)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, h, step_d + 0.04)
		mi.mesh = bm
		mi.material_override = step_mat
		mi.position = Vector3(0.0, h * 0.5, z)
		root.add_child(mi)

	# Smooth sloped collision ramp flush with the step noses (no snagging!)
	var hyp := sqrt(rise_h * rise_h + run_l * run_l)
	var ang := atan2(rise_h, run_l)
	var ramp_sb := StaticBody3D.new()
	ramp_sb.collision_layer = 1
	ramp_sb.collision_mask = 0
	var ramp_cs := CollisionShape3D.new()
	var ramp_bx := BoxShape3D.new()
	ramp_bx.size = Vector3(width, 0.40, hyp + 0.35)
	ramp_cs.shape = ramp_bx
	ramp_sb.add_child(ramp_cs)
	var mid := Vector3(0.0, rise_h * 0.5, -run_l * 0.5) - Vector3(0.0, cos(ang), sin(ang)) * 0.20
	ramp_sb.position = mid
	ramp_sb.rotation.x = ang
	root.add_child(ramp_sb)

	# Carved sloped side cheeks / stone balustrades along both sides of the stairs
	for s_val in [-1.0, 1.0]:
		var s: float = float(s_val)
		var side_x: float = s * (width * 0.5 + 0.38)
		var wall_sb := StaticBody3D.new()
		wall_sb.collision_layer = 1
		wall_sb.collision_mask = 0
		var wcs := CollisionShape3D.new()
		var wbx := BoxShape3D.new()
		wbx.size = Vector3(0.76, 1.25, hyp + 0.4)
		wcs.shape = wbx
		wall_sb.add_child(wcs)
		var wmi := MeshInstance3D.new()
		var wbm := BoxMesh.new()
		wbm.size = Vector3(0.76, 1.25, hyp + 0.4)
		wmi.mesh = wbm
		wmi.material_override = rail_mat
		wall_sb.add_child(wmi)
		wall_sb.position = Vector3(side_x, rise_h * 0.5 + 0.35, -run_l * 0.5)
		wall_sb.rotation.x = ang
		root.add_child(wall_sb)

		# Carved bottom & top newel pillars
		_solid_box(root, Vector3(side_x, 0.85, 0.2), Vector3(0.95, 1.7, 0.95), rail_mat)
		_solid_box(root, Vector3(side_x, rise_h + 0.85, -run_l - 0.2), Vector3(0.95, 1.7, 0.95), rail_mat)
		if lantern_col.a > 0.0 and lantern_col != Color.BLACK:
			var lant_top := JapaneseTheme.make_chinese_lantern(lantern_col, false)
			lant_top.position = Vector3(side_x, rise_h + 2.25, -run_l - 0.2)
			root.add_child(lant_top)
	return root


static func _solid_cyl(parent: Node3D, pos: Vector3, top_r: float, bot_r: float, height: float, mat: Material, segs := 14) -> StaticBody3D:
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
	parent.add_child(sb)
	return sb


static func _place_rock_prop(parent: Node3D, scene: PackedScene, pos: Vector3, width: float, h_mult := 1.0, rot_y := 0.0, with_collision := true, tint_mat: Material = null) -> Node3D:
	if scene == null:
		return null
	var rock := Fx.make_rock(scene, width, h_mult)
	if tint_mat != null:
		for m in rock.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi != null:
				mi.material_override = tint_mat
	var h: float = float(rock.get_meta("h", width))
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	root.add_child(rock)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = width * 0.42
		cy.height = maxf(h, 1.2)
		cs.shape = cy
		cs.position.y = h * 0.48
		sb.add_child(cs)
		root.add_child(sb)
	parent.add_child(root)
	return root


static func _make_pagoda(parent: Node3D, pos: Vector3, tiers: int, base_w: float, roof_mat: Material, wood_mat: Material, stone_mat: Material, window_mat: Material, rot_y := 0.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	parent.add_child(root)

	# Carved stone plinth
	_solid_box(root, Vector3(0.0, 0.9, 0.0), Vector3(base_w * 1.18, 1.8, base_w * 1.18), stone_mat)
	_solid_box(root, Vector3(0.0, 1.9, 0.0), Vector3(base_w * 1.08, 0.25, base_w * 1.08), roof_mat)

	var y := 2.0
	for t in tiers:
		var shrink := pow(0.78, float(t))
		var w := base_w * shrink
		var h := 4.4 * pow(0.86, float(t))

		# Warm glowing shoji-screen inner core
		var core := MeshInstance3D.new()
		var cbm := BoxMesh.new()
		cbm.size = Vector3(w * 0.78, h, w * 0.78)
		core.mesh = cbm
		core.material_override = window_mat
		core.position.y = y + h * 0.5
		root.add_child(core)

		# 4 lacquered corner pillars
		var off := w * 0.42
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var col := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.22 * shrink
				cm.bottom_radius = 0.26 * shrink
				cm.height = h
				cm.radial_segments = 10
				col.mesh = cm
				col.material_override = wood_mat
				col.position = Vector3(sx * off, y + h * 0.5, sz * off)
				root.add_child(col)

		# Sculpted flared East Asian pitched roof (4-sided pyramid eaves)
		var roof := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = w * 0.16
		rm.bottom_radius = w * 0.96
		rm.height = 1.9 * shrink
		rm.radial_segments = 4
		roof.mesh = rm
		roof.material_override = roof_mat
		roof.rotation_degrees.y = 45.0
		roof.position.y = y + h + 0.85 * shrink
		root.add_child(roof)

		# Secondary upturned eave lip
		var lip := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = w * 0.86
		lm.bottom_radius = w * 1.02
		lm.height = 0.28 * shrink
		lm.radial_segments = 4
		lip.mesh = lm
		lip.material_override = roof_mat
		lip.rotation_degrees.y = 45.0
		lip.position.y = y + h + 0.12
		root.add_child(lip)

		y += h + 1.55 * shrink

	# Golden spire finial
	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.04
	sm.bottom_radius = 0.24
	sm.height = 3.2
	sm.radial_segments = 10
	spire.mesh = sm
	spire.material_override = _std_mat(Color(0.95, 0.78, 0.28), 0.28, 0.75)
	spire.position.y = y + 1.4
	root.add_child(spire)


static func _make_torii_arch(parent: Node3D, pos: Vector3, span: float, height: float, pillar_mat: Material, roof_mat: Material, stone_mat: Material, lantern_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var half := span * 0.5
	for s in [-1.0, 1.0]:
		_solid_cyl(root, Vector3(s * half, 0.65, 0.0), 0.72, 0.92, 1.3, stone_mat, 10)
		_solid_cyl(root, Vector3(s * half, height * 0.5 + 0.5, 0.0), 0.44, 0.56, height, pillar_mat, 12)
		# Hanging glowing Chinese paper lantern under each side of the gate!
		var lant := JapaneseTheme.make_chinese_lantern(lantern_col, true)
		lant.position = Vector3(s * (half - 2.1), height - 1.4, 0.0)
		root.add_child(lant)

	# Lower tie beam (nuki)
	_solid_box(root, Vector3(0.0, height - 1.2, 0.0), Vector3(span + 3.2, 0.55, 0.6), pillar_mat)
	# Upper curved lintel (kasagi) + overhanging dark roof cap
	_solid_box(root, Vector3(0.0, height + 0.35, 0.0), Vector3(span + 4.8, 0.75, 1.15), pillar_mat)
	_solid_box(root, Vector3(0.0, height + 0.92, 0.0), Vector3(span + 5.6, 0.48, 1.75), roof_mat)
	# Upturned wing tips on both ends of the Torii
	for s in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(2.4, 0.42, 1.65)
		wing.mesh = wm
		wing.material_override = roof_mat
		wing.position = Vector3(s * (half + 3.4), height + 1.25, 0.0)
		wing.rotation_degrees.z = s * 16.0
		root.add_child(wing)


static func _make_balustrade(parent: Node3D, a: Vector3, b: Vector3, stone_mat: Material, cap_mat: Material) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.5:
		return
	var mid := (a + b) * 0.5
	var yaw := atan2(d.x, d.z)

	# Invisible low solid collider so movement & projectiles respect the stone railing
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.75, 1.65, length)
	cs.shape = bx
	sb.add_child(cs)
	sb.position = mid + Vector3(0.0, 0.82, 0.0)
	sb.rotation.y = yaw
	parent.add_child(sb)

	# Bottom curb + top carved rail
	var curb := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.68, 0.42, length)
	curb.mesh = cm
	curb.material_override = stone_mat
	curb.position.y = -0.60
	sb.add_child(curb)

	var rail := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.56, 0.24, length)
	rail.mesh = rm
	rail.material_override = cap_mat
	rail.position.y = 0.62
	sb.add_child(rail)

	# Carved lotus posts along the length
	var count := maxi(int(length / 3.2), 2)
	for i in count + 1:
		var z := lerpf(-length * 0.5, length * 0.5, float(i) / float(count))
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.58, 1.55, 0.58)
		post.mesh = pm
		post.material_override = stone_mat
		post.position = Vector3(0.0, -0.02, z)
		sb.add_child(post)
		var lotus := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.26
		lm.height = 0.44
		lotus.mesh = lm
		lotus.material_override = cap_mat
		lotus.position = Vector3(0.0, 0.88, z)
		sb.add_child(lotus)


static func _make_lantern_post(parent: Node3D, pos: Vector3, wood_mat: Material, lantern_col: Color, with_light := true) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.10
	pm.bottom_radius = 0.14
	pm.height = 4.6
	pm.radial_segments = 8
	pole.mesh = pm
	pole.material_override = wood_mat
	pole.position.y = 2.3
	root.add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.15, 0.14, 0.14)
	arm.mesh = am
	arm.material_override = wood_mat
	arm.position = Vector3(0.45, 4.45, 0.0)
	root.add_child(arm)

	var lant := JapaneseTheme.make_chinese_lantern(lantern_col, with_light)
	lant.position = Vector3(0.92, 3.72, 0.0)
	root.add_child(lant)


static func _make_brazier(parent: Node3D, pos: Vector3, stone_mat: Material, flame_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	_solid_cyl(root, Vector3(0.0, 0.65, 0.0), 0.72, 0.48, 1.3, stone_mat, 10)
	var ember := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.45
	em.height = 0.65
	ember.mesh = em
	ember.material_override = _std_mat(flame_col, 0.2, 0.0, flame_col, 3.2)
	ember.position.y = 1.48
	root.add_child(ember)

	var light := OmniLight3D.new()
	light.light_color = flame_col
	light.light_energy = 2.4
	light.omni_range = 16.0
	light.position.y = 2.0
	root.add_child(light)


static func _make_tree(parent: Node3D, pos: Vector3, foliage_col: Color, scale_mult := 1.0) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_mult
	root.rotation_degrees.y = randf() * 360.0
	parent.add_child(root)

	var bark := _std_mat(Color(0.20, 0.13, 0.09), 0.92)
	var leaf := _std_mat(foliage_col, 0.80)

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.24
	tm.bottom_radius = 0.52
	tm.height = 5.4
	tm.radial_segments = 8
	trunk.mesh = tm
	trunk.material_override = bark
	trunk.position = Vector3(0.0, 2.6, 0.0)
	trunk.rotation_degrees = Vector3(4.0, 0.0, 7.0)
	root.add_child(trunk)

	for i in 5:
		var ang := TAU * float(i) / 5.0
		var b := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.08
		bm.bottom_radius = 0.18
		bm.height = 3.2
		bm.radial_segments = 6
		b.mesh = bm
		b.material_override = bark
		b.position = Vector3(cos(ang) * 1.1, 4.9 + float(i % 2) * 0.4, sin(ang) * 1.1)
		b.rotation_degrees = Vector3(sin(ang) * 42.0, 0.0, -cos(ang) * 42.0)
		root.add_child(b)

		var can := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(1.65, 2.35)
		sm.height = sm.radius * 1.15
		sm.radial_segments = 10
		sm.rings = 6
		can.mesh = sm
		can.material_override = leaf
		can.position = Vector3(cos(ang) * 2.2, 6.2 + randf_range(-0.3, 0.8), sin(ang) * 2.2)
		root.add_child(can)


# Returns the exact floor height of the 3-tier Story stronghold for any Z coordinate
static func tier_y(z: float) -> float:
	if z >= -36.0:
		return 0.0
	if z > -48.0:
		return lerpf(0.0, 4.2, (-36.0 - z) / 12.0)
	if z >= -116.0:
		return 4.2
	if z > -128.0:
		return lerpf(4.2, 8.4, (-116.0 - z) / 12.0)
	return 8.4


# ---------- Main Entrypoint: Builds a Complete, Handcrafted 3-Tier Multi-Level Nation Stronghold ----------
static func build_chapter(parent: Node3D, ch: Dictionary, chapter_idx: int) -> void:
	_load_rock_assets()

	var cid := str(ch.get("id", "air_temple"))
	var default_day := (cid == "air_temple" or cid == "ba_sing_se")
	var is_day := GameState.is_daytime(default_day)

	var sun := DirectionalLight3D.new()
	if is_day:
		sun.rotation_degrees = Vector3(-42.0, 34.0, 0.0)
		sun.light_color = Color(1.0, 0.95, 0.86) if cid != "fire_nation" else Color(1.0, 0.72, 0.44)
		sun.light_energy = 1.32
	else:
		sun.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
		sun.light_color = Color(0.76, 0.86, 1.0)
		sun.light_energy = 0.82
	sun.shadow_enabled = true
	parent.add_child(sun)

	JapaneseTheme.apply_sky_lighting(parent, Vector3(0.0, 4.0, -60.0), chapter_idx, is_day)

	var lcol: Color = ch.get("lantern_color", Color(1.0, 0.68, 0.22))
	Fx.ground_crater_color = ch.get("floor_color", Color(0.46, 0.42, 0.36))

	# Nation-specific material palettes (rich carved stone, lacquer wood, glazed tile roofs, warm shoji windows)
	var floor_mat: Material
	var wall_mat: Material
	var roof_mat: Material
	var wood_mat: Material
	var water_mat: Material
	var foliage_col: Color
	var rock_tint: Material = null

	match cid:
		"air_temple":
			floor_mat = _flagstone_mat(Color(0.46, 0.42, 0.36), Color(0.35, 0.32, 0.28), Color(0.14, 0.13, 0.11), Color(0.18, 0.30, 0.16), 0.36, 0.78)
			wall_mat = _flagstone_mat(Color(0.42, 0.38, 0.33), Color(0.32, 0.29, 0.25), Color(0.12, 0.11, 0.10), Color(0.18, 0.28, 0.16), 0.48, 0.84)
			roof_mat = _std_mat(Color(0.16, 0.34, 0.56), 0.36, 0.12)  # Air Nomad glazed temple blue-slate roof
			wood_mat = _std_mat(Color(0.42, 0.14, 0.10), 0.55)
			water_mat = _water_mat(Color(0.06, 0.16, 0.28, 0.88), Color(0.18, 0.42, 0.58, 0.82), Color(0.84, 0.92, 1.0), 0.75)
			foliage_col = Color(0.76, 0.42, 0.54)  # Mountain sakura blossoms
		"water_tribe":
			floor_mat = _flagstone_mat(Color(0.48, 0.64, 0.78), Color(0.34, 0.50, 0.66), Color(0.12, 0.22, 0.34), Color(0.68, 0.84, 0.96), 0.34, 0.38)
			wall_mat = _flagstone_mat(Color(0.42, 0.58, 0.74), Color(0.30, 0.46, 0.62), Color(0.10, 0.20, 0.32), Color(0.75, 0.90, 1.0), 0.45, 0.32)
			roof_mat = _std_mat(Color(0.16, 0.46, 0.76), 0.22, 0.15)
			wood_mat = _std_mat(Color(0.16, 0.28, 0.44), 0.42)
			water_mat = _water_mat(Color(0.03, 0.12, 0.26, 0.94), Color(0.12, 0.44, 0.72, 0.88), Color(0.78, 0.94, 1.0), 0.95)
			foliage_col = Color(0.56, 0.78, 0.92)  # Frost-covered spirit pines
			rock_tint = _std_mat(Color(0.44, 0.62, 0.78), 0.30)
		"ba_sing_se":
			floor_mat = _flagstone_mat(Color(0.34, 0.33, 0.27), Color(0.24, 0.24, 0.19), Color(0.10, 0.11, 0.08), Color(0.16, 0.32, 0.16), 0.34, 0.84)
			wall_mat = _flagstone_mat(Color(0.30, 0.29, 0.23), Color(0.22, 0.21, 0.17), Color(0.09, 0.10, 0.07), Color(0.14, 0.28, 0.14), 0.45, 0.88)
			roof_mat = _std_mat(Color(0.14, 0.42, 0.22), 0.38, 0.10)  # Ba Sing Se imperial jade tile
			wood_mat = _std_mat(Color(0.28, 0.19, 0.11), 0.65)
			water_mat = _water_mat(Color(0.04, 0.14, 0.14, 0.90), Color(0.12, 0.32, 0.26, 0.84), Color(0.72, 0.88, 0.82), 0.65)
			foliage_col = Color(0.18, 0.42, 0.22)  # Lush Earth Kingdom foliage
		"fire_nation":
			floor_mat = _flagstone_mat(Color(0.30, 0.25, 0.26), Color(0.22, 0.18, 0.19), Color(0.08, 0.05, 0.05), Color(0.65, 0.20, 0.08), 0.36, 0.60)
			wall_mat = _flagstone_mat(Color(0.32, 0.20, 0.20), Color(0.22, 0.14, 0.14), Color(0.08, 0.04, 0.04), Color(0.65, 0.22, 0.08), 0.46, 0.66)
			roof_mat = _std_mat(Color(0.62, 0.12, 0.10), 0.34, 0.20)  # Fire Nation crimson-gold roofs
			wood_mat = _std_mat(Color(0.14, 0.08, 0.08), 0.48)
			water_mat = _water_mat(Color(0.48, 0.08, 0.02, 0.96), Color(0.95, 0.36, 0.05, 0.94), Color(1.0, 0.82, 0.35), 0.55)  # Glowing volcanic caldera moat!
			foliage_col = Color(0.66, 0.22, 0.12)  # Crimson autumn maples
		_:
			floor_mat = _flagstone_mat(Color(0.28, 0.30, 0.34), Color(0.20, 0.22, 0.26), Color(0.08, 0.09, 0.11), Color(0.12, 0.18, 0.24), 0.38, 0.64)
			wall_mat = _flagstone_mat(Color(0.24, 0.27, 0.32), Color(0.18, 0.20, 0.25), Color(0.07, 0.08, 0.10), Color(0.14, 0.22, 0.30), 0.48, 0.68)
			roof_mat = _std_mat(Color(0.16, 0.42, 0.44), 0.32, 0.45)  # Patinated copper Art-Deco roofs
			wood_mat = _std_mat(Color(0.16, 0.17, 0.22), 0.45, 0.35)
			water_mat = _water_mat(Color(0.03, 0.10, 0.20, 0.94), Color(0.10, 0.28, 0.46, 0.88), Color(0.84, 0.90, 1.0), 0.85)
			foliage_col = Color(0.24, 0.46, 0.30)

	var window_mat := _std_mat(lcol.lightened(0.25), 0.3, 0.0, lcol, 1.8)
	var gold_trim := _std_mat(Color(0.88, 0.72, 0.32), 0.36, 0.55)

	# 1. Vast Shimmering Water / Ocean / Volcanic Caldera Basin surrounding the massive 220m x 260m stronghold
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(900.0, 900.0)
	sp.subdivide_width = 48
	sp.subdivide_depth = 48
	sea.mesh = sp
	sea.material_override = water_mat
	sea.position = Vector3(0.0, -2.2, -90.0)
	parent.add_child(sea)

	# 2. EPIC 3-TIER STRONGHOLD FLOORS (Lower Court y=0.0 -> Mid Terrace y=4.2 -> Upper Boss Sanctum y=8.4!)
	var t2 := 4.2
	var t3 := 8.4
	# Tier 1: Lower Courtyard (z = +40 to -48, y = 0.0)
	_solid_box(parent, Vector3(0.0, -0.6, -4.0), Vector3(220.0, 1.2, 88.0), floor_mat)
	# Tier 2: Mid Temple Terrace (z = -48 to -128, y = 4.2)
	_solid_box(parent, Vector3(0.0, t2 * 0.5, -88.0), Vector3(220.0, t2, 80.0), floor_mat)
	# Tier 3: Upper Royal Boss Sanctum (z = -128 to -220, y = 8.4)
	_solid_box(parent, Vector3(0.0, t3 * 0.5, -174.0), Vector3(220.0, t3, 92.0), floor_mat)

	# 2b. GRAND CLIMBABLE CARVED STONE STAIRCASES connecting Tier 1 -> Tier 2 -> Tier 3!
	# Tier 1 -> Tier 2 (z=-36 to -48, rising 0.0 -> 4.2m): wide 20m center stairs + twin 10m flanking stairs
	_make_staircase(parent, Vector3(0.0, 0.0, -36.0), 20.0, t2, 12.0, 0.0, floor_mat, wall_mat, lcol)
	_make_staircase(parent, Vector3(-36.0, 0.0, -36.0), 10.0, t2, 12.0, 0.0, floor_mat, wall_mat, lcol)
	_make_staircase(parent, Vector3(36.0, 0.0, -36.0), 10.0, t2, 12.0, 0.0, floor_mat, wall_mat, lcol)
	# Tier 2 -> Tier 3 (z=-116 to -128, rising 4.2 -> 8.4m): wide 22m palace stairs + twin 10m flanking stairs
	_make_staircase(parent, Vector3(0.0, t2, -116.0), 22.0, t3 - t2, 12.0, 0.0, floor_mat, wall_mat, lcol)
	_make_staircase(parent, Vector3(-36.0, t2, -116.0), 10.0, t3 - t2, 12.0, 0.0, floor_mat, wall_mat, lcol)
	_make_staircase(parent, Vector3(36.0, t2, -116.0), 10.0, t3 - t2, 12.0, 0.0, floor_mat, wall_mat, lcol)

	# 3. Carved Stone Balustrades framing each tier's perimeter & overlooks
	# Tier 1 sides & south edge
	_make_balustrade(parent, Vector3(-108.0, 0.0, 38.0), Vector3(-108.0, 0.0, -47.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(108.0, 0.0, 38.0), Vector3(108.0, 0.0, -47.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(-108.0, 0.0, 38.0), Vector3(108.0, 0.0, 38.0), wall_mat, gold_trim)
	# Tier 2 sides & terrace overlook railings (leaving stairs wide open!)
	_make_balustrade(parent, Vector3(-108.0, t2, -48.0), Vector3(-108.0, t2, -127.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(108.0, t2, -48.0), Vector3(108.0, t2, -127.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(-106.0, t2, -48.2), Vector3(-42.0, t2, -48.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(-30.0, t2, -48.2), Vector3(-11.0, t2, -48.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(11.0, t2, -48.2), Vector3(30.0, t2, -48.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(42.0, t2, -48.2), Vector3(106.0, t2, -48.2), wall_mat, roof_mat)
	# Tier 3 sides, north edge & upper sanctum overlook railings
	_make_balustrade(parent, Vector3(-108.0, t3, -128.0), Vector3(-108.0, t3, -218.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(108.0, t3, -128.0), Vector3(108.0, t3, -218.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(-108.0, t3, -218.0), Vector3(108.0, t3, -218.0), wall_mat, gold_trim)
	_make_balustrade(parent, Vector3(-106.0, t3, -128.2), Vector3(-42.0, t3, -128.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(-30.0, t3, -128.2), Vector3(-12.0, t3, -128.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(12.0, t3, -128.2), Vector3(30.0, t3, -128.2), wall_mat, roof_mat)
	_make_balustrade(parent, Vector3(42.0, t3, -128.2), Vector3(106.0, t3, -128.2), wall_mat, roof_mat)

	# 4. Two Grand East Asian Torii Archway Gates perched atop each staircase!
	_make_torii_arch(parent, Vector3(0.0, t2, -50.0), 22.0, 10.5, wood_mat, roof_mat, wall_mat, lcol)
	_make_torii_arch(parent, Vector3(0.0, t3, -130.0), 24.0, 11.5, wood_mat, roof_mat, wall_mat, lcol)

	# 5. Real Photogrammetry Rock Cover & Natural Formations positioned accurately on each tier!
	var cover_rock := _monolith_scene if _monolith_scene != null else _boulder_scene
	for bp in [
		[Vector3(-18.0, 0.0, -10.0), 4.2, 0.9, 25.0],
		[Vector3(20.0, 0.0, -14.0), 4.6, 0.95, 140.0],
		[Vector3(-42.0, t2, -64.0), 6.2, 1.1, 45.0],
		[Vector3(44.0, t2, -68.0), 6.4, 1.15, 220.0],
		[Vector3(-22.0, t2, -88.0), 5.0, 1.0, 90.0],
		[Vector3(22.0, t2, -90.0), 5.0, 1.0, 270.0],
		[Vector3(-34.0, t3, -148.0), 5.8, 1.1, 120.0],
		[Vector3(34.0, t3, -150.0), 5.8, 1.1, 300.0],
	]:
		_place_rock_prop(parent, _boulder_scene, bp[0], float(bp[1]), float(bp[2]), float(bp[3]), true, rock_tint)

	# West & East Corner Sentinel Bastions on Tier 2 (z=-64, x=±34)
	for s in [-1.0, 1.0]:
		_place_rock_prop(parent, cover_rock, Vector3(s * 30.0, t2, -58.0), 6.0, 1.0, s * 35.0, true, rock_tint)
		_make_balustrade(parent, Vector3(s * 24.0, t2, -60.0), Vector3(s * 24.0, t2, -74.0), wall_mat, roof_mat)
		_make_brazier(parent, Vector3(s * 38.0, t2, -64.0), wall_mat, lcol)

	# Mid-Courtyard Sanctuary Brazier & Flanking Monoliths on Tier 2 (z=-82)
	_place_rock_prop(parent, cover_rock, Vector3(-14.0, t2, -82.0), 4.8, 1.1, 65.0, true, rock_tint)
	_place_rock_prop(parent, cover_rock, Vector3(14.0, t2, -82.0), 4.8, 1.1, 215.0, true, rock_tint)
	_make_brazier(parent, Vector3(0.0, t2, -82.0), wall_mat, lcol)

	# 6. Lantern-Lined Grand Processional Avenue climbing all 3 tiers to the Upper Boss Sanctum
	for lz_val in [18.0, -6.0, -58.0, -80.0, -102.0, -138.0, -162.0, -186.0]:
		var lz: float = float(lz_val)
		var ly: float = tier_y(lz)
		for s_val in [-1.0, 1.0]:
			var s: float = float(s_val)
			var with_l: bool = (not is_day) and (int(absf(lz)) % 3 == 0)
			_make_lantern_post(parent, Vector3(s * 16.0, ly, lz), wood_mat, lcol, with_l)

	# 7. Sculpted Multi-Tier Illuminated Pagodas perched across the 3 terraces
	_make_pagoda(parent, Vector3(-68.0, t2, -58.0), 2, 11.0, roof_mat, wood_mat, wall_mat, window_mat, 18.0)
	_make_pagoda(parent, Vector3(68.0, t2, -58.0), 2, 11.0, roof_mat, wood_mat, wall_mat, window_mat, -18.0)
	_make_pagoda(parent, Vector3(-66.0, t3, -142.0), 2, 12.0, roof_mat, wood_mat, wall_mat, window_mat, 28.0)
	_make_pagoda(parent, Vector3(66.0, t3, -142.0), 2, 12.0, roof_mat, wood_mat, wall_mat, window_mat, -28.0)
	# Grand 3-Tier Imperial Boss Sanctum Pagoda overlooking the Upper Boss Dais at z=-200
	_make_pagoda(parent, Vector3(0.0, t3 + 1.6, -200.0), 3, 18.5, roof_mat, wood_mat, wall_mat, window_mat, 0.0)
	_solid_box(parent, Vector3(0.0, t3 + 0.5, -188.0), Vector3(32.0, 1.0, 12.0), floor_mat)
	_make_brazier(parent, Vector3(-13.5, t3 + 1.0, -183.0), wall_mat, lcol)
	_make_brazier(parent, Vector3(13.5, t3 + 1.0, -183.0), wall_mat, lcol)

	# 8. Gnarled East Asian Trees across all 3 elevations
	for tp in [
		Vector3(-42.0, 0.0, 12.0), Vector3(44.0, 0.0, 10.0),
		Vector3(-56.0, 0.0, -18.0), Vector3(56.0, 0.0, -20.0),
		Vector3(-54.0, t2, -88.0), Vector3(54.0, t2, -90.0),
		Vector3(-48.0, t3, -162.0), Vector3(48.0, t3, -164.0),
	]:
		_make_tree(parent, tp, foliage_col, randf_range(1.15, 1.65))

	# 9. Towering Real Photogrammetry Mountain Cliffs framing the 260m Horizon!
	var cliff_src := _cliff_scene if _cliff_scene != null else _monolith_scene
	for cp in [
		[Vector3(-136.0, -6.0, -10.0), 58.0, 1.65, 35.0],
		[Vector3(136.0, -6.0, -15.0), 60.0, 1.70, 210.0],
		[Vector3(-140.0, -6.0, -95.0), 66.0, 1.85, 80.0],
		[Vector3(140.0, -6.0, -100.0), 64.0, 1.80, 260.0],
		[Vector3(-134.0, -6.0, -185.0), 64.0, 1.80, 40.0],
		[Vector3(134.0, -6.0, -185.0), 64.0, 1.80, 220.0],
		[Vector3(-64.0, -6.0, -248.0), 74.0, 2.05, 15.0],
		[Vector3(64.0, -6.0, -248.0), 74.0, 2.05, 195.0],
		[Vector3(0.0, -6.0, -268.0), 86.0, 2.25, 110.0],
	]:
		_place_rock_prop(parent, cliff_src, cp[0], float(cp[1]), float(cp[2]), float(cp[3]), false, rock_tint)
