class_name JapaneseTheme
extends RefCounted

# Four Nations + Metalbending elemental palettes (Air, Water, Earth, Fire, Metal)
const NATION_PRIMARY := [
	Color(0.96, 0.72, 0.28),  # Air Nomads: saffron gold
	Color(0.16, 0.48, 0.88),  # Water Tribe: deep ocean blue
	Color(0.26, 0.62, 0.34),  # Earth Kingdom: jade green
	Color(0.86, 0.20, 0.14),  # Fire Nation: crimson lacquer
	Color(0.68, 0.74, 0.82),  # Metal: brushed steel
]

const NATION_ACCENT := [
	Color(0.82, 0.94, 1.0),   # Air: wind white-cyan
	Color(0.62, 0.90, 1.0),   # Water: ice cyan
	Color(0.82, 0.68, 0.36),  # Earth: sandstone gold
	Color(1.0, 0.66, 0.18),   # Fire: flame gold
	Color(0.92, 0.96, 1.0),   # Metal: chrome gleam
]


# ---------- Arena Atmosphere & Japanese Architecture ----------
static func style_arena(scene: Node, center: Vector3, arena_index: int) -> void:
	if scene == null or not scene.is_inside_tree():
		return
	if scene.get_node_or_null("JapaneseThemeRoot") != null or scene.get_node_or_null("MoonlitNightRoot") != null or scene.get_node_or_null("DaylightRoot") != null:
		return

	var root := Node3D.new()
	root.name = "JapaneseThemeRoot"
	scene.add_child(root)

	_apply_sky_and_lighting(scene, arena_index)
	_spawn_sakura_petals(root, center)
	_spawn_architecture(root, scene, center)


static func _apply_sky_and_lighting(scene: Node, arena_index: int) -> void:
	var env_node: WorldEnvironment = scene.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		scene.add_child(env_node)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()

	# Crisp Avatar-style blue skies (bright daylight, clear coastal blue, soft dusk blue)
	var sun_col := Color(1.0, 0.97, 0.90)
	var sun_energy := 1.2
	match arena_index % 3:
		0:
			mat.sky_top_color = Color(0.16, 0.44, 0.84)
			mat.sky_horizon_color = Color(0.64, 0.83, 0.98)
			mat.ground_bottom_color = Color(0.18, 0.22, 0.28)
			mat.ground_horizon_color = Color(0.55, 0.72, 0.86)
			env.ambient_light_color = Color(0.78, 0.88, 1.0)
			env.ambient_light_energy = 0.5
			env.fog_light_color = Color(0.68, 0.84, 0.97)
		1:
			mat.sky_top_color = Color(0.12, 0.36, 0.76)
			mat.sky_horizon_color = Color(0.56, 0.78, 0.96)
			mat.ground_bottom_color = Color(0.12, 0.18, 0.26)
			mat.ground_horizon_color = Color(0.46, 0.68, 0.86)
			env.ambient_light_color = Color(0.72, 0.86, 1.0)
			env.ambient_light_energy = 0.52
			env.fog_light_color = Color(0.60, 0.78, 0.95)
		_:
			mat.sky_top_color = Color(0.20, 0.46, 0.86)
			mat.sky_horizon_color = Color(0.72, 0.86, 0.98)
			mat.ground_bottom_color = Color(0.20, 0.24, 0.26)
			mat.ground_horizon_color = Color(0.58, 0.74, 0.88)
			env.ambient_light_color = Color(0.84, 0.90, 0.98)
			env.ambient_light_energy = 0.5
			env.fog_light_color = Color(0.70, 0.84, 0.96)

	mat.sky_curve = 0.18
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = false
	env.fog_enabled = false
	env_node.environment = env

	var sun: DirectionalLight3D = scene.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	if sun != null:
		sun.light_color = sun_col
		sun.light_energy = sun_energy


# ---------- Unified Day & Night Avatar Sky System ----------
static func apply_sky_lighting(scene: Node, center: Vector3, nation_idx: int, is_day: bool) -> void:
	if is_day:
		apply_daylight(scene, center, nation_idx)
	else:
		apply_moonlit_night(scene, center, nation_idx)


