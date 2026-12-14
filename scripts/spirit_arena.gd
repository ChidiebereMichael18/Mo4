extends Node3D

# Custom Multi-Level Four Nations Spirit Sanctuary Arena for 1v1, 2v2, and 3v3 Versus matches!
# Features a sunken central duel courtyard (y=0.0) + elevated upper temple terraces & side balconies (y=3.8m)
# connected by 4 wide climbable carved stone staircases, Torii gates, corner pagodas & Day/Night lighting!

func _ready() -> void:
	StoryEnv._load_rock_assets()

	var is_day := GameState.is_daytime(true)
	var sun := DirectionalLight3D.new()
	if is_day:
		sun.rotation_degrees = Vector3(-44.0, 36.0, 0.0)
		sun.light_color = Color(1.0, 0.96, 0.88)
		sun.light_energy = 1.35
	else:
		sun.rotation_degrees = Vector3(-36.0, 32.0, 0.0)
		sun.light_color = Color(0.84, 0.90, 1.0)
		sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)

	JapaneseTheme.apply_sky_lighting(self, Vector3.ZERO, 0, is_day)

	var floor_mat := StoryEnv._std_mat(Color(0.48, 0.42, 0.38), 0.82)
	var upper_mat := StoryEnv._flagstone_mat(
		Color(0.52, 0.47, 0.42), Color(0.40, 0.36, 0.32),
		Color(0.14, 0.12, 0.11), Color(0.20, 0.28, 0.18), 0.36, 0.76)
	var wall_mat := StoryEnv._flagstone_mat(
		Color(0.36, 0.34, 0.30), Color(0.26, 0.25, 0.22),
		Color(0.09, 0.09, 0.08), Color(0.14, 0.24, 0.16), 0.45, 0.80)
	var roof_mat := StoryEnv._std_mat(Color(0.18, 0.34, 0.52), 0.34, 0.16)
	var wood_mat := StoryEnv._std_mat(Color(0.44, 0.14, 0.10), 0.52)
	var gold_trim := StoryEnv._std_mat(Color(0.92, 0.76, 0.32), 0.32, 0.58)
	var window_mat := StoryEnv._std_mat(Color(1.0, 0.78, 0.36), 0.25, 0.0, Color(1.0, 0.68, 0.22), 1.9 if not is_day else 0.7)
	var water_mat := StoryEnv._water_mat(
		Color(0.04, 0.16, 0.34, 0.94) if is_day else Color(0.03, 0.10, 0.22, 0.94),
		Color(0.14, 0.48, 0.72, 0.88) if is_day else Color(0.10, 0.34, 0.56, 0.88),
		Color(0.95, 0.98, 1.0), 0.85)

	# 1. Surrounding Spirit Sea
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(460.0, 460.0)
	sp.subdivide_width = 36
	sp.subdivide_depth = 36
	sea.mesh = sp
	sea.material_override = water_mat
	sea.position = Vector3(0.0, -2.2, 0.0)
	add_child(sea)

	# 2. Wide-Open Lower Central Combat Courtyard (y = 0.0, 96m x 96m — spacious & never cramped!)
	Fx.ground_crater_color = Color(0.50, 0.44, 0.39)
	StoryEnv._solid_box(self, Vector3(0.0, -0.6, 0.0), Vector3(96.0, 1.2, 96.0), floor_mat)

	# Center Golden Spirit Ring inlaid on the lower floor
	var ring_m := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 12.4
	tor.outer_radius = 13.0
	tor.rings = 40
	ring_m.mesh = tor
	ring_m.material_override = gold_trim
	ring_m.scale = Vector3(1.0, 0.08, 1.0)
	ring_m.position.y = 0.03
	add_child(ring_m)

	# 3. Sleek Elevated Upper Temple Terraces (y = +2.6m) pushed wide outward so the arena feels huge & open!
	var up_h := 2.6
	# North Upper Terrace (z = -32 to -48) & South Upper Terrace (z = +32 to +48)
	StoryEnv._solid_box(self, Vector3(0.0, up_h * 0.5, -40.0), Vector3(96.0, up_h, 16.0), upper_mat)
	StoryEnv._solid_box(self, Vector3(0.0, up_h * 0.5, 40.0), Vector3(96.0, up_h, 16.0), upper_mat)
	# East & West Elevated Side Balconies (x = ±42, z = -32 to +32) forming a continuous upper battle ring!
	StoryEnv._solid_box(self, Vector3(-42.0, up_h * 0.5, 0.0), Vector3(12.0, up_h, 64.0), upper_mat)
	StoryEnv._solid_box(self, Vector3(42.0, up_h * 0.5, 0.0), Vector3(12.0, up_h, 64.0), upper_mat)

	# 4. Wide Gentle Climbable Carved Stone Staircases (14m wide, y = 0.0 -> +2.6m)
	# North staircases (climbing toward -Z)
	StoryEnv._make_staircase(self, Vector3(-16.0, 0.0, -23.0), 12.0, up_h, 9.0, 0.0, floor_mat, wall_mat, Color(1.0, 0.64, 0.22))
	StoryEnv._make_staircase(self, Vector3(16.0, 0.0, -23.0), 12.0, up_h, 9.0, 0.0, floor_mat, wall_mat, Color(1.0, 0.64, 0.22))
	# South staircases (climbing toward +Z)
	StoryEnv._make_staircase(self, Vector3(-16.0, 0.0, 23.0), 12.0, up_h, 9.0, 180.0, floor_mat, wall_mat, Color(0.32, 0.82, 1.0))
	StoryEnv._make_staircase(self, Vector3(16.0, 0.0, 23.0), 12.0, up_h, 9.0, 180.0, floor_mat, wall_mat, Color(0.32, 0.82, 1.0))

	# 5. Outer Perimeter Balustrades on the Upper Level (y = +2.6m)
	StoryEnv._make_balustrade(self, Vector3(-47.0, up_h, -47.0), Vector3(47.0, up_h, -47.0), wall_mat, gold_trim)
	StoryEnv._make_balustrade(self, Vector3(-47.0, up_h, 47.0), Vector3(47.0, up_h, 47.0), wall_mat, gold_trim)
	StoryEnv._make_balustrade(self, Vector3(-47.0, up_h, -47.0), Vector3(-47.0, up_h, 47.0), wall_mat, gold_trim)
	StoryEnv._make_balustrade(self, Vector3(47.0, up_h, -47.0), Vector3(47.0, up_h, 47.0), wall_mat, gold_trim)

	# 6. Grand Twin Torii Gates perched atop the North & South Upper Terraces!
	StoryEnv._make_torii_arch(self, Vector3(0.0, up_h, -42.0), 18.0, 9.6, wood_mat, roof_mat, wall_mat, Color(1.0, 0.56, 0.18))
	StoryEnv._make_torii_arch(self, Vector3(0.0, up_h, 42.0), 18.0, 9.6, wood_mat, roof_mat, wall_mat, Color(0.32, 0.82, 1.0))

	# 7. Four Elemental Corner Pagodas & Braziers on the Upper Corners (Air, Water, Earth, Fire)
	var corner_data := [
		[Vector3(-42.0, up_h, -42.0), Color(0.96, 0.72, 0.24), 45.0],   # Air
		[Vector3(42.0, up_h, -42.0),  Color(0.24, 0.78, 1.00), -45.0],  # Water
		[Vector3(-42.0, up_h, 42.0),  Color(0.28, 0.72, 0.36), 135.0],  # Earth
		[Vector3(42.0, up_h, 42.0),   Color(0.98, 0.28, 0.12), -135.0], # Fire
	]
	for cd in corner_data:
		var cpos: Vector3 = cd[0]
		var ccol: Color = cd[1]
		var crot: float = float(cd[2])
		StoryEnv._make_pagoda(self, cpos, 2, 9.0, roof_mat, wood_mat, wall_mat, window_mat, crot)
		StoryEnv._make_brazier(self, Vector3(cpos.x * 0.78, up_h, cpos.z * 0.78), wall_mat, ccol)

	# 8. Symmetrical Tactical Photogrammetry Rock Cover on the Wide Lower Ring
	var cover_rock := StoryEnv._monolith_scene if StoryEnv._monolith_scene != null else StoryEnv._boulder_scene
	for rp in [
		[Vector3(-22.0, 0.0, -9.0), 3.4, 0.92, 30.0],
		[Vector3(22.0, 0.0, -9.0),  3.4, 0.92, 210.0],
		[Vector3(-22.0, 0.0, 9.0),  3.4, 0.92, 145.0],
		[Vector3(22.0, 0.0, 9.0),   3.4, 0.92, 325.0],
	]:
		StoryEnv._place_rock_prop(self, cover_rock, rp[0], float(rp[1]), float(rp[2]), float(rp[3]), true)

	# 9. Lantern Posts & Cherry Blossom Trees along the Upper Side Balconies
	for s in [-1.0, 1.0]:
		StoryEnv._make_lantern_post(self, Vector3(s * 38.0, up_h, 0.0), wood_mat, Color(1.0, 0.64, 0.22), not is_day)
		StoryEnv._make_tree(self, Vector3(s * 42.0, up_h, -16.0), Color(0.84, 0.44, 0.58), 1.15)
		StoryEnv._make_tree(self, Vector3(s * 42.0, up_h, 16.0), Color(0.84, 0.44, 0.58), 1.15)

	# 10. Towering Real Photogrammetry Cliffs framing the Horizon
	var cliff_src := StoryEnv._cliff_scene if StoryEnv._cliff_scene != null else StoryEnv._monolith_scene
	for i in 8:
		var ang := TAU * float(i) / 8.0 + 0.35
		var dist := 82.0 if i % 2 == 0 else 92.0
		StoryEnv._place_rock_prop(self, cliff_src, Vector3(cos(ang) * dist, -5.0, sin(ang) * dist), 46.0, 1.65, rad_to_deg(ang), false)

	# 11. Floating Spirit Islands hovering high in the sky with miniature pagodas!
	var isl_mat := StoryEnv._std_mat(Color(0.34, 0.28, 0.26), 0.90)
	for fi in [
		[Vector3(-62.0, 26.0, -78.0), 11.0, 16.0],
		[Vector3(64.0, 30.0, -82.0),  12.5, 18.0],
		[Vector3(-76.0, 24.0, 48.0),  10.0, 14.0],
		[Vector3(74.0, 28.0, 52.0),   11.5, 16.0],
	]:
		var fpos: Vector3 = fi[0]
		var frad: float = float(fi[1])
		var fh: float = float(fi[2])
		var isl := Node3D.new()
		isl.position = fpos
		add_child(isl)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = frad
		cm.bottom_radius = 0.6
		cm.height = fh
		cm.radial_segments = 7
		cone.mesh = cm
		cone.material_override = isl_mat
		cone.position.y = -fh * 0.5
		isl.add_child(cone)
		StoryEnv._make_pagoda(isl, Vector3(0.0, 0.0, 0.0), 2, frad * 0.65, roof_mat, wood_mat, wall_mat, window_mat, randf() * 360.0)
		var tw := isl.create_tween().set_loops()
		tw.tween_property(isl, "position:y", fpos.y + 2.2, 3.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(isl, "position:y", fpos.y - 2.2, 3.6).set_trans(Tween.TRANS_SINE)

	# 12. Monumental Spirit Tree with sweeping gnarled roots & lush violet canopy overlooking the East Balcony!
	_build_spirit_tree(Vector3(44.0, up_h, -4.0))


func _build_spirit_tree(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var bark := StoryEnv._std_mat(Color(0.24, 0.15, 0.10), 0.92)
	var violet := StoryEnv._std_mat(Color(0.46, 0.34, 0.72), 0.76)

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 2.0
	tm.bottom_radius = 3.2
	tm.height = 14.0
	tm.radial_segments = 10
	trunk.mesh = tm
	trunk.material_override = bark
	trunk.position.y = 7.0
	root.add_child(trunk)

	for i in 5:
		var ang := TAU * float(i) / 5.0
		var r_mesh := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.65
		rm.bottom_radius = 1.25
		rm.height = 8.5
		rm.radial_segments = 7
		r_mesh.mesh = rm
		r_mesh.material_override = bark
		r_mesh.position = Vector3(cos(ang) * 3.8, 2.2, sin(ang) * 3.8)
		r_mesh.rotation_degrees = Vector3(sin(ang) * 42.0, 0.0, -cos(ang) * 42.0)
		root.add_child(r_mesh)

	for ci in 8:
		var ang := TAU * float(ci) / 8.0
		var can := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = randf_range(5.2, 7.4)
		sm.height = sm.radius * 0.95
		sm.radial_segments = 12
		sm.rings = 7
		can.mesh = sm
		can.material_override = violet
		can.position = Vector3(cos(ang) * 5.6, 15.2 + randf_range(-1.2, 1.8), sin(ang) * 5.6)
		root.add_child(can)
