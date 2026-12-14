class_name DojoHall
extends RefCounted

# Master of Four (Mo4) — Bright, Clean, Fully-Enclosed Imperial Marble & Gold Grand Dojo Hall!
# Zero dark wood clutter, 100% enclosed (no outside view), bright radiant interior lighting,
# 4 custom painted AI Past Master Murals in brushed-gold frames + gleaming Japanese Katana displays!

static func _load_mural_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var t = load(res_path)
		if t is Texture2D:
			return t
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func build(parent: Node3D) -> void:
	# Bright, radiant enclosed interior lighting (zero darkness!)
	var env_node: WorldEnvironment = parent.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		parent.add_child(env_node)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.12, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.64, 0.50)
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_bloom = 0.06
	env_node.environment = env

	# Prevent JapaneseTheme.style_arena() from overriding our enclosed Dojo lighting
	var marker := Node3D.new()
	marker.name = "MoonlitNightRoot"
	parent.add_child(marker)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 30.0, 0.0)
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	parent.add_child(sun)

	# Warm Balanced Brown-Sandstone, Bronze & Brushed-Gold Dojo Palette (rich shadows, zero washout!)
	var floor_mat: Material = StoryEnv._std_mat(Color(0.38, 0.27, 0.18), 0.62)
	if ResourceLoader.exists("res://scripts/dojo_floor.gdshader"):
		var sh: Shader = load("res://scripts/dojo_floor.gdshader")
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			floor_mat = sm
	var wall_mat := StoryEnv._std_mat(Color(0.46, 0.36, 0.27), 0.80)
	var trim_stone := StoryEnv._std_mat(Color(0.28, 0.20, 0.14), 0.70)
	var ceiling_mat := StoryEnv._std_mat(Color(0.26, 0.19, 0.14), 0.84)
	var gold := StoryEnv._std_mat(Color(0.92, 0.74, 0.30), 0.28, 0.72)
	var steel := StoryEnv._std_mat(Color(0.90, 0.94, 0.98), 0.14, 0.92)
	var handle_mat := StoryEnv._std_mat(Color(0.16, 0.14, 0.14), 0.50)
	var skylight_mat := StoryEnv._std_mat(Color(1.0, 0.90, 0.70), 0.20, 0.0, Color(1.0, 0.82, 0.52), 1.35)

	var half := 28.0   # 56m x 56m bright, clean enclosed arena
	var wall_h := 16.0

	# 1. Bright Smooth Warm Sandstone Floor + Center Four-Elements Medallion
	Fx.ground_crater_color = Color(0.38, 0.25, 0.14)
	StoryEnv._solid_box(parent, Vector3(0.0, -0.6, 0.0), Vector3(half * 2.0 + 4.0, 1.2, half * 2.0 + 4.0), floor_mat)
	_build_center_medallion(parent, gold)

	# 2. FOUR 100% SOLID ENCLOSED IVORY-MARBLE WALLS & SEALED CEILING (No outside view!)
	StoryEnv._solid_box(parent, Vector3(0.0, wall_h * 0.5, -half), Vector3(half * 2.0, wall_h, 1.0), wall_mat)
	StoryEnv._solid_box(parent, Vector3(0.0, wall_h * 0.5, half), Vector3(half * 2.0, wall_h, 1.0), wall_mat)
	StoryEnv._solid_box(parent, Vector3(-half, wall_h * 0.5, 0.0), Vector3(1.0, wall_h, half * 2.0), wall_mat)
	StoryEnv._solid_box(parent, Vector3(half, wall_h * 0.5, 0.0), Vector3(1.0, wall_h, half * 2.0), wall_mat)
	StoryEnv._solid_box(parent, Vector3(0.0, wall_h + 0.5, 0.0), Vector3(half * 2.0 + 2.0, 1.0, half * 2.0 + 2.0), ceiling_mat)

	# Sleek marble baseboard & brushed-gold crown molding along all 4 walls
	for z_val in [-half + 0.6, half - 0.6]:
		var z: float = float(z_val)
		StoryEnv._solid_box(parent, Vector3(0.0, 0.55, z), Vector3(half * 2.0, 1.1, 0.30), trim_stone)
		StoryEnv._solid_box(parent, Vector3(0.0, 1.15, z), Vector3(half * 2.0, 0.14, 0.36), gold)
		StoryEnv._solid_box(parent, Vector3(0.0, wall_h - 0.85, z), Vector3(half * 2.0, 0.24, 0.44), gold)
	for x_val in [-half + 0.6, half - 0.6]:
		var x: float = float(x_val)
		StoryEnv._solid_box(parent, Vector3(x, 0.55, 0.0), Vector3(0.30, 1.1, half * 2.0), trim_stone)
		StoryEnv._solid_box(parent, Vector3(x, 1.15, 0.0), Vector3(0.36, 0.14, half * 2.0), gold)
		StoryEnv._solid_box(parent, Vector3(x, wall_h - 0.85, 0.0), Vector3(0.44, 0.24, half * 2.0), gold)

	# 3. Clean Fluted Marble & Gold Wall Pilasters (framing the murals & sword racks cleanly)
	for p_val in [-22.0, -9.5, 9.5, 22.0]:
		var p: float = float(p_val)
		_add_marble_column(parent, Vector3(p, 0.0, -half + 0.85), wall_h, trim_stone, gold)
		_add_marble_column(parent, Vector3(p, 0.0, half - 0.85), wall_h, trim_stone, gold)
		_add_marble_column(parent, Vector3(-half + 0.85, 0.0, p), wall_h, trim_stone, gold)
		_add_marble_column(parent, Vector3(half - 0.85, 0.0, p), wall_h, trim_stone, gold)

	# 4. 4 GRAND GOLD-FRAMED AI PAINTED MURALS OF THE PAST MASTERS (One on each wall!)
	_add_master_mural(parent, Vector3(0.0, 6.2, -half + 0.72), 0.0,   "res://assets/ui/master_air.jpg",   "MASTER OF AIR",   Color(0.96, 0.76, 0.28), gold, trim_stone)
	_add_master_mural(parent, Vector3(half - 0.72, 6.2, 0.0),  -90.0, "res://assets/ui/master_water.jpg", "MASTER OF WATER", Color(0.20, 0.74, 0.98), gold, trim_stone)
	_add_master_mural(parent, Vector3(0.0, 6.2, half - 0.72),  180.0, "res://assets/ui/master_earth.jpg", "MASTER OF EARTH", Color(0.28, 0.74, 0.36), gold, trim_stone)
	_add_master_mural(parent, Vector3(-half + 0.72, 6.2, 0.0), 90.0,  "res://assets/ui/master_fire.jpg",  "MASTER OF FIRE",  Color(0.96, 0.32, 0.14), gold, trim_stone)

	# 5. FANCY GLEAMING JAPANESE KATANA SWORD DISPLAYS mounted cleanly in marble-and-gold frames!
	for side_val in [-15.8, 15.8]:
		var s: float = float(side_val)
		_add_katana_display(parent, Vector3(s, 4.4, -half + 0.72), 0.0,   trim_stone, handle_mat, gold, steel)
		_add_katana_display(parent, Vector3(s, 4.4, half - 0.72),  180.0, trim_stone, handle_mat, gold, steel)
		_add_katana_display(parent, Vector3(-half + 0.72, 4.4, s), 90.0,  trim_stone, handle_mat, gold, steel)
		_add_katana_display(parent, Vector3(half - 0.72, 4.4, s),  -90.0, trim_stone, handle_mat, gold, steel)

	# 6. Bright Glowing Frosted Ceiling Light Panels (sealed interior — bright & airy without outside view!)
	for lx_val in [-12.0, 12.0]:
		for lz_val in [-12.0, 12.0]:
			var lx: float = float(lx_val)
			var lz: float = float(lz_val)
			var pan := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(12.0, 0.16, 12.0)
			pan.mesh = pm
			pan.material_override = skylight_mat
			pan.position = Vector3(lx, wall_h - 0.08, lz)
			parent.add_child(pan)

			var ol := OmniLight3D.new()
			ol.light_color = Color(1.0, 0.88, 0.68)
			ol.light_energy = 1.25
			ol.omni_range = 36.0
			ol.position = Vector3(lx, wall_h - 2.0, lz)
			parent.add_child(ol)