static func apply_daylight(scene: Node, center: Vector3, nation_idx := 0) -> void:
	if scene == null:
		return
	var env_node: WorldEnvironment = scene.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		scene.add_child(env_node)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	match nation_idx % 5:
		0: # Spirit Sanctuary / Air Temple: rich starry azure zenith fading into warm golden-peach sunset horizon!
			mat.sky_top_color = Color(0.14, 0.24, 0.48)
			mat.sky_horizon_color = Color(0.94, 0.72, 0.54)
			mat.ground_bottom_color = Color(0.24, 0.22, 0.26)
			mat.ground_horizon_color = Color(0.82, 0.64, 0.50)
		1: # Water Tribe: crisp arctic daylight with pale teal horizon
			mat.sky_top_color = Color(0.10, 0.36, 0.76)
			mat.sky_horizon_color = Color(0.70, 0.88, 0.98)
			mat.ground_bottom_color = Color(0.18, 0.32, 0.46)
			mat.ground_horizon_color = Color(0.60, 0.82, 0.96)
		2: # Ba Sing Se: warm sunlit golden-afternoon sky
			mat.sky_top_color = Color(0.16, 0.38, 0.72)
			mat.sky_horizon_color = Color(0.95, 0.78, 0.58)
			mat.ground_bottom_color = Color(0.26, 0.24, 0.20)
			mat.ground_horizon_color = Color(0.80, 0.68, 0.54)
		3: # Fire Nation: dramatic volcanic golden sunset
			mat.sky_top_color = Color(0.24, 0.22, 0.46)
			mat.sky_horizon_color = Color(0.96, 0.52, 0.24)
			mat.ground_bottom_color = Color(0.22, 0.14, 0.12)
			mat.ground_horizon_color = Color(0.80, 0.42, 0.20)
		_: # Republic City: bright coastal sunset
			mat.sky_top_color = Color(0.16, 0.34, 0.68)
			mat.sky_horizon_color = Color(0.92, 0.74, 0.62)
			mat.ground_bottom_color = Color(0.20, 0.24, 0.32)
			mat.ground_horizon_color = Color(0.76, 0.64, 0.56)

	mat.sky_curve = 0.26
	mat.sun_angle_max = 22.0
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.76
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.12
	env.fog_enabled = true
	env.fog_light_color = mat.sky_horizon_color
	env.fog_density = 0.0014
	env_node.environment = env

	var root := Node3D.new()
	root.name = "DaylightRoot"
	scene.add_child(root)
	_spawn_spirit_aurora(root, center)
	_spawn_sakura_petals(root, center)


static func _spawn_spirit_aurora(parent: Node3D, center: Vector3) -> void:
	# Soft shimmering vertical Spirit World aurora curtains arching high across the sunset/twilight sky!
	var aurora_cols := [Color(0.74, 0.58, 0.98, 0.16), Color(0.98, 0.78, 0.54, 0.14), Color(0.56, 0.84, 0.98, 0.14)]
	for i in 6:
		var ang := lerpf(-1.25, 1.25, float(i) / 5.0)
		var dist := 155.0 + float(i % 2) * 18.0
		var ribbon := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(54.0, 78.0)
		ribbon.mesh = pm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = aurora_cols[i % aurora_cols.size()]
		ribbon.material_override = m
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(ribbon)
		ribbon.global_position = center + Vector3(sin(ang) * dist, 58.0 + float(i % 2) * 8.0, -cos(ang) * dist)
		ribbon.rotation_degrees = Vector3(90.0, rad_to_deg(-ang), 0.0)


# ---------- Moonlit Ancient Chinese / Japanese Night Mode (Story Mode) ----------
static func apply_moonlit_night(scene: Node, center: Vector3, nation_idx: int) -> void:
	if scene == null or not scene.is_inside_tree():
		return
	var env_node: WorldEnvironment = scene.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		scene.add_child(env_node)

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	# Deep midnight indigo sky with soft moonlit horizon (Fire Nation gets warm volcanic ember bounce so it's dark & moody, NEVER pitch black!)
	var is_fire := (nation_idx == 3)
	mat.sky_top_color = Color(0.06, 0.03, 0.07) if is_fire else Color(0.02, 0.03, 0.09)
	mat.sky_horizon_color = Color(0.28, 0.12, 0.12) if is_fire else Color(0.08, 0.13, 0.26)
	mat.ground_bottom_color = Color(0.06, 0.03, 0.03) if is_fire else Color(0.02, 0.02, 0.04)
	mat.ground_horizon_color = Color(0.18, 0.09, 0.08) if is_fire else Color(0.06, 0.09, 0.16)
	mat.sky_curve = 0.20
	sky.sky_material = mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.30, 0.26) if is_fire else Color(0.26, 0.34, 0.52)
	env.ambient_light_energy = 0.82 if is_fire else 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.09, 0.09) if is_fire else Color(0.08, 0.12, 0.22)
	env.fog_density = 0.0022 if is_fire else 0.0034
	env.fog_sky_affect = 0.30
	env_node.environment = env

	var sun: DirectionalLight3D = scene.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	if sun != null:
		sun.light_color = Color(1.0, 0.78, 0.68) if is_fire else Color(0.74, 0.84, 1.0)
		sun.light_energy = 0.96 if is_fire else 0.76

	var night_root := Node3D.new()
	night_root.name = "MoonlitNightRoot"
	scene.add_child(night_root)

	# Huge luminous full moon high in the night sky
	var moon := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = 12.5
	ms.height = 25.0
	moon.mesh = ms
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.albedo_color = Color(1.0, 0.96, 0.86)
	moon.material_override = mmat
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night_root.add_child(moon)
	moon.global_position = center + Vector3(-42.0, 72.0, -135.0)

	# Soft moon glow halo
	var halo := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 19.0
	hs.height = 38.0
	halo.mesh = hs
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.albedo_color = Color(0.80, 0.88, 1.0, 0.12)
	halo.material_override = hmat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.add_child(halo)

	# Drifting glowing Kongming Sky Lanterns rising gently into the night sky
	var sky_lanterns := CPUParticles3D.new()
	sky_lanterns.amount = 42
	sky_lanterns.lifetime = 16.0
	sky_lanterns.preprocess = 8.0
	sky_lanterns.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sky_lanterns.emission_box_extents = Vector3(68.0, 4.0, 68.0)
	sky_lanterns.direction = Vector3(0.12, 1.0, -0.08)
	sky_lanterns.spread = 14.0
	sky_lanterns.gravity = Vector3(0.0, 0.12, 0.0)
	sky_lanterns.initial_velocity_min = 1.2
	sky_lanterns.initial_velocity_max = 2.6
	var lmesh := CylinderMesh.new()
	lmesh.top_radius = 0.32
	lmesh.bottom_radius = 0.22
	lmesh.height = 0.62
	lmesh.radial_segments = 8
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(1.0, 0.68, 0.22)
	lmesh.material = lmat
	sky_lanterns.mesh = lmesh
	night_root.add_child(sky_lanterns)
	sky_lanterns.global_position = center + Vector3(0.0, 8.0, 0.0)


# Iconic glowing red & gold Chinese Paper Lantern
static func make_chinese_lantern(color := Color(0.95, 0.22, 0.12), with_light := false) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.36
	sp.height = 0.82
	sp.radial_segments = 12
	sp.rings = 8
	body.mesh = sp
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = color
	body.material_override = bmat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(body)

	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.78, 0.28)
	gold.metallic = 0.4
	gold.roughness = 0.35
	for y in [-0.42, 0.42]:
		var cap := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.20
		cm.bottom_radius = 0.20
		cm.height = 0.10
		cap.mesh = cm
		cap.material_override = gold
		cap.position.y = y
		n.add_child(cap)

	# Hanging tassel
	var tassel := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.03
	tm.bottom_radius = 0.06
	tm.height = 0.42
	tassel.mesh = tm
	tassel.material_override = gold
	tassel.position.y = -0.66
	n.add_child(tassel)

	if with_light:
		var lt := OmniLight3D.new()
		lt.light_color = color.lerp(Color(1.0, 0.78, 0.38), 0.55)
		lt.light_energy = 2.2
		lt.omni_range = 14.0
		n.add_child(lt)
	return n