static func _build_center_medallion(parent: Node3D, gold: Material) -> void:
	for r_pair in [[11.6, 12.2], [5.4, 5.8]]:
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = float(r_pair[0])
		tor.outer_radius = float(r_pair[1])
		tor.rings = 48
		ring.mesh = tor
		ring.material_override = gold
		ring.scale = Vector3(1.0, 0.08, 1.0)
		ring.position.y = 0.025
		parent.add_child(ring)


static func _add_marble_column(parent: Node3D, pos: Vector3, height: float, stone: Material, gold: Material) -> void:
	StoryEnv._solid_cyl(parent, pos + Vector3(0.0, height * 0.5, 0.0), 0.62, 0.68, height, stone, 14)
	for gy in [0.95, height - 1.2, height - 0.35]:
		var ring := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.74
		rm.bottom_radius = 0.74
		rm.height = 0.22
		rm.radial_segments = 14
		ring.mesh = rm
		ring.material_override = gold
		ring.position = pos + Vector3(0.0, float(gy), 0.0)
		parent.add_child(ring)


static func _add_master_mural(parent: Node3D, pos: Vector3, rot_y_deg: float, tex_path: String, title: String, accent: Color, gold: Material, stone: Material) -> void:
	# Grand 7.2m x 9.2m Brushed-Gold Framed AI Painted Portrait of a Past Master!
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	# Marble backing panel
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(7.4, 9.4, 0.20)
	back.mesh = bm
	back.material_override = stone
	root.add_child(back)

	# Painted Canvas Plane showing the custom AI Master portrait!
	var canvas := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(6.6, 8.6)
	canvas.mesh = qm
	var tex := _load_mural_tex(tex_path)
	var cmat := StandardMaterial3D.new()
	cmat.roughness = 0.55
	if tex != null:
		cmat.albedo_texture = tex
		cmat.emission_enabled = true
		cmat.emission_texture = tex
		cmat.emission_energy_multiplier = 0.28
	else:
		cmat.albedo_color = accent
	canvas.material_override = cmat
	canvas.position.z = 0.14
	root.add_child(canvas)

	# Ornate Brushed-Gold Frame Borders
	for fx in [-3.55, 3.55]:
		var fs := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.36, 9.6, 0.36)
		fs.mesh = fm
		fs.material_override = gold
		fs.position = Vector3(float(fx), 0.0, 0.16)
		root.add_child(fs)
	for fy in [-4.55, 4.55]:
		var ft := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(7.5, 0.36, 0.38)
		ft.mesh = fm
		ft.material_override = gold
		ft.position = Vector3(0.0, float(fy), 0.16)
		root.add_child(ft)

	# Clean Gold Title Plaque underneath the frame
	var lbl := Label3D.new()
	lbl.text = title
	lbl.font_size = 56
	lbl.outline_size = 8
	lbl.pixel_size = 0.008
	lbl.modulate = Color(0.22, 0.18, 0.12)
	lbl.outline_modulate = Color(1.0, 0.94, 0.78)
	lbl.position = Vector3(0.0, -5.25, 0.25)
	root.add_child(lbl)