# Two lacquered wooden poles with a string of glowing Chinese lanterns draped between them
static func make_lantern_arch(span := 12.0, height := 6.2, lantern_col := Color(0.96, 0.24, 0.12)) -> Node3D:
	var arch := Node3D.new()
	var lacquer := StandardMaterial3D.new()
	lacquer.albedo_color = Color(0.36, 0.08, 0.07)
	lacquer.roughness = 0.45

	var half := span * 0.5
	for sx in [-half, half]:
		var pole := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.12
		pm.bottom_radius = 0.16
		pm.height = height
		pole.mesh = pm
		pole.material_override = lacquer
		pole.position = Vector3(sx, height * 0.5, 0.0)
		arch.add_child(pole)

	var count := 5
	for i in count:
		var u := float(i) / float(count - 1)
		var x := lerpf(-half + 1.2, half - 1.2, u)
		var sag := sin(u * PI) * 1.15
		var lan := make_chinese_lantern(lantern_col, i == 2)
		lan.position = Vector3(x, height - 0.55 - sag, 0.0)
		arch.add_child(lan)
	return arch


static func _spawn_sakura_petals(root: Node3D, center: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "SakuraPetals"
	p.amount = 65
	p.lifetime = 8.0
	p.preprocess = 4.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22.0, 4.0, 22.0)
	p.direction = Vector3(0.7, -0.35, 0.35)
	p.spread = 28.0
	p.gravity = Vector3(0.4, -0.55, 0.15)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.4
	p.angular_velocity_min = -120.0
	p.angular_velocity_max = 120.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.35

	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.11)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.76, 0.86, 0.9)
	q.material = mat
	p.mesh = q

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.82, 0.90, 0.0),
		Color(1.0, 0.78, 0.88, 0.92),
		Color(1.0, 0.86, 0.92, 0.85),
		Color(1.0, 0.90, 0.95, 0.0),
	])
	p.color_ramp = grad
	root.add_child(p)
	p.global_position = center + Vector3(0.0, 7.5, 0.0)


static func _spawn_architecture(_root: Node3D, _scene: Node, _center: Vector3) -> void:
	# Keep standard Versus arenas clean and unobstructed (Story Mode has its own full 3D worlds!)
	pass


static func _find_floor_y(scene: Node, p: Vector3, fallback_y: float) -> float:
	var n3 := scene as Node3D
	if n3 == null or n3.get_world_3d() == null:
		return fallback_y
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, fallback_y + 8.0, p.z), Vector3(p.x, fallback_y - 12.0, p.z), 1)
	var hit := n3.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return fallback_y
	return float(hit["position"].y)


static func _make_torii_gate() -> Node3D:
	var g := Node3D.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.76, 0.14, 0.11)
	red.roughness = 0.45

	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.11, 0.10, 0.11)
	dark.roughness = 0.55

	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.32, 0.31, 0.30)
	stone.roughness = 0.9

	# Two main pillars + stone bases
	for sx in [-2.6, 2.6]:
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.42
		bm.bottom_radius = 0.52
		bm.height = 0.8
		base.mesh = bm
		base.material_override = stone
		base.position = Vector3(sx, 0.4, 0.0)
		g.add_child(base)

		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.28
		cm.bottom_radius = 0.34
		cm.height = 6.2
		col.mesh = cm
		col.material_override = red
		col.position = Vector3(sx, 3.5, 0.0)
		g.add_child(col)

	# Lower tie beam (nuki)
	var nuki := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(6.8, 0.38, 0.36)
	nuki.mesh = nm
	nuki.material_override = red
	nuki.position = Vector3(0.0, 5.2, 0.0)
	g.add_child(nuki)

	# Upper lintel (kasagi) + dark lacquer cap
	var kasagi := MeshInstance3D.new()
	var km := BoxMesh.new()
	km.size = Vector3(8.2, 0.46, 0.55)
	kasagi.mesh = km
	kasagi.material_override = red
	kasagi.position = Vector3(0.0, 6.45, 0.0)
	g.add_child(kasagi)

	var cap := MeshInstance3D.new()
	var capm := BoxMesh.new()
	capm.size = Vector3(8.6, 0.24, 0.72)
	cap.mesh = capm
	cap.material_override = dark
	cap.position = Vector3(0.0, 6.78, 0.0)
	g.add_child(cap)

	# Center plaque (gakuzuka)
	var plaque := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.55, 1.0, 0.42)
	plaque.mesh = pm
	plaque.material_override = dark
	plaque.position = Vector3(0.0, 5.82, 0.0)
	g.add_child(plaque)

	return g