static func _add_katana_display(parent: Node3D, pos: Vector3, rot_y_deg: float, stone: Material, handle_mat: Material, gold: Material, steel: Material) -> void:
	# Sleek Marble & Gold 3-Katana Wall Display (gleaming steel blades, gold tsuba handguards, crisp dark hilts)
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)

	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(5.4, 3.8, 0.16)
	plaque.mesh = pm
	plaque.material_override = stone
	root.add_child(plaque)

	for fy in [-1.85, 1.85]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(5.6, 0.18, 0.24)
		bar.mesh = bm
		bar.material_override = gold
		bar.position.y = float(fy)
		root.add_child(bar)

	for sx in [-1.35, 1.35]:
		var post := MeshInstance3D.new()
		var pbm := BoxMesh.new()
		pbm.size = Vector3(0.18, 3.1, 0.34)
		post.mesh = pbm
		post.material_override = gold
		post.position = Vector3(float(sx), 0.0, 0.20)
		root.add_child(post)

	for sp in [[1.05, 4.4, 1.0], [0.0, 3.7, -1.0], [-1.05, 2.9, 1.0]]:
		var sy: float = float(sp[0])
		var blen: float = float(sp[1])
		var dir: float = float(sp[2])
		var k_root := Node3D.new()
		k_root.position = Vector3(0.0, sy, 0.42)
		root.add_child(k_root)

		var blade := MeshInstance3D.new()
		var blm := BoxMesh.new()
		blm.size = Vector3(blen * 0.72, 0.11, 0.04)
		blade.mesh = blm
		blade.material_override = steel
		blade.position.x = dir * (blen * 0.14)
		k_root.add_child(blade)

		var tip := MeshInstance3D.new()
		var tm := PrismMesh.new()
		tm.size = Vector3(0.11, 0.36, 0.04)
		tip.mesh = tm
		tip.material_override = steel
		tip.rotation_degrees.z = -90.0 * dir
		tip.position.x = dir * (blen * 0.50 + 0.14)
		k_root.add_child(tip)

		var tsuba := MeshInstance3D.new()
		var tsm := CylinderMesh.new()
		tsm.top_radius = 0.22
		tsm.bottom_radius = 0.22
		tsm.height = 0.07
		tsm.radial_segments = 12
		tsuba.mesh = tsm
		tsuba.material_override = gold
		tsuba.rotation_degrees.z = 90.0
		tsuba.position.x = -dir * (blen * 0.23)
		k_root.add_child(tsuba)

		var hilt := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(blen * 0.24, 0.14, 0.09)
		hilt.mesh = hm
		hilt.material_override = handle_mat
		hilt.position.x = -dir * (blen * 0.36)
		k_root.add_child(hilt)

		var pommel := MeshInstance3D.new()
		var pom := BoxMesh.new()
		pom.size = Vector3(0.12, 0.16, 0.11)
		pommel.mesh = pom
		pommel.material_override = gold
		pommel.position.x = -dir * (blen * 0.49)
		k_root.add_child(pommel)