static func _make_stone_lantern() -> Node3D:
	var l := Node3D.new()
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.42, 0.41, 0.39)
	stone.roughness = 0.92

	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.80, 0.42)

	# Pedestal + pillar
	var post := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.18
	pm.bottom_radius = 0.32
	pm.height = 1.6
	post.mesh = pm
	post.material_override = stone
	post.position = Vector3(0, 0.8, 0)
	l.add_child(post)

	# Firebox glow
	var fire := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.46, 0.52, 0.46)
	fire.mesh = fm
	fire.material_override = glow
	fire.position = Vector3(0, 1.86, 0)
	l.add_child(fire)

	# Pagoda roof
	var roof := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.08
	rm.bottom_radius = 0.78
	rm.height = 0.48
	rm.radial_segments = 6
	roof.mesh = rm
	roof.material_override = stone
	roof.position = Vector3(0, 2.34, 0)
	l.add_child(roof)

	# Warm point light
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.34)
	light.light_energy = 1.4
	light.omni_range = 8.5
	light.position = Vector3(0, 1.9, 0)
	l.add_child(light)

	return l


static func _make_nation_banner(element: int) -> Node3D:
	var b := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.16, 0.11, 0.09)
	wood.roughness = 0.7

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.07
	pm.bottom_radius = 0.09
	pm.height = 5.4
	pole.mesh = pm
	pole.material_override = wood
	pole.position = Vector3(0, 2.7, 0)
	b.add_child(pole)

	var cross := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.5, 0.1, 0.1)
	cross.mesh = cm
	cross.material_override = wood
	cross.position = Vector3(0, 5.1, 0.1)
	b.add_child(cross)

	var cloth := MeshInstance3D.new()
	var clm := BoxMesh.new()
	clm.size = Vector3(1.25, 3.1, 0.05)
	cloth.mesh = clm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = NATION_PRIMARY[element % 4]
	cmat.roughness = 0.75
	cloth.material_override = cmat
	cloth.position = Vector3(0, 3.5, 0.12)
	b.add_child(cloth)

	var emblem := MeshInstance3D.new()
	var em := CylinderMesh.new()
	em.top_radius = 0.36
	em.bottom_radius = 0.36
	em.height = 0.07
	em.radial_segments = 16
	emblem.mesh = em
	var emat := StandardMaterial3D.new()
	emat.albedo_color = NATION_ACCENT[element % 4]
	emat.emission_enabled = true
	emat.emission = NATION_ACCENT[element % 4]
	emat.emission_energy_multiplier = 0.7
	emblem.material_override = emat
	emblem.rotation_degrees = Vector3(90, 0, 0)
	emblem.position = Vector3(0, 3.85, 0.15)
	b.add_child(emblem)

	return b


# ---------- Character Styling (Clean — no unnecessary glowing rings or body overlays!) ----------
static func style_fighter(fighter: Node3D, _element: int) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	var old := fighter.get_node_or_null("ElementalAura")
	if old != null:
		old.queue_free()
	var model_node := fighter.get_node_or_null("Model")
	if model_node != null:
		for m in model_node.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi != null:
				mi.material_overlay = null
				mi.remove_meta("flash_orig")
				mi.remove_meta("flash_count")


# ---------- Bone-Attached Avatar / Japanese Nation Outfits & Gear ----------
static func _attach_to_bone(skel: Skeleton3D, bone_names: Array, node_name: String) -> Node3D:
	for bn in bone_names:
		var idx := skel.find_bone(bn)
		if idx >= 0:
			var ba := BoneAttachment3D.new()
			ba.name = node_name
			ba.bone_name = bn
			ba.bone_idx = idx
			skel.add_child(ba)
			return ba
	return null


static func equip_nation_gear(fighter: Node3D, style_idx: int) -> void:
	if fighter == null or not is_instance_valid(fighter):
		return
	var model_node := fighter.get_node_or_null("Model")
	if model_node == null:
		return
	var skel: Skeleton3D = model_node.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return

	# Clean any previous gear attachments
	for c in skel.get_children():
		if c.name.begins_with("AvatarGear_"):
			c.queue_free()

	var idx := clampi(style_idx, 0, 3)
	match idx:
		0:
			# AIR NOMAD MONK: glowing forehead arrow + wooden glider staff on back + saffron collar
			var head := _attach_to_bone(skel, ["mixamorig_Head", "Head"], "AvatarGear_Head")
			if head != null:
				var arrow := MeshInstance3D.new()
				var am := BoxMesh.new()
				am.size = Vector3(0.055, 0.14, 0.03)
				arrow.mesh = am
				var amat := StandardMaterial3D.new()
				amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				amat.albedo_color = Color(0.45, 0.88, 1.0)
				arrow.material_override = amat
				arrow.position = Vector3(0.0, 0.11, 0.105)
				head.add_child(arrow)

			var spine := _attach_to_bone(skel, ["mixamorig_Spine2", "Spine2"], "AvatarGear_Spine")
			if spine != null:
				var staff := MeshInstance3D.new()
				var sm := CylinderMesh.new()
				sm.top_radius = 0.025
				sm.bottom_radius = 0.025
				sm.height = 1.85
				staff.mesh = sm
				var wood := StandardMaterial3D.new()
				wood.albedo_color = Color(0.55, 0.34, 0.16)
				wood.roughness = 0.65
				staff.material_override = wood
				staff.position = Vector3(0.0, 0.05, -0.18)
				staff.rotation_degrees = Vector3(0.0, 0.0, 26.0)
				spine.add_child(staff)

				var scarf := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = 0.14
				tm.outer_radius = 0.22
				scarf.mesh = tm
				var smat := StandardMaterial3D.new()
				smat.albedo_color = Color(0.95, 0.64, 0.16)
				smat.roughness = 0.7
				scarf.material_override = smat
				scarf.position = Vector3(0.0, 0.20, 0.0)
				spine.add_child(scarf)

		1:
			# WATER TRIBE MASTER: ocean-blue headband + white fur-trimmed pauldrons + hip water pouch
			var head := _attach_to_bone(skel, ["mixamorig_Head", "Head"], "AvatarGear_Head")
			if head != null:
				var band := MeshInstance3D.new()
				var bm := TorusMesh.new()
				bm.inner_radius = 0.10
				bm.outer_radius = 0.135
				band.mesh = bm
				var bmat := StandardMaterial3D.new()
				bmat.albedo_color = Color(0.14, 0.48, 0.88)
				band.material_override = bmat
				band.position = Vector3(0.0, 0.12, 0.0)
				head.add_child(band)

			var fur := StandardMaterial3D.new()
			fur.albedo_color = Color(0.92, 0.95, 0.98)
			fur.roughness = 0.95
			for side_info in [
				[["mixamorig_LeftShoulder", "LeftShoulder"], "AvatarGear_LSh"],
				[["mixamorig_RightShoulder", "RightShoulder"], "AvatarGear_RSh"],
			]:
				var sh := _attach_to_bone(skel, side_info[0], side_info[1])
				if sh != null:
					var pad := MeshInstance3D.new()
					var pm := SphereMesh.new()
					pm.radius = 0.14
					pm.height = 0.14
					pad.mesh = pm
					pad.material_override = fur
					pad.position = Vector3(0.0, 0.05, 0.0)
					sh.add_child(pad)

			var hips := _attach_to_bone(skel, ["mixamorig_Hips", "Hips"], "AvatarGear_Hips")
			if hips != null:
				var pouch := MeshInstance3D.new()
				var fm := SphereMesh.new()
				fm.radius = 0.11
				fm.height = 0.28
				pouch.mesh = fm
				var pmat := StandardMaterial3D.new()
				pmat.albedo_color = Color(0.24, 0.56, 0.85)
				pouch.material_override = pmat
				pouch.position = Vector3(0.24, -0.02, 0.05)
				hips.add_child(pouch)

		2:
			# EARTH KINGDOM GENERAL: iconic bamboo Kasa conical hat + jade & gold shoulder plates
			var head := _attach_to_bone(skel, ["mixamorig_Head", "Head"], "AvatarGear_Head")
			if head != null:
				var kasa := MeshInstance3D.new()
				var km := CylinderMesh.new()
				km.top_radius = 0.03
				km.bottom_radius = 0.42
				km.height = 0.18
				km.radial_segments = 16
				kasa.mesh = km
				var kmat := StandardMaterial3D.new()
				kmat.albedo_color = Color(0.76, 0.62, 0.34)
				kmat.roughness = 0.85
				kasa.material_override = kmat
				kasa.position = Vector3(0.0, 0.22, 0.0)
				head.add_child(kasa)

			var jade := StandardMaterial3D.new()
			jade.albedo_color = Color(0.18, 0.52, 0.28)
			jade.roughness = 0.45
			for side_info in [
				[["mixamorig_LeftShoulder", "LeftShoulder"], "AvatarGear_LSh"],
				[["mixamorig_RightShoulder", "RightShoulder"], "AvatarGear_RSh"],
			]:
				var sh := _attach_to_bone(skel, side_info[0], side_info[1])
				if sh != null:
					var plate := MeshInstance3D.new()
					var pm := BoxMesh.new()
					pm.size = Vector3(0.24, 0.08, 0.22)
					plate.mesh = pm
					plate.material_override = jade
					plate.position = Vector3(0.0, 0.08, 0.0)
					sh.add_child(plate)

		3:
			# FIRE NATION PRINCE: golden imperial crown + crimson shoulder guards + royal war cape
			var head := _attach_to_bone(skel, ["mixamorig_Head", "Head"], "AvatarGear_Head")
			if head != null:
				var crown := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.02
				cm.bottom_radius = 0.075
				cm.height = 0.16
				cm.radial_segments = 6
				crown.mesh = cm
				var gold := StandardMaterial3D.new()
				gold.albedo_color = Color(0.98, 0.78, 0.22)
				gold.metallic = 0.7
				gold.roughness = 0.25
				crown.material_override = gold
				crown.position = Vector3(0.0, 0.24, -0.02)
				head.add_child(crown)

			var crimson := StandardMaterial3D.new()
			crimson.albedo_color = Color(0.72, 0.12, 0.10)
			crimson.roughness = 0.4
			for side_info in [
				[["mixamorig_LeftShoulder", "LeftShoulder"], "AvatarGear_LSh"],
				[["mixamorig_RightShoulder", "RightShoulder"], "AvatarGear_RSh"],
			]:
				var sh := _attach_to_bone(skel, side_info[0], side_info[1])
				if sh != null:
					var guard := MeshInstance3D.new()
					var gm := BoxMesh.new()
					gm.size = Vector3(0.26, 0.09, 0.24)
					guard.mesh = gm
					guard.material_override = crimson
					guard.position = Vector3(0.0, 0.08, 0.0)
					sh.add_child(guard)

			var spine := _attach_to_bone(skel, ["mixamorig_Spine2", "Spine2"], "AvatarGear_Spine")
			if spine != null:
				var cape := MeshInstance3D.new()
				var cpm := BoxMesh.new()
				cpm.size = Vector3(0.46, 0.92, 0.03)
				cape.mesh = cpm
				cape.material_override = crimson
				cape.position = Vector3(0.0, -0.32, -0.17)
				cape.rotation_degrees = Vector3(8.0, 0.0, 0.0)
				spine.add_child(cape)
