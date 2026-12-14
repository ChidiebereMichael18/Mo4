class_name Fx
extends RefCounted

# Element numbers: 0 air, 1 water, 2 earth, 3 fire, 4 metal
const COLORS := [
	Color(0.92, 0.97, 1.0),
	Color(0.55, 0.82, 1.0),
	Color(0.55, 0.42, 0.25),
	Color(1.0, 0.55, 0.1),
	Color(0.76, 0.82, 0.88),
]
const MAX_DEBRIS := 20

static var fire_scene: PackedScene      # your fireball scene: its real flames are reused
static var water_mat: Material          # the water stream material
static var rock_scenes: Array = []      # boulder model for thrown Earth shots
static var big_rock_scene: PackedScene  # Big Rock 1B monolith for Earth Shield & Heavy
static var moon_rock_scene: PackedScene # Moon Rock sculpted organic rock for Light, Stomp & Surf
static var ground_crater_color := Color(0.52, 0.46, 0.40) # Auto-matched to each arena/story floor color!


static func setup(elements: Array, defenses: Array) -> void:
	if elements.size() > 3 and elements[3] != null:
		fire_scene = elements[3]
	if elements.size() > 1 and elements[1] != null:
		var w = elements[1].instantiate()
		var sm = w.get_node_or_null("StreamMain")
		if sm != null:
			water_mat = sm.material_override
		w.free()
	rock_scenes.clear()
	if ResourceLoader.exists("res://assets/rocks/moon_rock_03_1k.gltf"):
		moon_rock_scene = load("res://assets/rocks/moon_rock_03_1k.gltf")
	if ResourceLoader.exists("res://assets/rocks/scene.gltf"):
		var b_ps: PackedScene = load("res://assets/rocks/scene.gltf")
		if b_ps != null:
			rock_scenes.append(b_ps)
	if ResourceLoader.exists("res://assets/rocks/big_rock_1b/scene.gltf"):
		big_rock_scene = load("res://assets/rocks/big_rock_1b/scene.gltf")
	if rock_scenes.is_empty() and moon_rock_scene != null:
		rock_scenes.append(moon_rock_scene)
	if rock_scenes.is_empty() and big_rock_scene != null:
		rock_scenes.append(big_rock_scene)


# ---------- Impact: soft, short feedback ----------
static func burst(parent: Node, pos: Vector3, element: int, strong := false, variant := 0, leave_debris := true) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	match element:
		0:
			_wind(parent, pos, strong)
		1:
			_splash(parent, pos, strong, variant == 1)
		2:
			# Crisp angular light-stone chips + clean shockwave ring (ONE unified rock color, NO dust storm!)
			ring(parent, pos, Color(0.78, 0.76, 0.72, 0.65), 1.9 if strong else 1.2, 0.22)
			var bm := BoxMesh.new()
			bm.size = Vector3(0.10, 0.08, 0.12)
			bm.material = _unshaded()
			_cpu(parent, pos, bm, 12 if strong else 6, 0.28, 3.6, 6.8, Vector3(0, -14.0, 0), Color(0.72, 0.70, 0.66, 0.96))
		3:
			# Short, compact flame puff (no long trail)
			_flames(parent, pos, 0.42 if strong else 0.28, variant == 1, 0.24 if strong else 0.16, false)
		4:
			# Metallic steel sparks
			ring(parent, pos, Color(0.85, 0.90, 0.98, 0.8), 2.2 if strong else 1.4, 0.22)
			var sp := SphereMesh.new()
			sp.radius = 0.05
			sp.height = 0.10
			sp.material = _unshaded()
			_cpu(parent, pos, sp, 16 if strong else 9, 0.30, 4.0, 8.5, Vector3(0, -10.0, 0), Color(1.0, 0.92, 0.65, 0.9))
	if leave_debris and element != 0 and element != 4:
		_later(parent, pos, element, variant, strong)


static func _later(parent: Node, pos: Vector3, element: int, variant: int, strong: bool) -> void:
	var tree := parent.get_tree()
	await tree.physics_frame
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	match element:
		1:
			if variant == 1:
				_shards(parent, pos, 4 if strong else 2)
			else:
				_puddle(parent, pos)
		2:
			rock_chunks(parent, pos, 3 if strong else 2)
		3:
			if strong:
				_ground_fire(parent, pos, variant == 1)


static func _trim(tree: SceneTree, add: int) -> void:
	var old := tree.get_nodes_in_group("debris")
	var over := old.size() + add - MAX_DEBRIS
	for i in range(maxi(over, 0)):
		if i < old.size() and is_instance_valid(old[i]):
			old[i].queue_free()


# ---------- Air ----------
static func _wind(parent: Node, pos: Vector3, strong: bool) -> void:
	ring(parent, pos, Color(0.95, 0.98, 1.0, 0.55), 2.4 if strong else 1.7, 0.3, 0.0)
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.28
	s.material = _unshaded()
	_cpu(parent, pos, s, 12 if strong else 8, 0.35, 3.0, 6.0, Vector3.ZERO, Color(1, 1, 1, 0.55))


# ---------- Water ----------
static func _splash(parent: Node, pos: Vector3, strong: bool, ice: bool) -> void:
	var col := Color(0.85, 0.96, 1.0, 0.6) if ice else Color(0.55, 0.82, 1.0, 0.55)
	ring(parent, pos, col, 2.2 if strong else 1.6, 0.3, 0.0)
	var s := SphereMesh.new()
	s.radius = 0.09
	s.height = 0.18
	s.material = _unshaded()
	_cpu(parent, pos, s, 24 if strong else 14, 0.45, 2.5, 6.0, Vector3(0, -12, 0), col)


static func _puddle(parent: Node, pos: Vector3) -> void:
	_trim(parent.get_tree(), 1)
	var fp := _floor_point(parent, pos)
	if fp == Vector3.INF:
		return
	var puddle := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var r := randf_range(0.5, 1.0)
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.025
	puddle.mesh = cyl
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.6, 0.85, 1.0, 0.42)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 0.1
	puddle.material_override = pm
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puddle.add_to_group("debris")
	parent.add_child(puddle)
	puddle.global_position = fp + Vector3(0, 0.02, 0)
	parent.get_tree().create_timer(randf_range(2.0, 3.2)).timeout.connect(_fade.bind(puddle, puddle))


static func _shards(parent: Node, pos: Vector3, count: int) -> void:
	var tree := parent.get_tree()
	_trim(tree, count)
	for i in count:
		var body := RigidBody3D.new()
		body.collision_layer = 8
		body.collision_mask = 1
		body.add_to_group("debris")
		var s := randf_range(0.08, 0.15)
		var pr := PrismMesh.new()
		pr.size = Vector3(s, s * 1.3, s)
		var mesh := MeshInstance3D.new()
		mesh.mesh = pr
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.75, 0.92, 1.0, 0.6)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.1
		mesh.material_override = mat
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = pr.size * 0.8
		cs.shape = bs
		body.add_child(cs)
		body.add_child(mesh)
		parent.add_child(body)
		body.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0.15, randf_range(-0.25, 0.25))
		body.linear_velocity = Vector3(randf_range(-1.6, 1.6), randf_range(1.5, 3.0), randf_range(-1.6, 1.6))
		body.angular_velocity = Vector3(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
		tree.create_timer(randf_range(1.8, 3.0)).timeout.connect(_fade.bind(body, mesh))


# ---------- Earth: flat slab/plank debris that settles cleanly on the floor ----------
static func rock_chunks(parent: Node, pos: Vector3, count: int) -> void:
	var tree := parent.get_tree()
	_trim(tree, count)
	var safe_count := mini(count, 3)

	for i in safe_count:
		var body := RigidBody3D.new()
		body.collision_layer = 8
		body.collision_mask = 1
		body.mass = 0.9
		var pm := PhysicsMaterial.new()
		pm.friction = 0.9
		pm.bounce = 0.02
		body.physics_material_override = pm
		body.add_to_group("debris")

		var w := randf_range(0.22, 0.42)
		var h := randf_range(0.04, 0.08)
		var visual: Node3D

		if rock_scenes.size() > 0:
			visual = make_slab(rock_scenes[randi() % rock_scenes.size()], w, h)
		else:
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(w, h, w * randf_range(0.5, 0.9))
			mi.mesh = b
			var mat := StandardMaterial3D.new()
			var g := randf_range(0.38, 0.56)
			mat.albedo_color = Color(g * 1.06, g * 0.92, g * 0.76)
			mat.roughness = 0.92
			mi.material_override = mat
			mi.position.y = h * 0.5
			visual = Node3D.new()
			visual.add_child(mi)

		visual.rotation.y = randf() * TAU

		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(w * 0.9, maxf(h, 0.05), w * 0.75)
		cs.shape = bs
		body.add_child(cs)
		body.add_child(visual)
		parent.add_child(body)

		body.global_position = pos + Vector3(randf_range(-0.25, 0.25), 0.1, randf_range(-0.25, 0.25))
		body.linear_velocity = Vector3(randf_range(-1.2, 1.2), randf_range(0.8, 1.8), randf_range(-1.2, 1.2))
		body.angular_velocity = Vector3(randf_range(-2.0, 2.0), randf_range(-3.0, 3.0), randf_range(-2.0, 2.0))

		tree.create_timer(randf_range(1.6, 2.5)).timeout.connect(_fade.bind(body, visual))


# ---------- Fire: short flame puffs that clear quickly ----------
static func _ground_fire(parent: Node, pos: Vector3, blue: bool) -> void:
	_trim(parent.get_tree(), 1)
	var fp := _floor_point(parent, pos)
	if fp == Vector3.INF:
		return
	var h := _flames(parent, fp + Vector3(0, 0.04, 0), 0.45, blue, 0.45, false)
	h.add_to_group("debris")


static func hand_water(hand_node: Node3D) -> Node3D:
	var holder := Node3D.new()
	hand_node.add_child(holder)
	holder.position = Vector3.ZERO
	var gs := hand_node.global_transform.basis.get_scale()
	if gs.x > 0.0001 and gs.y > 0.0001 and gs.z > 0.0001:
		holder.scale = Vector3(1.0 / gs.x, 1.0 / gs.y, 1.0 / gs.z)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.84, 1.0, 0.62)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.06
	mat.emission_enabled = true
	mat.emission = Color(0.25, 0.65, 1.0)
	mat.emission_energy_multiplier = 0.45

	var ball := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.12
	sph.height = 0.24
	ball.mesh = sph
	ball.material_override = water_mat if water_mat != null else mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ball)

	# Continuous flowing water droplet ribbon that trails behind the sweeping hand
	var trail := CPUParticles3D.new()
	trail.amount = 26
	trail.lifetime = 0.42
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.09
	trail.direction = Vector3.UP
	trail.spread = 45.0
	trail.gravity = Vector3(0.0, -3.5, 0.0)
	trail.initial_velocity_min = 0.2
	trail.initial_velocity_max = 0.8
	var ds := SphereMesh.new()
	ds.radius = 0.065
	ds.height = 0.13
	ds.material = _unshaded()
	trail.mesh = ds
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.1))
	trail.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(0.55, 0.88, 1.0, 0.85))
	g.set_color(1, Color(0.85, 0.96, 1.0, 0.0))
	trail.color_ramp = g
	holder.add_child(trail)

	return holder


static func _flames(parent: Node, pos: Vector3, scl: float, blue: bool, life: float, light: bool) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = pos
	holder.scale = Vector3.ONE * scl
	if fire_scene != null:
		var src: Node = fire_scene.instantiate()
		for n in src.find_children("*", "GPUParticles3D", true, false):
			var d := n.duplicate() as GPUParticles3D
			d.lifetime = minf(d.lifetime, maxf(life, 0.12))
			holder.add_child(d)
			d.position = Vector3.ZERO
			d.emitting = true
		if light:
			for l in src.find_children("*", "OmniLight3D", true, false):
				var dl := l.duplicate() as OmniLight3D
				holder.add_child(dl)
				dl.position = Vector3(0, 0.5, 0)
				dl.light_energy = 0.45
		src.free()
	else:
		var s := SphereMesh.new()
		s.radius = 0.08
		s.height = 0.16
		s.material = _unshaded()
		_cpu(holder, pos, s, 12, life, 0.8, 2.0, Vector3(0, 1.5, 0), Color(1.0, 0.5, 0.1, 0.7))
	if blue:
		recolor_fire(holder, Color(0.3, 0.55, 1.0), Color(0.75, 0.92, 1.0))
	parent.get_tree().create_timer(life).timeout.connect(_stop_flames.bind(holder))
	return holder


static func _stop_flames(holder: Node3D) -> void:
	if not is_instance_valid(holder):
		return
	for p in holder.find_children("*", "GPUParticles3D", true, false):
		p.emitting = false
	for p in holder.find_children("*", "CPUParticles3D", true, false):
		p.emitting = false
	for l in holder.find_children("*", "OmniLight3D", true, false):
		holder.create_tween().tween_property(l, "light_energy", 0.0, 0.25)
	holder.get_tree().create_timer(0.25).timeout.connect(holder.queue_free)


# ---------- Shared helpers ----------
static func ring(parent: Node, pos: Vector3, col: Color, to_scale: float, t: float, tilt_deg := 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var m := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.44
	tor.outer_radius = 0.5
	m.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	m.global_position = pos
	m.rotation_degrees = Vector3(tilt_deg, randf() * 360.0, 0.0)
	m.scale = Vector3.ONE * 0.35
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * to_scale, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, t)
	tw.chain().tween_callback(m.queue_free)


static func _unshaded() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


static func _cpu(parent: Node, pos: Vector3, mesh: Mesh, amount: int, life: float, vmin: float, vmax: float, grav: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.amount = amount
	p.lifetime = life
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = grav
	p.color = col
	p.mesh = mesh
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	parent.get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


static func _fade(body: Node, mesh: Node3D) -> void:
	if not is_instance_valid(body) or not is_instance_valid(mesh) or not mesh.is_inside_tree():
		return
	var tw := mesh.create_tween()
	tw.tween_property(mesh, "scale", Vector3.ZERO, 0.3)
	tw.tween_callback(body.queue_free)


static func _floor_point(parent: Node, pos: Vector3) -> Vector3:
	var n3 := parent as Node3D
	if n3 == null:
		return Vector3.INF
	var space := n3.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.0, 0), pos + Vector3(0, -40.0, 0), 1)
	var ex: Array[RID] = []
	for g in ["player", "enemies"]:
		for n in parent.get_tree().get_nodes_in_group(g):
			if n is CollisionObject3D:
				ex.append(n.get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return Vector3.INF
	return hit["position"]


static func explode(parent: Node, pos: Vector3, radius: float, damage: float, element: int, shooter: Node, knockdown := false) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	burst(parent, pos, element, true)
	var tree := parent.get_tree()
	var hit_any := false
	var seen := {}
	for group in ["fighters", "player", "enemies"]:
		for t in tree.get_nodes_in_group(group):
			if seen.has(t):
				continue
			seen[t] = true
			if t == shooter or not t.has_method("take_damage") or t.get("dead"):
				continue
			if not Teams.is_enemy(shooter, t):
				continue
			var off: Vector3 = t.global_position + Vector3(0, 1.0, 0) - pos
			var d := off.length()
			if d > radius:
				continue
			var dir := Vector3(off.x, 0.0, off.z)
			dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
			t.set_meta("hit_element", element)
			t.take_damage(damage * (1.0 - 0.5 * d / radius), dir * 3.0)
			burst(parent, t.global_position + Vector3(0, 1.0, 0), element, false)
			if knockdown and t.has_method("knock_down"):
				t.knock_down(dir)
			hit_any = true
	if hit_any:
		if knockdown:
			hit_stop(tree, 0.055)
		if is_instance_valid(shooter) and shooter.has_method("on_hit_landed"):
			shooter.on_hit_landed(damage)


static var _hit_stop_active := false

static func hit_stop(tree: SceneTree, duration := 0.05) -> void:
	if tree == null or _hit_stop_active or tree.paused:
		return
	_hit_stop_active = true
	Engine.time_scale = 0.08
	await tree.create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false


static func deflect_burst(parent: Node, pos: Vector3, element: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col: Color = COLORS[element] if element >= 0 and element < COLORS.size() else Color.WHITE
	ring(parent, pos, Color(1.0, 0.96, 0.7, 0.9), 2.8, 0.25, 0.0)
	ring(parent, pos, Color(col, 0.8), 2.1, 0.22, 90.0)
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.16
	s.material = _unshaded()
	_cpu(parent, pos, s, 16, 0.3, 4.0, 8.0, Vector3.ZERO, Color(1.0, 0.95, 0.75, 0.85))


static func reaction_burst(parent: Node, pos: Vector3, reaction: String) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col := Color(0.9, 0.92, 0.95, 0.65)
	var scale_r := 3.0
	match reaction:
		"steam":
			col = Color(0.92, 0.95, 1.0, 0.65)
			scale_r = 3.4
		"lava":
			col = Color(1.0, 0.38, 0.08, 0.85)
			scale_r = 3.2
		"frost":
			col = Color(0.7, 0.93, 1.0, 0.75)
			scale_r = 2.8
		"blaze":
			col = Color(1.0, 0.62, 0.15, 0.85)
			scale_r = 3.6
		"dust":
			col = Color(0.75, 0.65, 0.48, 0.65)
			scale_r = 3.0
		"mud":
			col = Color(0.42, 0.34, 0.24, 0.75)
			scale_r = 2.6
	ring(parent, pos, col, scale_r, 0.35, 0.0)
	var s := SphereMesh.new()
	s.radius = 0.16 if reaction == "steam" else 0.11
	s.height = s.radius * 2.0
	s.material = _unshaded()
	_cpu(parent, pos, s, 20, 0.45, 2.5, 6.5, Vector3(0, 2.5 if reaction == "steam" else -5.0, 0), col)


static func to_ice(root: Node3D) -> void:
	for n in root.get_children():
		if n is CollisionShape3D:
			continue
		if n is Node3D:
			n.visible = false
	var mat := _ice_crystal_mat()
	# Main razor-sharp crystalline ice lance + twin angled side shards
	for spec in [
		[Vector3.ZERO, 0.22, 1.55, Vector3(-90.0, 0.0, 0.0)],
		[Vector3(0.14, 0.0, 0.28), 0.11, 0.85, Vector3(-86.0, 8.0, 0.0)],
		[Vector3(-0.14, 0.0, 0.28), 0.11, 0.85, Vector3(-86.0, -8.0, 0.0)],
	]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = float(spec[1])
		c.height = float(spec[2])
		c.radial_segments = 6
		c.rings = 1
		m.mesh = c
		m.position = spec[0]
		m.rotation_degrees = spec[3]
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)


static func _ice_crystal_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.66, 0.92, 1.0, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.06
	mat.metallic = 0.12
	mat.emission_enabled = true
	mat.emission = Color(0.32, 0.78, 1.0)
	mat.emission_energy_multiplier = 0.55
	return mat


static func recolor_fire(root: Node, a: Color, b: Color) -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([a, b, Color(b.r, b.g, b.b, 0.0)])
	var tex := GradientTexture1D.new()
	tex.gradient = g
	for n in root.find_children("*", "GPUParticles3D", true, false):
		var pm = n.process_material
		if pm is ParticleProcessMaterial:
			var c: ParticleProcessMaterial = pm.duplicate()
			c.color_ramp = tex
			n.process_material = c
	for l in root.find_children("*", "OmniLight3D", true, false):
		l.light_color = a


static var _dark_rock_mat_cache: StandardMaterial3D = null

static func _dark_rock_mat() -> StandardMaterial3D:
	if _dark_rock_mat_cache != null:
		return _dark_rock_mat_cache
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.35, 0.34)
	mat.roughness = 0.92
	if ResourceLoader.exists("res://assets/rocks/textures/DefaultMaterial_baseColor.jpeg"):
		mat.albedo_texture = load("res://assets/rocks/textures/DefaultMaterial_baseColor.jpeg")
	if ResourceLoader.exists("res://assets/rocks/textures/DefaultMaterial_normal.jpeg"):
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/rocks/textures/DefaultMaterial_normal.jpeg")
	_dark_rock_mat_cache = mat
	return mat


static func slam_crater(parent: Node, pos: Vector3) -> void:
	# Cinematic ground-impact rock crater burst when a fighter slams onto the floor from a heavy knockdown!
	if parent == null or not parent.is_inside_tree():
		return
	ring(parent, pos + Vector3(0.0, 0.10, 0.0), Color(0.82, 0.80, 0.75, 0.85), 3.4, 0.34)
	burst(parent, pos + Vector3(0.0, 0.25, 0.0), 2, true, 0, false)
	if parent.has_node("/root/Audio"):
		parent.get_node("/root/Audio").call("sfx", "earth", pos, -1.5, 0.10, 0.85)
	var crater_mat := StandardMaterial3D.new()
	crater_mat.albedo_color = ground_crater_color
	crater_mat.roughness = 0.85
	var count := 7
	for i in count:
		var ang := TAU * float(i) / float(count) + randf_range(-0.18, 0.18)
		var dist := randf_range(1.15, 1.85)
		var w := randf_range(0.55, 0.92)
		var hm := randf_range(0.85, 1.30)
		var rock := _spawn_real_rock(w, hm)
		for rm in rock.find_children("*", "MeshInstance3D", true, false):
			var rmi := rm as MeshInstance3D
			if rmi != null:
				rmi.material_override = crater_mat
		var rh: float = float(rock.get_meta("h", 0.9))
		parent.add_child(rock)
		rock.global_position = Vector3(pos.x + cos(ang) * dist, pos.y - rh, pos.z + sin(ang) * dist)
		rock.rotation = Vector3(sin(ang) * 0.42, ang + randf_range(-0.4, 0.4), -cos(ang) * 0.42)
		var tw := rock.create_tween()
		tw.tween_property(rock, "global_position:y", pos.y - 0.12, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.95)
		tw.tween_property(rock, "global_position:y", pos.y - rh - 0.25, 0.35)
		tw.tween_callback(rock.queue_free)


static func earth_heavy_wave(parent: Node, origin: Vector3, aim: Vector3, shooter: Node, dmg_mult := 1.0) -> void:
	# Earth Heavy (H - Leg Sweep): wide 3-lane crescent rupture of rising ground rocks that launches & knocks down!
	if parent == null or not parent.is_inside_tree():
		return
	var flat := Vector3(aim.x, 0.0, aim.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD
	var side := flat.cross(Vector3.UP).normalized()
	var tree := parent.get_tree()
	var team := -9
	if is_instance_valid(shooter):
		team = int(shooter.get_meta("team", -9))
	if is_instance_valid(shooter) and shooter.has_node("/root/Audio"):
		shooter.get_node("/root/Audio").call("sfx", "earth2", origin, 1.0, 0.06, 1.3)
	ring(parent, origin + Vector3(0.0, 0.08, 0.0), Color(0.78, 0.76, 0.72, 0.72), 3.4, 0.28)

	var hit_set := {}
	var rows := 5
	for i in rows:
		var idx: int = i
		tree.create_timer(float(idx) * 0.055).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			var dist := 2.2 + float(idx) * 2.5
			var spread := 1.4 + float(idx) * 0.55
			for lane_val in [-1.0, 0.0, 1.0]:
				var lane: float = float(lane_val)
				var pt := origin + flat * dist + side * (lane * spread)
				var w := lerpf(0.90, 1.45, float(idx) / float(rows - 1)) * (1.1 if lane == 0.0 else 0.85)
				var hm := lerpf(1.05, 1.50, float(idx) / float(rows - 1))
				var rock := _spawn_real_rock(w, hm)
				var rh: float = float(rock.get_meta("h", 1.3))
				parent.add_child(rock)
				rock.global_position = Vector3(pt.x, origin.y - rh, pt.z)
				rock.rotation = Vector3(randf_range(-0.18, 0.18), atan2(flat.x, flat.z) + lane * 0.25, randf_range(-0.18, 0.18))
				var tw := rock.create_tween()
				tw.tween_property(rock, "global_position:y", origin.y - 0.10, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.38)
				tw.tween_property(rock, "global_position:y", origin.y - rh - 0.2, 0.22)
				tw.tween_callback(rock.queue_free)

			var row_center := origin + flat * dist
			for f in tree.get_nodes_in_group("fighters"):
				if f == shooter or not is_instance_valid(f) or f.get("dead") or hit_set.has(f):
					continue
				if int(f.get_meta("team", -1)) == team:
					continue
				var off: Vector3 = f.global_position - row_center
				off.y = 0.0
				if off.length() <= spread + 1.6:
					hit_set[f] = true
					f.set_meta("hit_element", 2)
					f.set_meta("hit_light", false)
					if f is CharacterBody3D:
						(f as CharacterBody3D).velocity.y = maxf((f as CharacterBody3D).velocity.y, 7.2)
					f.take_damage(18.0 * dmg_mult, flat * 4.2)
					if f.has_method("knock_down"):
						f.knock_down(flat)
		)


static func earth_prison(target: Node3D, duration := 4.0) -> Node3D:
	# Neck-High Rock Encase: sculpted limestone slabs erupt around the target up to their neck (head sticks out!),
	# holding them trapped until time expires OR a kick/hit SHATTERS the stone!
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return null
	var old_p = target.get_meta("earth_prison", null)
	if old_p != null and is_instance_valid(old_p):
		(old_p as Node).queue_free()

	var holder := Node3D.new()
	holder.name = "EarthPrison"
	target.add_child(holder)

	# 4 overlapping sculpted stone shells wrapping legs, torso & arms cleanly up to neck height (~1.40m)
	var rock_src: PackedScene = big_rock_scene if big_rock_scene != null else moon_rock_scene
	for i in 4:
		var ang := TAU * float(i) / 4.0 + 0.4
		var r: Node3D
		if rock_src != null:
			r = make_rock(rock_src, 0.92, 1.42)
			apply_earth_rock_color(r)
		else:
			r = make_faceted_rock(0.55, 1.42, 0.55, 6)
		r.position = Vector3(cos(ang) * 0.22, -0.05, sin(ang) * 0.22)
		r.rotation.y = ang + randf_range(-0.3, 0.3)
		holder.add_child(r)

	holder.position.y = -1.55
	var tw := holder.create_tween()
	tw.tween_property(holder, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	target.set_meta("earth_prison", holder)
	ring(target.get_parent(), target.global_position + Vector3(0.0, 0.08, 0.0), Color(0.78, 0.76, 0.72, 0.85), 2.6, 0.32)

	target.get_tree().create_timer(duration).timeout.connect(func():
		if is_instance_valid(holder):
			shatter_earth_prison(target, Vector3.ZERO)
	)
	return holder


static func shatter_earth_prison(target: Node3D, push_dir := Vector3.ZERO) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var p = target.get_meta("earth_prison", null)
	if p == null or not is_instance_valid(p):
		target.set_meta("earth_prison", null)
		return false
	target.set_meta("earth_prison", null)
	(p as Node).queue_free()
	var par := target.get_parent()
	if par != null and par.is_inside_tree():
		var pos := target.global_position + Vector3(0.0, 0.95, 0.0)
		burst(par, pos, 2, true, 0, true)
		ring(par, target.global_position + Vector3(0.0, 0.1, 0.0), Color(0.84, 0.82, 0.78, 0.9), 3.4, 0.30)
		# Burst of flying angular limestone chunks when shattered!
		for i in 6:
			var ch := _spawn_real_rock(randf_range(0.32, 0.52), randf_range(0.7, 1.0))
			par.add_child(ch)
			ch.global_position = pos + Vector3(randf_range(-0.35, 0.35), randf_range(-0.4, 0.4), randf_range(-0.35, 0.35))
			var out_v := Vector3(randf_range(-1.0, 1.0), randf_range(0.4, 1.2), randf_range(-1.0, 1.0)).normalized()
			if push_dir.length() > 0.1:
				out_v = (out_v + push_dir.normalized() * 1.4).normalized()
			var ctw := ch.create_tween().set_parallel(true)
			ctw.tween_property(ch, "global_position", ch.global_position + out_v * randf_range(2.2, 4.4) + Vector3(0.0, -0.7, 0.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ctw.tween_property(ch, "rotation", Vector3(randf() * TAU, randf() * TAU, randf() * TAU), 0.45)
			ctw.tween_property(ch, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.22)
			ctw.chain().tween_callback(ch.queue_free)
	return true


static func earth_stomp_trail(parent: Node, origin: Vector3, aim: Vector3, shooter: Node, dmg_mult := 1.0) -> void:
	# Avatar Seismic Stomp: a rolling floor trail of 10 jagged rocks erupting sequentially out of the ground,
	# knocking down and pushing back every enemy in its path!
	if parent == null or not parent.is_inside_tree():
		return
	var flat := Vector3(aim.x, 0.0, aim.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.FORWARD
	var side := flat.cross(Vector3.UP).normalized()
	var tree := parent.get_tree()
	var team := -9
	if is_instance_valid(shooter):
		team = int(shooter.get_meta("team", -9))
	if shooter != null and is_instance_valid(shooter) and shooter.has_node("/root/Audio"):
		shooter.get_node("/root/Audio").call("sfx", "earth2", origin, 1.5, 0.06, 1.5)
	ring(parent, origin + Vector3(0.0, 0.1, 0.0), Color(COLORS[2], 0.8), 3.6, 0.35)

	var hit_set := {}
	var steps := 10
	for i in steps:
		var idx: int = i
		tree.create_timer(float(idx) * 0.065).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			var dist := 2.4 + float(idx) * 2.45
			var pt := origin + flat * dist + side * randf_range(-0.35, 0.35)
			var w := lerpf(0.95, 1.65, float(idx) / float(steps - 1))
			var h_m := lerpf(1.05, 1.55, float(idx) / float(steps - 1))
			var rock := _spawn_real_rock(w, h_m)
			var rh: float = float(rock.get_meta("h", 1.6))
			parent.add_child(rock)
			rock.global_position = Vector3(pt.x, origin.y - rh * 0.85, pt.z)
			rock.rotation = Vector3(randf_range(-0.18, 0.18), atan2(flat.x, flat.z) + randf_range(-0.4, 0.4), randf_range(-0.18, 0.18))

			var tw := rock.create_tween()
			tw.tween_property(rock, "global_position:y", origin.y - 0.12, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.55)
			tw.tween_property(rock, "global_position:y", origin.y - rh - 0.3, 0.28)
			tw.tween_callback(rock.queue_free)

			ring(parent, Vector3(pt.x, origin.y + 0.08, pt.z), Color(0.78, 0.76, 0.72, 0.60), w * 1.4, 0.25)
			if idx % 3 == 0 and is_instance_valid(shooter) and shooter.has_node("/root/Audio"):
				shooter.get_node("/root/Audio").call("sfx", "earth", pt, -2.0, 0.1, 0.7)

			# Knock down & push away every enemy caught in the rock trail!
			for f in tree.get_nodes_in_group("fighters"):
				if f == shooter or not is_instance_valid(f) or f.get("dead") or hit_set.has(f):
					continue
				if int(f.get_meta("team", -1)) == team:
					continue
				var off: Vector3 = f.global_position - pt
				off.y = 0.0
				if off.length() <= w + 1.45:
					hit_set[f] = true
					f.set_meta("hit_element", 2)
					f.set_meta("hit_light", false)
					f.take_damage(20.0 * dmg_mult, flat * 4.5)
					if f.has_method("knock_down"):
						f.knock_down(flat)
		)


static var _earth_stone_mat_cache: StandardMaterial3D = null

static func earth_rock_mat() -> StandardMaterial3D:
	# ONE unified stylized warm limestone-gray rock material for ALL Earthbending (light, heavy, shield, stomp, surf!)
	if _earth_stone_mat_cache != null:
		return _earth_stone_mat_cache
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.66, 0.62)
	mat.roughness = 0.88
	mat.metallic = 0.0
	_earth_stone_mat_cache = mat
	return mat


static func make_faceted_rock(rx: float, height: float, rz: float, sides := 6) -> MeshInstance3D:
	# Crisp flat-shaded angular faceted Avatar rock (no smooth spheres, no muddy textures!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_pts: Array[Vector3] = []
	var mid_pts: Array[Vector3] = []
	var top_pts: Array[Vector3] = []
	for i in sides:
		var a := TAU * float(i) / float(sides) + randf_range(-0.16, 0.16)
		var b_rad := randf_range(0.86, 1.12)
		var m_rad := randf_range(0.76, 1.06)
		var t_rad := randf_range(0.18, 0.42)
		base_pts.append(Vector3(cos(a) * rx * b_rad, 0.0, sin(a) * rz * b_rad))
		mid_pts.append(Vector3(cos(a + 0.18) * rx * m_rad, height * randf_range(0.46, 0.62), sin(a + 0.18) * rz * m_rad))
		top_pts.append(Vector3(cos(a + 0.08) * rx * t_rad, height * randf_range(0.86, 1.0), sin(a + 0.08) * rz * t_rad))
	var apex := Vector3(randf_range(-rx * 0.12, rx * 0.12), height * 1.04, randf_range(-rz * 0.12, rz * 0.12))
	var bot := Vector3(0.0, -0.02, 0.0)
	var add_tri := func(p0: Vector3, p1: Vector3, p2: Vector3):
		var n := (p1 - p0).cross(p2 - p0).normalized()
		st.set_normal(n); st.add_vertex(p0)
		st.set_normal(n); st.add_vertex(p1)
		st.set_normal(n); st.add_vertex(p2)
	for i in sides:
		var j := (i + 1) % sides
		# Lower wall facets
		add_tri.call(base_pts[i], base_pts[j], mid_pts[j])
		add_tri.call(base_pts[i], mid_pts[j], mid_pts[i])
		# Upper tapered facets
		add_tri.call(mid_pts[i], mid_pts[j], top_pts[j])
		add_tri.call(mid_pts[i], top_pts[j], top_pts[i])
		# Chiseled peak & base cap
		add_tri.call(top_pts[i], top_pts[j], apex)
		add_tri.call(base_pts[j], base_pts[i], bot)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = earth_rock_mat()
	return mi


static func apply_earth_rock_color(node: Node) -> void:
	var mat := earth_rock_mat()
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi != null:
			mi.material_override = mat


static func make_earth_slab(kind: String) -> Node3D:
	# Uses the real sculpted 3D rock models (Moon Rock for Light, Big Rock 1B for Heavy) recolored to ONE unified stone color!
	var root := Node3D.new()
	if kind == "heavy":
		var src: PackedScene = big_rock_scene if big_rock_scene != null else moon_rock_scene
		if src != null:
			var r := make_rock(src, 1.25, 1.05)
			apply_earth_rock_color(r)
			r.position.y = -float(r.get_meta("h", 1.2)) * 0.45
			root.add_child(r)
			return root
	var light_src: PackedScene = moon_rock_scene if moon_rock_scene != null else (rock_scenes[0] if rock_scenes.size() > 0 else big_rock_scene)
	if light_src != null:
		var w := 0.78 if kind == "pillar" else 0.66
		var hm := 1.15 if kind == "pillar" else 0.92
		var r := make_rock(light_src, w, hm)
		apply_earth_rock_color(r)
		r.position.y = -float(r.get_meta("h", 0.7)) * 0.45
		if kind == "pillar":
			r.scale = Vector3(0.82, 0.85, 1.38)
		root.add_child(r)
		return root
	var fallback := make_faceted_rock(0.36, 0.62, 0.24, 5)
	fallback.position.y = -0.30
	root.add_child(fallback)
	return root


static func make_rock(scene: PackedScene, width: float, height_mult := 1.0) -> Node3D:
	var holder := Node3D.new()
	var rock: Node3D = scene.instantiate()
	holder.add_child(rock)
	# If a rock model (like big_rock_1b) has missing/white textures, apply the dark basalt rock texture!
	for m in rock.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi == null:
			continue
		var mat: Material = mi.get_active_material(0)
		var needs_tex := mat == null
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture == null:
			needs_tex = true
		if needs_tex:
			mi.material_override = _dark_rock_mat()
	var box := _local_aabb(rock)
	var h := 1.0
	if box.size.x > 0.001:
		var s := width / maxf(box.size.x, box.size.z)
		rock.scale = Vector3(s, s * height_mult, s)
		rock.position = Vector3(
			-(box.position.x + box.size.x * 0.5) * s,
			-box.position.y * s * height_mult,
			-(box.position.z + box.size.z * 0.5) * s)
		h = box.size.y * s * height_mult
	holder.set_meta("h", h)
	return holder


static func _local_aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != root:
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


static func recenter_visual(root: Node3D) -> void:
	var box := _local_aabb(root)
	if box.size == Vector3.ZERO:
		return
	var c := box.position + box.size * 0.5
	for n in root.get_children():
		if n is Node3D and not (n is CollisionShape3D):
			(n as Node3D).position -= Vector3(c.x, 0.0, c.z)


static func water_spout() -> Node3D:
	var vis := Node3D.new()
	var script = load("res://scripts/water_stream.gd")
	if script == null or water_mat == null:
		return vis
	for i in 2:
		var a := TAU * float(i) / 2.0
		var m := MeshInstance3D.new()
		m.set_script(script)
		m.set("length", randf_range(2.8, 3.6))
		m.set("radius", 0.42)
		m.material_override = water_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 3.0
		m.rotation_degrees = Vector3(-90, 0, 0)
		m.position = Vector3(cos(a), 0.0, sin(a)) * 0.75
		vis.add_child(m)
	return vis


static func flip_body(model: Node3D, sgn: float, tree: SceneTree, t := 0.42) -> void:
	var tw := tree.create_tween()
	tw.tween_method(_flip_step.bind(model, sgn), 0.0, TAU, t)
	tw.tween_callback(_flip_end.bind(model))


static func _flip_step(a: float, model: Node3D, sgn: float) -> void:
	if not is_instance_valid(model):
		return
	var th := a * sgn
	model.rotation.x = th
	model.position = Basis(Vector3.UP, model.rotation.y) * Vector3(0.0, 1.0 - cos(th), -sin(th))


static func _flip_end(model: Node3D) -> void:
	if is_instance_valid(model):
		model.rotation.x = 0.0
		model.position = Vector3.ZERO


static func flash(model: Node, element: int, tree: SceneTree) -> void:
	# Brief hit tint. Overlapping hits used to save the previous flash as the "original" overlay,
	# leaving characters permanently white. Now each mesh's real overlay is stored once in meta
	# and restored only when the last pending flash ends.
	if model == null or tree == null or not is_instance_valid(model):
		return
	var col: Color = COLORS[element] if element >= 0 and element < COLORS.size() else Color(1.0, 0.55, 0.45)
	col.a = 0.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi == null:
			continue
		if not mi.has_meta("flash_orig"):
			mi.set_meta("flash_orig", mi.material_overlay)
		mi.set_meta("flash_count", int(mi.get_meta("flash_count", 0)) + 1)
		mi.material_overlay = mat
	await tree.create_timer(0.1).timeout
	for m in meshes:
		if not is_instance_valid(m):
			continue
		var mi := m as MeshInstance3D
		if mi == null:
			continue
		var cnt: int = int(mi.get_meta("flash_count", 1)) - 1
		mi.set_meta("flash_count", maxi(cnt, 0))
		if cnt <= 0:
			mi.material_overlay = mi.get_meta("flash_orig", null)
			mi.remove_meta("flash_orig")


# ---------- Rides and lifts ----------

static func make_slab(scene: PackedScene, width: float, thickness: float) -> Node3D:
	var holder := Node3D.new()
	var rock: Node3D = scene.instantiate()
	holder.add_child(rock)

	var box := _local_aabb(rock)
	if box.size.x > 0.001 and box.size.y > 0.001:
		var sxz := width / maxf(box.size.x, box.size.z)
		var sy := thickness / box.size.y
		rock.scale = Vector3(sxz, sy, sxz)
		rock.position = Vector3(
			-(box.position.x + box.size.x * 0.5) * sxz,
			-(box.position.y + box.size.y) * sy,
			-(box.position.z + box.size.z * 0.5) * sxz
		)

	holder.set_meta("h", thickness)
	return holder


static func tornado_under() -> Node3D:
	var scene = load("res://scenes/air_tornado_vfx.tscn")
	if scene == null:
		return null
	var vis: Node3D = scene.instantiate()
	var box := _local_aabb(vis)
	if box.size.y > 0.001:
		var c := box.position + box.size * 0.5
		for n in vis.get_children():
			if n is Node3D and not (n is CollisionShape3D):
				(n as Node3D).position -= Vector3(c.x, box.position.y, c.z)
		vis.scale = Vector3.ONE / box.size.y
	var holder := Node3D.new()
	holder.add_child(vis)
	return holder


static func fire_jets() -> Node3D:
	var holder := Node3D.new()
	for side in [-0.18, 0.18]:
		var jet := Node3D.new()
		jet.position = Vector3(side, 0.05, 0.0)
		holder.add_child(jet)
		if fire_scene != null:
			var src: Node = fire_scene.instantiate()
			for n in src.find_children("*", "GPUParticles3D", true, false):
				var d := n.duplicate() as GPUParticles3D
				d.lifetime = minf(d.lifetime, 0.22)
				var pm = d.process_material
				if pm is ParticleProcessMaterial:
					var c := pm.duplicate() as ParticleProcessMaterial
					c.direction = Vector3(0, -1, 0)
					c.spread = 12.0
					c.initial_velocity_min = 2.0
					c.initial_velocity_max = 3.4
					c.gravity = Vector3(0, -5, 0)
					c.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
					c.emission_sphere_radius = 0.07
					d.process_material = c
				d.local_coords = false
				d.emitting = true
				d.position = Vector3.ZERO
				jet.add_child(d)
			src.free()
		else:
			var s := SphereMesh.new()
			s.radius = 0.07
			s.height = 0.14
			s.material = _unshaded()
			var p := CPUParticles3D.new()
			p.amount = 14
			p.lifetime = 0.22
			p.local_coords = false
			p.direction = Vector3(0, -1, 0)
			p.spread = 12.0
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 3.4
			p.gravity = Vector3(0, -5, 0)
			p.color = Color(1.0, 0.55, 0.1, 0.75)
			p.mesh = s
			jet.add_child(p)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.15)
	light.light_energy = 0.65
	light.omni_range = 3.5
	light.position = Vector3(0, -0.2, 0)
	holder.add_child(light)
	return holder


static var _water_ribbon_mat_cache: ShaderMaterial = null
static var _water_core_mat_cache: ShaderMaterial = null

static func _water_ribbon_mat(scroll := 3.2, is_core := false) -> Material:
	if is_core and _water_core_mat_cache != null:
		return _water_core_mat_cache
	if not is_core and _water_ribbon_mat_cache != null:
		return _water_ribbon_mat_cache
	if ResourceLoader.exists("res://scripts/water_ribbon.gdshader"):
		var sh: Shader = load("res://scripts/water_ribbon.gdshader")
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			sm.set_shader_parameter("scroll_speed", scroll)
			if is_core:
				sm.set_shader_parameter("deep_color", Color(0.10, 0.62, 0.96, 0.78))
				sm.set_shader_parameter("foam_color", Color(0.88, 0.98, 1.0, 0.92))
				sm.set_shader_parameter("tip_fade", 0.25)
				_water_core_mat_cache = sm
			else:
				_water_ribbon_mat_cache = sm
			return sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.32, 0.82, 1.0, 0.72)
	return m


static func _water_spout_tube_mesh(height := 1.0, bot_r := 0.62, top_r := 0.28, segs_y := 22, segs_r := 14) -> ArrayMesh:
	# Organic S-curved living waterspout (Korra Book 1 / Desna & Eska style — NOT a stiff cylinder/cone!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iy in segs_y:
		var u0 := float(iy) / float(segs_y)
		var u1 := float(iy + 1) / float(segs_y)
		var y0 := u0 * height
		var y1 := u1 * height
		# Graceful S-curve centerline swaying organically like pumped water
		var c0 := Vector3(sin(u0 * PI * 1.65) * 0.28 * sin(u0 * PI), y0, cos(u0 * PI * 1.4) * 0.16 * sin(u0 * PI))
		var c1 := Vector3(sin(u1 * PI * 1.65) * 0.28 * sin(u1 * PI), y1, cos(u1 * PI * 1.4) * 0.16 * sin(u1 * PI))
		# Flared ocean base, sculpted waist, pulsing liquid bulges
		var r0 := lerpf(bot_r, top_r, pow(u0, 0.72)) + sin(u0 * PI * 4.0) * 0.045
		var r1 := lerpf(bot_r, top_r, pow(u1, 0.72)) + sin(u1 * PI * 4.0) * 0.045
		for ir in segs_r:
			var v0 := float(ir) / float(segs_r)
			var v1 := float(ir + 1) / float(segs_r)
			var a0 := v0 * TAU
			var a1 := v1 * TAU
			var p00 := c0 + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p01 := c0 + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			var p10 := c1 + Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
			var p11 := c1 + Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
	st.generate_normals()
	return st.commit()


static func _water_whip_mesh(length := 3.6, width := 0.26, segs := 20) -> ArrayMesh:
	# Sinuous Korra water whip ribbon snaking along -Z with a razor-sharp seafoam lash tip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var z0 := lerpf(length * 0.45, -length * 0.55, u0)
		var z1 := lerpf(length * 0.45, -length * 0.55, u1)
		var x0 := sin(u0 * TAU * 1.15) * 0.28 * sin(u0 * PI)
		var x1 := sin(u1 * TAU * 1.15) * 0.28 * sin(u1 * PI)
		var y0 := cos(u0 * TAU * 0.9) * 0.14 * sin(u0 * PI)
		var y1 := cos(u1 * TAU * 0.9) * 0.14 * sin(u1 * PI)
		var w0 := width * sin(pow(u0, 0.7) * PI)
		var w1 := width * sin(pow(u1, 0.7) * PI)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(Vector3(x0 - w0, y0, z0))
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(Vector3(x0 + w0, y0, z0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(Vector3(x1 + w1, y1, z1))

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(Vector3(x0 - w0, y0, z0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(Vector3(x1 + w1, y1, z1))
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(Vector3(x1 - w1, y1, z1))
	st.generate_normals()
	return st.commit()


static func _water_crescent_mesh(radius := 1.25, width := 0.34, span_deg := 145.0, segs := 18) -> ArrayMesh:
	# Wide slicing anime water crescent blade (Korra pro-bending / Unalaq water slice)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := deg_to_rad(span_deg)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := -span * 0.5 + span * u0
		var a1 := -span * 0.5 + span * u1
		var w0 := width * sin(u0 * PI)
		var w1 := width * sin(u1 * PI)
		var p0_in := Vector3(sin(a0) * (radius - w0), 0.0, -cos(a0) * (radius - w0) + radius * 0.65)
		var p0_out := Vector3(sin(a0) * (radius + w0), 0.08 * sin(u0 * PI), -cos(a0) * (radius + w0) + radius * 0.65)
		var p1_in := Vector3(sin(a1) * (radius - w1), 0.0, -cos(a1) * (radius - w1) + radius * 0.65)
		var p1_out := Vector3(sin(a1) * (radius + w1), 0.08 * sin(u1 * PI), -cos(a1) * (radius + w1) + radius * 0.65)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p0_out)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p1_in)
	st.generate_normals()
	return st.commit()


static func _water_tube_blast_mesh(length := 3.4, head_r := 0.34, tail_r := 0.08, segs_z := 18, segs_r := 12) -> ArrayMesh:
	# Volumetric glossy S-curved water jet tube (exact same rich liquid look as Korra's waterspout, flying forward!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in segs_z:
		var u0 := float(iz) / float(segs_z)
		var u1 := float(iz + 1) / float(segs_z)
		var z0 := lerpf(length * 0.55, -length * 0.45, u0)
		var z1 := lerpf(length * 0.55, -length * 0.45, u1)
		var c0 := Vector3(sin(u0 * TAU * 0.85) * 0.22 * sin(u0 * PI), cos(u0 * PI * 1.4) * 0.12 * sin(u0 * PI), z0)
		var c1 := Vector3(sin(u1 * TAU * 0.85) * 0.22 * sin(u1 * PI), cos(u1 * PI * 1.4) * 0.12 * sin(u1 * PI), z1)
		# Sleek teardrop-whip profile: tapered tail -> plump glossy head -> rounded tip
		var r0 := lerpf(tail_r, head_r, pow(sin(u0 * PI * 0.88), 0.75))
		var r1 := lerpf(tail_r, head_r, pow(sin(u1 * PI * 0.88), 0.75))
		for ir in segs_r:
			var v0 := float(ir) / float(segs_r)
			var v1 := float(ir + 1) / float(segs_r)
			var a0 := v0 * TAU
			var a1 := v1 * TAU
			var p00 := c0 + Vector3(cos(a0) * r0, sin(a0) * r0, 0.0)
			var p01 := c0 + Vector3(cos(a1) * r0, sin(a1) * r0, 0.0)
			var p10 := c1 + Vector3(cos(a0) * r1, sin(a0) * r1, 0.0)
			var p11 := c1 + Vector3(cos(a1) * r1, sin(a1) * r1, 0.0)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
	st.generate_normals()
	return st.commit()


static func _ice_knife_mesh(length := 1.85, width := 0.14, thick := 0.05) -> ArrayMesh:
	# Sleek, razor-sharp crystal ice knife / dagger (Katara / Korra style — NO wings or bulky tube!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.0, -length * 0.68)
	var tail := Vector3(0.0, 0.0, length * 0.32)
	var l := Vector3(-width, 0.0, 0.0)
	var r := Vector3(width, 0.0, 0.0)
	var u := Vector3(0.0, thick, 0.0)
	var d := Vector3(0.0, -thick, 0.0)
	for tri in [
		[tip, u, r], [tip, r, d], [tip, d, l], [tip, l, u],
		[tail, r, u], [tail, d, r], [tail, l, d], [tail, u, l],
	]:
		st.add_vertex(tri[0])
		st.add_vertex(tri[1])
		st.add_vertex(tri[2])
	st.generate_normals()
	return st.commit()


static func to_water_vfx(root: Node3D, kind := "whip") -> void:
	# Clean, sleek Waterbending projectiles: normal-sized glossy water stream OR razor-sharp ice knife (NO airplane wings!)
	for n in root.get_children():
		if n is CollisionShape3D:
			continue
		if n is Node3D:
			n.visible = false

	var cmat := _water_ribbon_mat(4.4, true)

	match kind:
		"ice":
			# Razor-sharp sculpted crystal ice knife pointing straight forward!
			var knife := MeshInstance3D.new()
			knife.mesh = _ice_knife_mesh(1.85, 0.14, 0.055)
			knife.material_override = _ice_crystal_mat()
			knife.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(knife)
		_:
			# Clean, normal-sized sleek glossy water stream (NO wide wings or bulky collar!)
			var tube := MeshInstance3D.new()
			tube.mesh = _water_tube_blast_mesh(2.4, 0.20, 0.05, 16, 12)
			tube.material_override = cmat
			tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(tube)
			var tw := tube.create_tween().set_loops()
			tw.tween_property(tube, "rotation:z", TAU, 0.55).as_relative()


static func water_geyser_special() -> Node3D:
	# Water Special (K): Massive glossy Korra waterspout geyser + swirling tidal whirlpool + flash-frozen ice spikes!
	var vis := Node3D.new()
	var cmat := _water_ribbon_mat(4.2, true)
	var rmat := _water_ribbon_mat(3.8, false)

	# 1. Towering S-curved ocean-blue geyser column (exact Image 2 glossy look, 5.2m tall!)
	var geyser := MeshInstance3D.new()
	geyser.mesh = _water_spout_tube_mesh(5.2, 1.15, 0.48, 24, 16)
	geyser.material_override = cmat
	geyser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vis.add_child(geyser)
	var gtw := geyser.create_tween().set_loops()
	gtw.tween_property(geyser, "rotation:y", TAU, 0.72).as_relative()

	# 2. Swirling rich-blue tidal whirlpool crescents at the base & mid-height
	for j in 2:
		var eddy := MeshInstance3D.new()
		eddy.mesh = _water_crescent_mesh(1.85 - float(j) * 0.45, 0.42, 310.0, 24)
		eddy.material_override = cmat if j == 0 else rmat
		eddy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eddy.position.y = 0.12 + float(j) * 1.45
		vis.add_child(eddy)
		var etw := eddy.create_tween().set_loops()
		etw.tween_property(eddy, "rotation:y", -TAU if j == 0 else TAU, 0.52 + float(j) * 0.1).as_relative()

	# 3. Ring of gleaming crystal ice spikes bursting out around the geyser base
	var imat := _ice_crystal_mat()
	for i in 6:
		var a := TAU * float(i) / 6.0
		var sp := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.34
		cm.height = randf_range(2.2, 3.2)
		cm.radial_segments = 6
		sp.mesh = cm
		sp.material_override = imat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.position = Vector3(cos(a) * 1.25, cm.height * 0.42, sin(a) * 1.25)
		sp.rotation = Vector3(sin(a) * 0.28, a, -cos(a) * 0.28)
		vis.add_child(sp)

	return vis


static func water_column() -> Node3D:
	# Authentic Legend of Korra Waterspout: undulating S-curved living water pillar + 2 trailing Octopus water-whips + mist droplets!
	var holder := Node3D.new()
	var spout := Node3D.new()
	holder.add_child(spout)

	# 1. Undulating S-curved ocean water pillar (NO stiff cylinder/cone!)
	var core := MeshInstance3D.new()
	core.mesh = _water_spout_tube_mesh(1.0, 0.64, 0.26, 22, 14)
	core.material_override = _water_ribbon_mat(3.8, true)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spout.add_child(core)
	var ctw := core.create_tween().set_loops()
	ctw.tween_property(core, "rotation:y", TAU, 0.95).as_relative()

	# 2. Two graceful Korra/Ming-Hua water-whip tendrils flaring near the top of the spout
	var rmat := _water_ribbon_mat(3.4, false)
	for i in 2:
		var tendril := MeshInstance3D.new()
		tendril.mesh = _water_whip_mesh(1.9, 0.16, 16)
		tendril.material_override = rmat
		tendril.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tendril.position = Vector3(0.0, 0.88, 0.0)
		tendril.rotation_degrees = Vector3(28.0, float(i) * 180.0, 22.0 if i == 0 else -22.0)
		spout.add_child(tendril)
		var ttw := tendril.create_tween().set_loops()
		ttw.tween_property(tendril, "rotation:y", TAU, 0.85 + float(i) * 0.15).as_relative()

	# 3. Swirling tidal eddy & foaming base pool on the ground
	var eddy := MeshInstance3D.new()
	eddy.mesh = _water_crescent_mesh(0.92, 0.28, 320.0, 24)
	eddy.material_override = rmat
	eddy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eddy.position.y = 0.08
	holder.add_child(eddy)
	var etw := eddy.create_tween().set_loops()
	etw.tween_property(eddy, "rotation:y", -TAU, 0.62).as_relative()

	# 4. Subtle mist/spray droplets cascading off the spout
	var spray := CPUParticles3D.new()
	spray.amount = 18
	spray.lifetime = 0.55
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	spray.emission_ring_radius = 0.55
	spray.emission_ring_height = 0.35
	spray.direction = Vector3(0.0, 1.0, 0.0)
	spray.spread = 55.0
	spray.initial_velocity_min = 1.4
	spray.initial_velocity_max = 3.2
	spray.gravity = Vector3(0.0, -7.5, 0.0)
	var drop := SphereMesh.new()
	drop.radius = 0.045
	drop.height = 0.09
	drop.material = _unshaded()
	spray.mesh = drop
	spray.color = Color(0.75, 0.95, 1.0, 0.75)
	spray.position.y = 0.25
	holder.add_child(spray)

	holder.set_meta("spout", spout)
	return holder


static func set_water_column_height(holder: Node3D, h: float) -> void:
	var spout = holder.get_meta("spout", null)
	if spout != null and is_instance_valid(spout):
		spout.scale.y = maxf(h, 0.45)


static func water_surf() -> Node3D:
	# Desna & Eska style high-speed water/frost surfing: sleek V-wake wave trough + flaring side splash crests + spray mist!
	var holder := Node3D.new()
	var cmat := _water_ribbon_mat(5.2, true)
	var rmat := _water_ribbon_mat(5.8, false)

	# 1. Low, sleek glossy V-wake ocean cushion right beneath the boots
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var z0 := lerpf(1.25, -2.1, u0)
		var z1 := lerpf(1.25, -2.1, u1)
		var y0 := 0.14 + 0.18 * pow(1.0 - u0, 2.0)
		var y1 := 0.14 + 0.18 * pow(1.0 - u1, 2.0)
		var w0 := lerpf(0.28, 1.05, pow(u0, 0.7))
		var w1 := lerpf(0.28, 1.05, pow(u1, 0.7))
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(Vector3(-w0, y0, z0))
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(Vector3(w0, y0, z0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(Vector3(w1, y1, z1))
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(Vector3(-w0, y0, z0))
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(Vector3(w1, y1, z1))
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(Vector3(-w1, y1, z1))
	st.generate_normals()
	var wake := MeshInstance3D.new()
	wake.mesh = st.commit()
	wake.material_override = cmat
	wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(wake)

	# 2. Flaring left & right white-foamed splash crest fins kicking up around the ankles (Desna & Eska look!)
	for s_val in [-1.0, 1.0]:
		var s: float = float(s_val)
		var fin_st := SurfaceTool.new()
		fin_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 12:
			var u0 := float(i) / 12.0
			var u1 := float(i + 1) / 12.0
			var z0 := lerpf(1.05, -2.05, u0)
			var z1 := lerpf(1.05, -2.05, u1)
			var x0: float = s * lerpf(0.24, 1.15, pow(u0, 0.75))
			var x1: float = s * lerpf(0.24, 1.15, pow(u1, 0.75))
			var h0 := 0.78 * sin(pow(u0, 0.7) * PI)
			var h1 := 0.78 * sin(pow(u1, 0.7) * PI)
			fin_st.set_uv(Vector2(u0, 0.0)); fin_st.add_vertex(Vector3(x0, 0.05, z0))
			fin_st.set_uv(Vector2(u0, 1.0)); fin_st.add_vertex(Vector3(x0 + s * 0.22, 0.08 + h0, z0))
			fin_st.set_uv(Vector2(u1, 1.0)); fin_st.add_vertex(Vector3(x1 + s * 0.22, 0.08 + h1, z1))
			fin_st.set_uv(Vector2(u0, 0.0)); fin_st.add_vertex(Vector3(x0, 0.05, z0))
			fin_st.set_uv(Vector2(u1, 1.0)); fin_st.add_vertex(Vector3(x1 + s * 0.22, 0.08 + h1, z1))
			fin_st.set_uv(Vector2(u1, 0.0)); fin_st.add_vertex(Vector3(x1, 0.05, z1))
		fin_st.generate_normals()
		var fin := MeshInstance3D.new()
		fin.mesh = fin_st.commit()
		fin.material_override = rmat
		fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(fin)

	# 3. Rooster-tail water & frost spray kicking up behind the boots
	var spray := CPUParticles3D.new()
	spray.amount = 24
	spray.lifetime = 0.38
	spray.local_coords = false
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(0.45, 0.12, 0.25)
	spray.direction = Vector3(0.0, 0.75, -1.0)
	spray.spread = 38.0
	spray.initial_velocity_min = 2.2
	spray.initial_velocity_max = 4.6
	spray.gravity = Vector3(0.0, -9.5, 0.0)
	var drop := SphereMesh.new()
	drop.radius = 0.055
	drop.height = 0.11
	drop.material = _unshaded()
	spray.mesh = drop
	spray.color = Color(0.86, 0.97, 1.0, 0.85)
	spray.position = Vector3(0.0, 0.18, -0.45)
	holder.add_child(spray)

	return holder


static func water_dodge_burst(parent: Node, pos: Vector3) -> void:
	# Korra liquid-crescent & mist phase-dodge burst (Q)
	if parent == null or not parent.is_inside_tree():
		return
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = pos + Vector3(0.0, 0.9, 0.0)
	var rmat := _water_ribbon_mat(4.8, false)
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _water_crescent_mesh(1.05 + float(i) * 0.28, 0.28, 220.0, 20)
		mi.material_override = rmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation_degrees = Vector3(lerpf(-22.0, 22.0, float(i)), float(i) * 180.0, lerpf(18.0, -18.0, float(i)))
		holder.add_child(mi)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "rotation:y", TAU, 0.36).as_relative()
	holder.scale = Vector3.ONE * 0.35
	var mtw := holder.create_tween()
	mtw.tween_property(holder, "scale", Vector3.ONE * 1.45, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	mtw.tween_property(holder, "scale", Vector3.ONE * 0.05, 0.14)
	mtw.tween_callback(holder.queue_free)
	ring(parent, pos + Vector3(0.0, 0.1, 0.0), Color(0.25, 0.78, 1.0, 0.8), 2.5, 0.28)


static func apply_ice_crystal_mat(node: Node) -> void:
	var imat := _ice_crystal_mat()
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi != null:
			mi.material_override = imat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func water_encircle_ring(model: Node3D) -> Node3D:
	# Iconic Katara / Pakku thick swirling ocean-blue water ring encircling the waterbender!
	var holder := Node3D.new()
	holder.name = "WaterEncircleRing"
	holder.position.y = 1.18
	model.add_child(holder)

	var main_ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 1.46
	tor.outer_radius = 2.02
	tor.rings = 48
	tor.ring_segments = 24
	main_ring.mesh = tor
	main_ring.material_override = _water_ribbon_mat(3.6, false)
	main_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main_ring.scale = Vector3(1.0, 0.72, 1.0)
	holder.add_child(main_ring)

	# Secondary inner white-foam crest swirling slightly tilted for lush liquid volume
	var foam_ring := MeshInstance3D.new()
	var ftor := TorusMesh.new()
	ftor.inner_radius = 1.62
	ftor.outer_radius = 1.92
	ftor.rings = 40
	ftor.ring_segments = 16
	foam_ring.mesh = ftor
	foam_ring.material_override = _water_ribbon_mat(5.2, true)
	foam_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam_ring.rotation_degrees = Vector3(8.0, 0.0, -6.0)
	holder.add_child(foam_ring)

	var tw := holder.create_tween().set_loops()
	tw.tween_property(holder, "rotation:y", TAU, 1.35).as_relative()
	holder.scale = Vector3(0.15, 0.15, 0.15)
	var stw := holder.create_tween()
	stw.tween_property(holder, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return holder


static func make_ice_crystal_shard(radius: float, height: float) -> MeshInstance3D:
	# Razor-sharp beveled hexagonal glacier ice crystal spire (true sharp crystal geometry — NOT rocks, NOT smooth cones!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var base_pts: Array[Vector3] = []
	var shoulder_pts: Array[Vector3] = []
	var sh_y := height * 0.64
	for i in sides:
		var a := TAU * float(i) / float(sides)
		var oval := 1.0 if (i % 2 == 0) else 0.72   # crisp chisel-blade cross section!
		base_pts.append(Vector3(cos(a) * radius * oval, 0.0, sin(a) * radius * 0.78))
		shoulder_pts.append(Vector3(cos(a) * radius * 0.62 * oval, sh_y, sin(a) * radius * 0.50))
	var tip := Vector3(0.0, height, 0.0)
	var add_tri := func(p0: Vector3, p1: Vector3, p2: Vector3):
		var n := (p1 - p0).cross(p2 - p0).normalized()
		st.set_normal(n); st.add_vertex(p0)
		st.set_normal(n); st.add_vertex(p1)
		st.set_normal(n); st.add_vertex(p2)
	for i in sides:
		var j := (i + 1) % sides
		add_tri.call(base_pts[i], base_pts[j], shoulder_pts[j])
		add_tri.call(base_pts[i], shoulder_pts[j], shoulder_pts[i])
		add_tri.call(shoulder_pts[i], shoulder_pts[j], tip)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ice_crystal_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func to_water_shield(root: Node3D) -> void:
	# Razor-Sharp Crystalline Ice Shield: 9 overlapping beveled glacier spires curving in a protective arc!
	for n in root.get_children():
		if n is CollisionShape3D:
			continue
		if n is Node3D:
			n.visible = false

	var holder := Node3D.new()
	holder.name = "KorraIceWaterWall"
	root.add_child(holder)

	for i in 9:
		var t := float(i) / 8.0
		var ang := lerpf(-0.92, 0.92, t)
		var arch := sin(t * PI)
		var h := lerpf(1.75, 3.25, arch)
		var r := lerpf(0.32, 0.48, arch)
		var shard := make_ice_crystal_shard(r, h)
		shard.position = Vector3(sin(ang) * 2.25, -0.08, -cos(ang) * 0.80 + 0.60)
		shard.rotation = Vector3(randf_range(-0.14, 0.14), ang, randf_range(-0.14, 0.14))
		holder.add_child(shard)

	# Orbiting liquid water ribbon guarding the ice wall (signature Water -> Ice phase shift!)
	var rmat := _water_ribbon_mat(3.8, false)
	for j in 2:
		var arc := MeshInstance3D.new()
		arc.mesh = _water_crescent_mesh(2.25, 0.28, 165.0, 20)
		arc.material_override = rmat
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.position = Vector3(0.0, 0.85 + float(j) * 0.95, 0.65)
		arc.rotation_degrees.z = -10.0 if j == 0 else 12.0
		holder.add_child(arc)

	# Dramatic rapid flash-freeze rise from the floor
	holder.scale = Vector3(1.0, 0.05, 1.0)
	holder.create_tween().tween_property(holder, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------- Freeze ----------

static func _ice_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.9, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	return mat


static func ice_block(target: Node3D, duration: float) -> void:
	# Katara / Avatar jagged crystal ice prison — sharp glacier shards erupting around the body (NOT a plain box!)
	if target == null or not target.is_inside_tree():
		return
	var holder := Node3D.new()
	var imat := _ice_crystal_mat()

	# 8 tall jagged crystalline ice shards encasing the fighter's body & shoulders while leaving the head/top spiky!
	for i in 8:
		var ang := TAU * float(i) / 8.0 + randf_range(-0.15, 0.15)
		var r := randf_range(0.32, 0.56)
		var h := randf_range(1.65, 2.45) if (i % 2 == 0) else randf_range(1.15, 1.75)
		var shard := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = randf_range(0.28, 0.46)
		cm.height = h
		cm.radial_segments = 6
		shard.mesh = cm
		shard.material_override = imat
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.position = Vector3(cos(ang) * r, h * 0.44, sin(ang) * r)
		# Tilt slightly outward like a natural bursting crystal cluster
		shard.rotation = Vector3(sin(ang) * 0.20, ang, -cos(ang) * 0.20)
		holder.add_child(shard)

	# Frozen jagged base disc locking the feet to the ground
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.95
	bm.bottom_radius = 1.15
	bm.height = 0.18
	bm.radial_segments = 10
	base.mesh = bm
	base.material_override = imat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.position.y = 0.09
	holder.add_child(base)

	holder.scale = Vector3(1.0, 0.05, 1.0)
	var old_ice = target.get_meta("ice_prison", null)
	if old_ice != null and is_instance_valid(old_ice):
		(old_ice as Node).queue_free()
	target.add_child(holder)
	target.set_meta("ice_prison", holder)
	if target.has_node("/root/Audio"):
		target.get_node("/root/Audio").call("sfx", "iceFreeze", target.global_position, 0.0, 0.05)
	var tw := holder.create_tween()
	tw.tween_property(holder, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(duration - 0.14, 0.1))
	tw.tween_callback(_shatter_ice.bind(holder))


static func shatter_ice_prison(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var p = target.get_meta("ice_prison", null)
	if p == null or not is_instance_valid(p):
		target.set_meta("ice_prison", null)
		return false
	target.set_meta("ice_prison", null)
	_shatter_ice(p as Node3D)
	return true


static func _shatter_ice(m: Node3D) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	var pos := m.global_position
	var parent: Node = m.get_tree().current_scene
	if m.has_node("/root/Audio"):
		m.get_node("/root/Audio").call("sfx", "iceCrack", pos, -1.0, 0.08)
	m.queue_free()
	if parent != null:
		burst(parent, pos, 1, true, 1)


static func ice_spikes() -> Node3D:
	var vis := Node3D.new()
	var mat := _ice_crystal_mat()
	for i in 9:
		var a := TAU * float(i) / 9.0 + randf_range(-0.18, 0.18)
		var r := 0.0 if i == 0 else randf_range(0.75, 1.55)
		var h := 3.4 if i == 0 else randf_range(1.6, 2.8)
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = randf_range(0.24, 0.42)
		c.height = h
		c.radial_segments = 6
		c.rings = 1
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(cos(a) * r, h * 0.48, sin(a) * r)
		m.rotation = Vector3(randf_range(-0.22, 0.22), randf() * TAU, randf_range(-0.22, 0.22))
		vis.add_child(m)
	return vis


# Clean, subtle flame aura instead of a busy spinning wheel
static func fire_wheel(root: Node3D) -> void:
	var src: Array = root.find_children("*", "GPUParticles3D", true, false)
	for n in src:
		var p := n as GPUParticles3D
		p.lifetime = minf(p.lifetime, 0.22)
		p.emitting = true


static func water_float(model: Node3D, grow_time := 0.55) -> Node3D:
	# Rich ocean-blue + glowing white-foam Korra water ribbons orbiting cleanly around the bender (matching the waterspout!)
	var holder := Node3D.new()
	model.add_child(holder)
	holder.position = Vector3(0.0, 1.2, 0.0)

	var cmat := _water_ribbon_mat(4.2, true)
	var orbit := Node3D.new()
	holder.add_child(orbit)

	for i in 2:
		var arc := MeshInstance3D.new()
		arc.mesh = _water_crescent_mesh(0.95 + float(i) * 0.18, 0.22, 240.0, 22)
		arc.material_override = cmat
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arc.position.y = -0.15 + float(i) * 0.32
		arc.rotation_degrees = Vector3(18.0 if i == 0 else -20.0, float(i) * 180.0, -14.0 if i == 0 else 16.0)
		orbit.add_child(arc)

	holder.scale = Vector3.ONE * 0.18
	holder.create_tween().tween_property(holder, "scale", Vector3.ONE, grow_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var spin := orbit.create_tween().set_loops()
	spin.tween_property(orbit, "rotation:y", TAU, 0.72).as_relative()
	return holder


# ---------- Flowbound / Anime-style Bending Slash Arcs & Earth Spikes ----------
static func slash_arc(parent: Node, pos: Vector3, yaw: float, element: int, tilt_deg := 14.0, radius := 1.45) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col: Color = COLORS[element] if element >= 0 and element < COLORS.size() else Color.WHITE
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = pos
	holder.rotation = Vector3(deg_to_rad(tilt_deg), yaw, 0.0)

	# Build a tapered crescent ribbon mesh (200 degrees)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var span := deg_to_rad(210.0)
	var start_a := -span * 0.5
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := start_a + span * u0
		var a1 := start_a + span * u1
		var w0 := sin(u0 * PI) * 0.42
		var w1 := sin(u1 * PI) * 0.42
		var p0_in := Vector3(sin(a0) * (radius - w0), 0.0, cos(a0) * (radius - w0))
		var p0_out := Vector3(sin(a0) * (radius + w0), 0.0, cos(a0) * (radius + w0))
		var p1_in := Vector3(sin(a1) * (radius - w1), 0.0, cos(a1) * (radius - w1))
		var p1_out := Vector3(sin(a1) * (radius + w1), 0.0, cos(a1) * (radius + w1))
		st.add_vertex(p0_in)
		st.add_vertex(p0_out)
		st.add_vertex(p1_out)
		st.add_vertex(p0_in)
		st.add_vertex(p1_out)
		st.add_vertex(p1_in)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)

	holder.scale = Vector3.ONE * 0.65
	var tw := holder.create_tween().set_parallel(true)
	tw.tween_property(holder, "rotation:y", yaw + 1.35, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "scale", Vector3.ONE * 1.25, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22).set_delay(0.05)
	tw.chain().tween_callback(holder.queue_free)


static func _spawn_real_rock(width: float, height_mult: float) -> Node3D:
	# Real sculpted 3D Moon Rock / Big Rock recolored to ONE unified warm limestone-gray (ZERO cones!)
	var src: PackedScene = moon_rock_scene if moon_rock_scene != null else (big_rock_scene if big_rock_scene != null else (rock_scenes[0] if rock_scenes.size() > 0 else null))
	if src != null:
		var r := make_rock(src, width, height_mult)
		apply_earth_rock_color(r)
		return r
	var h := width * height_mult
	var fallback := make_faceted_rock(width * 0.46, h, width * 0.40, 6)
	var holder := Node3D.new()
	holder.set_meta("h", h)
	holder.add_child(fallback)
	return holder


static func earth_spike_ring(parent: Node, center: Vector3, count := 10, radius := 3.2) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = center

	for i in count:
		var a := TAU * float(i) / float(count) + randf_range(-0.1, 0.1)
		var w := randf_range(0.85, 1.35)
		var hm := randf_range(1.4, 2.2)
		var rock := _spawn_real_rock(w, hm)
		var h: float = float(rock.get_meta("h", w * hm))
		rock.position = Vector3(cos(a) * radius, -h, sin(a) * radius)
		rock.rotation = Vector3(randf_range(-0.22, 0.22), randf() * TAU, randf_range(-0.22, 0.22))
		holder.add_child(rock)
		var tw := rock.create_tween()
		tw.tween_property(rock, "position:y", -0.15, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.55)
		tw.tween_property(rock, "position:y", -h - 0.3, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	parent.get_tree().create_timer(1.05).timeout.connect(holder.queue_free)


static func earth_surf_spike(parent: Node, pos: Vector3) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for k in 2:
		var w := randf_range(0.75, 1.25)
		var hm := randf_range(0.7, 1.25)
		var rock := _spawn_real_rock(w, hm)
		var h: float = float(rock.get_meta("h", w * hm))
		parent.add_child(rock)
		rock.global_position = pos + Vector3(randf_range(-0.7, 0.7), -h, randf_range(-0.7, 0.7))
		rock.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
		var tw := rock.create_tween()
		tw.tween_property(rock, "global_position:y", pos.y - 0.18, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.26)
		tw.tween_property(rock, "global_position:y", pos.y - h - 0.35, 0.22)
		tw.tween_callback(rock.queue_free)
	# Dust puff under the earth surf
	var ds := SphereMesh.new()
	ds.radius = 0.08
	ds.height = 0.16
	ds.material = _unshaded()
	_cpu(parent, pos + Vector3(0.0, 0.15, 0.0), ds, 5, 0.35, 1.0, 2.4, Vector3(0.0, -4.0, 0.0), Color(0.62, 0.54, 0.42, 0.55))


# Sequential seismic line of real 3D rock boulders erupting forward out of the ground
static func earth_wave_line(parent: Node, start: Vector3, dir: Vector3, shooter: Node, steps := 6, spacing := 2.4) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var tree := parent.get_tree()
	for i in steps:
		var delay := float(i) * 0.065
		var p := start + flat * (2.2 + float(i) * spacing)
		tree.create_timer(delay).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			var w := lerpf(1.0, 1.9, float(i) / maxf(float(steps - 1), 1.0))
			var hm := lerpf(1.2, 1.9, float(i) / maxf(float(steps - 1), 1.0))
			var rock := _spawn_real_rock(w, hm)
			var h: float = float(rock.get_meta("h", w * hm))
			parent.add_child(rock)
			rock.global_position = Vector3(p.x, start.y - h, p.z)
			rock.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
			var tw := rock.create_tween()
			tw.tween_property(rock, "global_position:y", start.y - 0.15, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.55)
			tw.tween_property(rock, "global_position:y", start.y - h - 0.35, 0.28)
			tw.tween_callback(rock.queue_free)
			ring(parent, Vector3(p.x, start.y + 0.06, p.z), Color(0.65, 0.55, 0.42, 0.55), 1.7, 0.25)
			explode(parent, Vector3(p.x, start.y + 0.8, p.z), 2.3, 14.0, 2, shooter, i == steps - 1)
		)


# Multi-layered swirling white wind cyclone ribbons around an Airbender
static func air_cyclone_burst(parent: Node, pos: Vector3, yaw: float) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	for layer in 3:
		var r := 1.45 + float(layer) * 0.65
		var y_off := 0.25 + float(layer) * 0.42
		var tilt := -14.0 + float(layer) * 14.0
		slash_arc(parent, pos + Vector3(0.0, y_off, 0.0), yaw + float(layer) * 2.1, 0, tilt, r)
	ring(parent, pos + Vector3(0.0, 0.12, 0.0), Color(0.95, 0.98, 1.0, 0.72), 4.2, 0.32)


# ---------- Fire Nova Ring (massive blazing ring around the bender) ----------
static func fire_nova_ring(parent: Node, center: Vector3, radius := 4.4) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	ring(parent, center + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.65, 0.15, 0.85), radius * 1.45, 0.38)
	ring(parent, center + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.92, 0.55, 0.70), radius * 1.15, 0.30)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var p := center + Vector3(cos(a) * radius * 0.8, 0.25, sin(a) * radius * 0.8)
		_flames(parent, p, 0.62, false, 0.42, false)


# ---------- Water Ice-Spike Wave (racing crystalline spikes that chill & freeze) ----------
static func ice_wave_line(parent: Node, start: Vector3, dir: Vector3, shooter: Node, steps := 9, spacing := 2.45) -> void:
	# Water Heavy (H): Katara/Korra Ice-Spike Floor Trail — frozen ground path + 3-spike jagged glacier clusters
	# erupting sequentially along the floor with iceFreeze & iceCrack SFX, pushing & knocking down enemies!
	if parent == null or not parent.is_inside_tree():
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var side := flat.cross(Vector3.UP).normalized()
	var mat := _ice_crystal_mat()
	var patch_mat := StandardMaterial3D.new()
	patch_mat.albedo_color = Color(0.52, 0.86, 1.0, 0.72)
	patch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	patch_mat.roughness = 0.08
	patch_mat.emission_enabled = true
	patch_mat.emission = Color(0.24, 0.68, 0.96)
	patch_mat.emission_energy_multiplier = 0.45

	if shooter != null and is_instance_valid(shooter) and shooter.has_node("/root/Audio"):
		shooter.get_node("/root/Audio").call("sfx", "iceFreeze", start, 1.0, 0.05, 1.6)

	var tree := parent.get_tree()
	var hit_set := {}
	for i in steps:
		var idx: int = i
		var delay := float(idx) * 0.055
		var p := start + flat * (2.2 + float(idx) * spacing)
		tree.create_timer(delay).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			var frac := float(idx) / maxf(float(steps - 1), 1.0)
			var h := lerpf(1.65, 3.35, frac)
			var r := lerpf(0.26, 0.42, frac)
			# Razor-sharp beveled hexagonal glacier crystal clusters bursting forward out of the floor!
			for k in 3:
				var kh := h if k == 0 else h * randf_range(0.52, 0.76)
				var kr := r if k == 0 else r * 0.72
				var shard := make_ice_crystal_shard(kr, kh)
				parent.add_child(shard)
				var off_s: Vector3 = Vector3.ZERO if k == 0 else (side * (-0.58 if k == 1 else 0.58))
				var sp_pos: Vector3 = p + off_s
				shard.global_position = Vector3(sp_pos.x, start.y - kh, sp_pos.z)
				shard.rotation = Vector3(flat.z * 0.34 + randf_range(-0.14, 0.14), atan2(flat.x, flat.z) + randf_range(-0.4, 0.4), -flat.x * 0.34 + randf_range(-0.14, 0.14))
				var tw := shard.create_tween()
				tw.tween_property(shard, "global_position:y", start.y - 0.10, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.72)
				tw.tween_property(shard, "global_position:y", start.y - kh - 0.2, 0.24)
				tw.tween_callback(shard.queue_free)

			ring(parent, Vector3(p.x, start.y + 0.08, p.z), Color(0.55, 0.90, 1.0, 0.78), 2.2, 0.28)
			if idx % 3 == 2 and is_instance_valid(shooter) and shooter.has_node("/root/Audio"):
				shooter.get_node("/root/Audio").call("sfx", "iceCrack", p, 0.0, 0.08, 1.0)

			# Push, knock down & frost-chill enemies caught in the ice trail
			for t in tree.get_nodes_in_group("fighters"):
				if t == shooter or not is_instance_valid(t) or t.get("dead") or hit_set.has(t):
					continue
				if not Teams.is_enemy(shooter, t):
					continue
				var off: Vector3 = (t as Node3D).global_position - p
				off.y = 0.0
				if off.length() <= 2.6:
					hit_set[t] = true
					t.set_meta("hit_element", 1)
					t.set_meta("hit_light", false)
					t.take_damage(16.0, flat * 5.0)
					if t.has_method("knock_down"):
						t.knock_down(flat)
		)


# ---------- Fire Lightning Special (realistic flickering tapered bolts, chain & sky storm) ----------
static func _bolt_mat(col := Color(0.75, 0.88, 1.0, 1.0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


static func _bolt_points(a: Vector3, b: Vector3, segs: int, amp: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var d: Vector3 = b - a
	var dist: float = d.length()
	if dist < 0.01:
		pts.append(a)
		pts.append(b)
		return pts
	var dir: Vector3 = d / dist
	var side: Vector3 = dir.cross(Vector3.UP)
	if side.length() < 0.1:
		side = dir.cross(Vector3.RIGHT)
	side = side.normalized()
	var up: Vector3 = dir.cross(side).normalized()
	pts.append(a)
	for i in range(1, segs):
		var t: float = float(i) / float(segs)
		var taper: float = sin(t * PI)   # locks cleanly to both endpoints with realistic jitter in the middle
		var off: Vector3 = side * randf_range(-1.0, 1.0) * amp * taper + up * randf_range(-1.0, 1.0) * amp * taper
		pts.append(a + d * t + off)
	pts.append(b)
	return pts


static func bolt_mesh(pts: PackedVector3Array, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(pts.size() - 1):
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var d: Vector3 = p1 - p0
		if d.length() < 0.001:
			continue
		var s1: Vector3 = d.cross(Vector3.UP)
		if s1.length() < 0.001:
			s1 = d.cross(Vector3.RIGHT)
		s1 = s1.normalized() * width
		var s2: Vector3 = d.cross(s1).normalized() * width
		for k in 2:
			var s: Vector3 = s1 if k == 0 else s2
			var va: Vector3 = p0 - s
			var vb: Vector3 = p0 + s
			var vc: Vector3 = p1 - s
			var ve: Vector3 = p1 + s
			for v in [va, vb, vc, vb, ve, vc]:
				st.add_vertex(v)
	return st.commit()


static func arc(parent: Node, a: Vector3, b: Vector3, life := 0.24, width := 0.065, amp := 0.45) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var holder := Node3D.new()
	holder.top_level = true
	var core := MeshInstance3D.new()
	core.material_override = _bolt_mat(Color(0.92, 0.97, 1.0, 1.0))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var outer := MeshInstance3D.new()
	outer.material_override = _bolt_mat(Color(0.38, 0.72, 1.0, 0.85))
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(outer)
	holder.add_child(core)
	parent.add_child(holder)

	var rebuild := func():
		if is_instance_valid(core) and is_instance_valid(outer):
			var pts := _bolt_points(a, b, 11, amp)
			core.mesh = bolt_mesh(pts, width)
			outer.mesh = bolt_mesh(pts, width * 2.4)
	rebuild.call()
	var tm := Timer.new()
	tm.wait_time = 0.045
	tm.autostart = true
	tm.timeout.connect(rebuild)
	holder.add_child(tm)
	parent.get_tree().create_timer(life).timeout.connect(holder.queue_free)


static func _sparks(parent: Node, pos: Vector3, strong: bool) -> void:
	ring(parent, pos, Color(0.8, 0.92, 1.0, 0.85), 2.8 if strong else 1.7, 0.28, 0.0)
	var s := SphereMesh.new()
	s.radius = 0.06
	s.height = 0.12
	s.material = _unshaded()
	_cpu(parent, pos, s, 28 if strong else 14, 0.38, 5.0, 12.0, Vector3(0, -6.0, 0), Color(0.82, 0.94, 1.0))
	if strong:
		arc(parent, pos + Vector3(randf_range(-1.8, 1.8), 2.2, randf_range(-1.8, 1.8)), pos, 0.16, 0.045, 0.3)


static func chain_lightning(parent: Node, from_target: Node3D, shooter: Node, dmg: float, radius := 9.0) -> void:
	if parent == null or not parent.is_inside_tree() or from_target == null:
		return
	var best: Node3D = null
	var best_d := radius
	for f in parent.get_tree().get_nodes_in_group("fighters"):
		if f == from_target or f == shooter or f.get("dead") or not (f is Node3D):
			continue
		if not Teams.is_enemy(shooter, f):
			continue
		var d: float = from_target.global_position.distance_to((f as Node3D).global_position)
		if d < best_d:
			best_d = d
			best = f as Node3D
	if best == null:
		return
	var a: Vector3 = from_target.global_position + Vector3(0.0, 1.2, 0.0)
	var b: Vector3 = best.global_position + Vector3(0.0, 1.2, 0.0)
	arc(parent, a, b, 0.22, 0.055, 0.35)
	best.set_meta("hit_element", 3)
	best.set_meta("hit_light", true)
	best.take_damage(dmg, (b - a).normalized())
	_sparks(parent, b, false)
	if best.has_method("freeze"):
		best.freeze(0.85, false)


static func shock_fx(target: Node3D, model: Node, t: float) -> void:
	if target == null or not target.is_inside_tree():
		return
	var tree := target.get_tree()
	var tm := Timer.new()
	tm.wait_time = 0.10
	tm.autostart = true
	target.add_child(tm)
	tm.timeout.connect(func():
		if not is_instance_valid(target) or not target.is_inside_tree():
			return
		flash(model, 1, tree)
		_sparks(target.get_parent(), target.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.5, 1.8), randf_range(-0.4, 0.4)), false)
	)
	tree.create_timer(t).timeout.connect(tm.queue_free)


static func sky_strike(parent: Node, pos: Vector3, shooter: Node, dmg: float, radius := 3.4, delay := 0.55) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var tree := parent.get_tree()
	ring(parent, pos + Vector3(0.0, 0.08, 0.0), Color(0.75, 0.90, 1.0, 0.8), radius * 1.15, delay)
	await tree.create_timer(delay).timeout
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var top: Vector3 = pos + Vector3(randf_range(-1.2, 1.2), 18.0, randf_range(-1.2, 1.2))
	arc(parent, top, pos + Vector3(0.0, 0.1, 0.0), 0.30, 0.085, 0.65)
	_sparks(parent, pos + Vector3(0.0, 0.4, 0.0), true)
	var l := OmniLight3D.new()
	l.light_color = Color(0.78, 0.90, 1.0)
	l.light_energy = 7.0
	l.omni_range = 16.0
	parent.add_child(l)
	l.global_position = pos + Vector3(0.0, 2.0, 0.0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.28)
	tw.tween_callback(l.queue_free)
	if shooter != null and shooter.has_node("/root/Audio"):
		shooter.get_node("/root/Audio").call("sfx", "lightning", pos, 0.0, 0.06, 2.2)
	explode(parent, pos, radius, dmg, 3, shooter, true)
	for f in tree.get_nodes_in_group("fighters"):
		if f == shooter or f.get("dead") or not Teams.is_enemy(shooter, f) or not (f is Node3D):
			continue
		var fn := f as Node3D
		var off: Vector3 = fn.global_position - pos
		off.y = 0.0
		if off.length() <= radius:
			var push := off.normalized() if off.length() > 0.05 else Vector3.FORWARD
			if fn.get("model") != null:
				shock_fx(fn, fn.get("model"), 0.85)
			if fn.has_method("knock_down"):
				fn.set("down_immune", 0.0)
				fn.call("knock_down", push)


static func lightning_charge(model: Node3D, duration := 0.85) -> void:
	# Azula / Ozai Avatar lightning generation: electric cyan-white hand ring + crackling outer blue/white arcs!
	if model == null or not model.is_inside_tree():
		return
	var tree := model.get_tree()
	var holder := Node3D.new()
	model.add_child(holder)

	# Glowing electric blue-white illumination on the bender
	var light := OmniLight3D.new()
	light.light_color = Color(0.28, 0.78, 1.0)
	light.light_energy = 4.2
	light.omni_range = 10.0
	light.position = Vector3(0.0, 1.35, 0.45)
	holder.add_child(light)

	# Iconic circular energy charge ring swirling around the bender (like Azula's lightning generation!)
	var ring_m := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.85
	tor.outer_radius = 0.94
	tor.rings = 24
	tor.ring_segments = 10
	ring_m.mesh = tor
	ring_m.material_override = _bolt_mat(Color(0.45, 0.88, 1.0, 0.82))
	ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring_m.position = Vector3(0.0, 1.3, 0.25)
	ring_m.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	holder.add_child(ring_m)
	var rtw := ring_m.create_tween().set_loops()
	rtw.tween_property(ring_m, "rotation:z", TAU, 0.45).as_relative()

	# Crackling dual-layer electric arcs snapping rapidly around the hands & body
	var ticks := maxi(int(duration / 0.065), 4)
	for i in ticks:
		var idx: int = i
		tree.create_timer(float(idx) * 0.065).timeout.connect(func():
			if not is_instance_valid(holder) or not holder.is_inside_tree():
				return
			for k in 3:
				var a := Vector3(randf_range(-0.9, 0.9), randf_range(0.35, 1.95), randf_range(-0.5, 0.7))
				var b := Vector3(randf_range(-0.9, 0.9), randf_range(0.45, 2.05), randf_range(-0.5, 0.8))
				var pts := _bolt_points(a, b, 7, 0.22)
				# Electric cyan outer glow
				var outer := MeshInstance3D.new()
				outer.material_override = _bolt_mat(Color(0.18, 0.72, 1.0, 0.88))
				outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				outer.mesh = bolt_mesh(pts, 0.055)
				holder.add_child(outer)
				# Blinding white inner core
				var core := MeshInstance3D.new()
				core.material_override = _bolt_mat(Color(1.0, 1.0, 1.0, 1.0))
				core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				core.mesh = bolt_mesh(pts, 0.022)
				holder.add_child(core)
				tree.create_timer(0.07).timeout.connect(func():
					if is_instance_valid(outer):
						outer.queue_free()
					if is_instance_valid(core):
						core.queue_free()
				)
		)
	tree.create_timer(duration + 0.08).timeout.connect(holder.queue_free)


static func _dual_bolt(parent: Node, a: Vector3, b: Vector3, life := 0.14, outer_w := 0.24, core_w := 0.085, amp := 0.65, segs := 14) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pts := _bolt_points(a, b, segs, amp)
	var outer := MeshInstance3D.new()
	outer.material_override = _bolt_mat(Color(0.16, 0.72, 1.0, 0.92))
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer.top_level = true
	outer.mesh = bolt_mesh(pts, outer_w)
	parent.add_child(outer)

	var core := MeshInstance3D.new()
	core.material_override = _bolt_mat(Color(1.0, 1.0, 1.0, 1.0))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.top_level = true
	core.mesh = bolt_mesh(pts, core_w)
	parent.add_child(core)

	parent.get_tree().create_timer(life).timeout.connect(func():
		if is_instance_valid(outer):
			outer.queue_free()
		if is_instance_valid(core):
			core.queue_free()
	)


static func lightning_bolt(parent: Node, start: Vector3, end: Vector3, shooter: Node, damage := 32.0) -> void:
	# Authentic Avatar Azula/Ozai Lightning: blazing white-core cyan-aura beam flickering 4x with spidering side forks!
	if parent == null or not parent.is_inside_tree():
		return
	var tree := parent.get_tree()

	# 4 rapid re-jagging pulses over 0.36s so it feels like a roaring sustained Avatar lightning stream!
	for pulse in 4:
		var p_idx: int = pulse
		tree.create_timer(float(p_idx) * 0.085).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			_dual_bolt(parent, start, end, 0.11, 0.26, 0.095, 0.75, 16)
			# 4 wild branching forks cracking outward along the main beam
			for _f in 4:
				var mid := start.lerp(end, randf_range(0.18, 0.85))
				var fork_end := mid + Vector3(randf_range(-4.2, 4.2), randf_range(-1.8, 3.0), randf_range(-4.2, 4.2))
				_dual_bolt(parent, mid, fork_end, 0.095, 0.10, 0.038, 0.42, 8)
		)

	# Intense blinding electric flash at launch & impact
	for lp in [[start, 4.5, 12.0], [end, 8.5, 18.0]]:
		var light := OmniLight3D.new()
		light.light_color = Color(0.35, 0.82, 1.0)
		light.light_energy = float(lp[1])
		light.omni_range = float(lp[2])
		parent.add_child(light)
		light.global_position = lp[0]
		var tw := light.create_tween()
		tw.tween_property(light, "light_energy", 0.0, 0.38)
		tw.tween_callback(light.queue_free)

	_sparks(parent, end, true)
	ring(parent, start, Color(0.35, 0.88, 1.0, 0.92), 2.8, 0.26)
	ring(parent, end, Color(0.55, 0.92, 1.0, 0.95), 4.6, 0.32)
	explode(parent, end, 4.4, damage, 3, shooter, true)
	# Blast every enemy hit by lightning off their feet (guaranteed knockdown + crackling electric sparks) & chain to another!
	var primary_hit: Node3D = null
	var bolt_dir := (end - start).normalized()
	for f in tree.get_nodes_in_group("fighters"):
		if f == shooter or f.get("dead") or not Teams.is_enemy(shooter, f) or not (f is Node3D):
			continue
		var fn := f as Node3D
		if fn.global_position.distance_to(end) <= 4.6:
			primary_hit = fn
			if fn.get("model") != null:
				shock_fx(fn, fn.get("model"), 0.95)
			if fn.has_method("knock_down"):
				fn.set("down_immune", 0.0)
				fn.call("knock_down", bolt_dir)
	if primary_hit != null:
		chain_lightning(parent, primary_hit, shooter, damage * 0.5, 10.0)
	hit_stop(tree, 0.06)

	if shooter != null and shooter.has_node("/root/Audio"):
		shooter.get_node("/root/Audio").call("sfx", "lightning", end, 1.0, 0.06, 2.2)


# ---------- Metalbending (5th Element: Kuvira strips, spinning discs, steel barrage) ----------
static func _metal_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.81, 0.88)
	mat.metallic = 0.92
	mat.roughness = 0.18
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.42, 0.52)
	mat.emission_energy_multiplier = 0.25
	return mat


static var _air_ribbon_mat_cache: ShaderMaterial = null

static func _air_ribbon_mat() -> Material:
	if _air_ribbon_mat_cache != null:
		return _air_ribbon_mat_cache
	if ResourceLoader.exists("res://scripts/air_ribbon.gdshader"):
		var sh: Shader = load("res://scripts/air_ribbon.gdshader")
		if sh != null:
			var sm := ShaderMaterial.new()
			sm.shader = sh
			_air_ribbon_mat_cache = sm
			return sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.95, 0.98, 1.0, 0.55)
	return m


static func to_air_vfx(root: Node3D) -> void:
	# Sleek, silky horizontal Avatar air blast (NO solid cone, pure wispy wind ribbons!)
	for n in root.get_children():
		if n is CollisionShape3D:
			continue
		if n is Node3D:
			n.visible = false

	var funnel := air_tornado(2.1, 0.16, 0.68, 7)
	funnel.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	funnel.position = Vector3(0.0, 0.0, 0.9)
	root.add_child(funnel)


static func air_scooter() -> Node3D:
	# Aang's iconic swirling Air Scooter ball of spinning wind rings!
	var holder := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.97, 1.0, 0.65)

	var core := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.42
	sp.height = 0.84
	core.mesh = sp
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.albedo_color = Color(0.90, 0.96, 1.0, 0.22)
	core.material_override = cmat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.position.y = 0.45
	holder.add_child(core)

	for i in 3:
		var ring_m := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.44
		tor.outer_radius = 0.54
		ring_m.mesh = tor
		ring_m.material_override = mat
		ring_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_m.position.y = 0.45
		ring_m.rotation_degrees = Vector3(float(i) * 58.0, float(i) * 40.0, float(i) * 35.0)
		holder.add_child(ring_m)
		var tw := ring_m.create_tween().set_loops()
		tw.tween_property(ring_m, "rotation:y", TAU, 0.42 + float(i) * 0.08).as_relative()
	return holder


static func _wind_ribbon_mesh(radius: float, width: float, span_deg := 260.0, segs := 20) -> ArrayMesh:
	# Smooth UV-mapped ribbon for the silky wispy air_ribbon.gdshader
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := deg_to_rad(span_deg)
	var start_a := -span * 0.5
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := start_a + span * u0
		var a1 := start_a + span * u1
		var w0 := (0.35 + 0.65 * sin(u0 * PI)) * width
		var w1 := (0.35 + 0.65 * sin(u1 * PI)) * width
		var y0 := u0 * 0.55
		var y1 := u1 * 0.55
		var p0_in := Vector3(cos(a0) * (radius - w0), y0, sin(a0) * (radius - w0))
		var p0_out := Vector3(cos(a0) * (radius + w0), y0, sin(a0) * (radius + w0))
		var p1_in := Vector3(cos(a1) * (radius - w1), y1, sin(a1) * (radius - w1))
		var p1_out := Vector3(cos(a1) * (radius + w1), y1, sin(a1) * (radius + w1))

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p0_out)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)

		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p1_in)
	return st.commit()


static func air_tornado(height := 5.0, bot_r := 0.35, top_r := 1.45, layers := 10) -> Node3D:
	# Pure wispy Avatar-style wind vortex — ZERO solid cone, only flowing translucent air ribbons!
	var holder := Node3D.new()
	var mat := _air_ribbon_mat()

	for i in layers:
		var u := float(i) / maxf(float(layers - 1), 1.0)
		var r := lerpf(bot_r, top_r, pow(u, 0.85))
		var w := lerpf(bot_r * 0.45, top_r * 0.28, u)
		var mi := MeshInstance3D.new()
		mi.mesh = _wind_ribbon_mesh(r, w, 290.0, 20)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = u * maxf(height - 0.35, 0.1)
		mi.rotation = Vector3(randf_range(-0.12, 0.12), float(i) * 1.1, randf_range(-0.12, 0.12))
		holder.add_child(mi)
		var spd := lerpf(0.32, 0.56, u)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "rotation:y", TAU, spd).as_relative()

	return holder


static func to_air_shield(root: Node3D) -> void:
	# Replace old air_shield_vfx with Avatar-style swirling concentric wind-ribbon dome
	var old_vis := root.get_node_or_null("Visual")
	if old_vis != null:
		old_vis.visible = false

	var holder := Node3D.new()
	holder.name = "AvatarAirShield"
	holder.position = Vector3(0.0, 1.25, 0.0)
	root.add_child(holder)

	# Subtle translucent wind dome shell
	var dome := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.95
	sp.height = 3.2
	dome.mesh = sp
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.88, 0.96, 1.0, 0.14)
	dome.material_override = dmat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(dome)

	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(0.94, 0.98, 1.0, 0.72)

	# 5 tilted spinning wind ribbons wrapping around the fighter
	for i in 5:
		var mi := MeshInstance3D.new()
		mi.mesh = _wind_ribbon_mesh(1.88, 0.22, 235.0, 18)
		mi.material_override = rmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = lerpf(-0.7, 0.6, float(i) / 4.0)
		mi.rotation_degrees = Vector3(lerpf(-28.0, 28.0, float(i) / 4.0), float(i) * 72.0, lerpf(18.0, -18.0, float(i) / 4.0))
		holder.add_child(mi)
		var tw := mi.create_tween().set_loops()
		tw.tween_property(mi, "rotation:y", TAU if i % 2 == 0 else -TAU, 0.55 + float(i) * 0.07).as_relative()

	# Pop-in animation
	holder.scale = Vector3.ONE * 0.2
	holder.create_tween().tween_property(holder, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _build_steel_blade_mesh(length := 1.45, width := 0.22, thick := 0.06) -> ArrayMesh:
	# Sculpted pointed steel blade / dagger (diamond cross-section tapering to razor tip & tail)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.0, -length * 0.65)
	var tail := Vector3(0.0, 0.0, length * 0.35)
	var l := Vector3(-width, 0.0, 0.0)
	var r := Vector3(width, 0.0, 0.0)
	var u := Vector3(0.0, thick, 0.0)
	var d := Vector3(0.0, -thick, 0.0)
	for tri in [
		[tip, u, r], [tip, r, d], [tip, d, l], [tip, l, u],
		[tail, r, u], [tail, d, r], [tail, l, d], [tail, u, l],
	]:
		st.add_vertex(tri[0])
		st.add_vertex(tri[1])
		st.add_vertex(tri[2])
	st.generate_normals()
	return st.commit()


static func to_metal(root: Node3D, kind := "strip") -> void:
	for n in root.get_children():
		if n is CollisionShape3D:
			continue
		if n is Node3D:
			n.visible = false
	var mat := _metal_mat()
	var m := MeshInstance3D.new()
	if kind == "disc":
		# Razor-edged spinning shuriken / steel saw disc
		var holder := Node3D.new()
		holder.name = "Spin"
		for i in 4:
			var b := MeshInstance3D.new()
			b.mesh = _build_steel_blade_mesh(0.95, 0.16, 0.04)
			b.rotation_degrees.y = float(i) * 90.0
			b.material_override = mat
			holder.add_child(b)
		root.add_child(holder)
		return
	elif kind == "lance":
		m.mesh = _build_steel_blade_mesh(2.1, 0.24, 0.08)
	else:
		m.mesh = _build_steel_blade_mesh(1.4, 0.18, 0.05)
	m.material_override = mat
	root.add_child(m)

	# Crisp metallic spark glint trail
	var sp := CPUParticles3D.new()
	sp.amount = 14
	sp.lifetime = 0.20
	sp.local_coords = false
	sp.direction = Vector3(0, 0, 1)
	sp.spread = 18.0
	sp.initial_velocity_min = 0.4
	sp.initial_velocity_max = 1.2
	sp.gravity = Vector3(0, -2.0, 0)
	var s := SphereMesh.new()
	s.radius = 0.035
	s.height = 0.07
	s.material = _unshaded()
	sp.mesh = s
	sp.color = Color(0.88, 0.94, 1.0, 0.85)
	root.add_child(sp)


static func tint_metal(root: Node) -> void:
	var mat := _metal_mat()
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi != null:
			mi.material_override = mat


static func metal_barrage(parent: Node, origin: Vector3, target_pos: Vector3, shooter: Node) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var tree := parent.get_tree()
	var mat := _metal_mat()
	for i in 8:
		var delay := float(i) * 0.07
		var a := lerpf(-1.2, 1.2, float(i) / 7.0)
		var spawn_off := Vector3(sin(a) * 1.8, 1.2 + cos(a) * 0.8, 0.0)
		tree.create_timer(delay).timeout.connect(func():
			if not is_instance_valid(parent) or not parent.is_inside_tree():
				return
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.28, 0.06, 1.45)
			blade.mesh = bm
			blade.material_override = mat
			parent.add_child(blade)
			var start_p := origin + spawn_off
			blade.global_position = start_p
			var aim_p := target_pos + Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.4), randf_range(-0.6, 0.6))
			if start_p.distance_to(aim_p) > 0.1:
				blade.look_at(aim_p, Vector3.UP)
			var tw := blade.create_tween()
			tw.tween_property(blade, "global_position", aim_p, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				if is_instance_valid(parent) and parent.is_inside_tree():
					explode(parent, aim_p, 2.2, 9.5, 4, shooter, i == 7)
				if is_instance_valid(blade):
					blade.queue_free()
			)
		)


# ---------- Dramatic Korra-Style Bending Clash ----------
static func clash_explosion(parent: Node, pos: Vector3, el_a: int, el_b: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col_a: Color = COLORS[el_a] if el_a >= 0 and el_a < COLORS.size() else Color.WHITE
	var col_b: Color = COLORS[el_b] if el_b >= 0 and el_b < COLORS.size() else Color.WHITE
	var mid_col := col_a.lerp(col_b, 0.5).lightened(0.3)

	# Expanding glowing clash dome
	var dome := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.6
	sp.height = 1.2
	dome.mesh = sp
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(mid_col.r, mid_col.g, mid_col.b, 0.72)
	dome.material_override = dmat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dome)
	dome.global_position = pos
	var tw := dome.create_tween().set_parallel(true)
	tw.tween_property(dome, "scale", Vector3.ONE * 5.2, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(dmat, "albedo_color:a", 0.0, 0.28)
	tw.chain().tween_callback(dome.queue_free)

	# Twin crossed elemental shockwave rings + sparks
	ring(parent, pos, Color(col_a, 0.9), 4.6, 0.30, 0.0)
	ring(parent, pos, Color(col_b, 0.9), 4.2, 0.30, 90.0)
	var s := SphereMesh.new()
	s.radius = 0.08
	s.height = 0.16
	s.material = _unshaded()
	_cpu(parent, pos, s, 26, 0.45, 5.0, 12.0, Vector3(0, -6.0, 0), Color(mid_col.r, mid_col.g, mid_col.b, 0.95))

	# Brief hit-stop + camera shake on the player
	var tree := parent.get_tree()
	hit_stop(tree, 0.055)
	var pl := tree.get_first_node_in_group("player")
	if pl != null and pl.has_method("add_shake"):
		pl.call("add_shake", 0.24)


# ---------- Korra-Style Elemental Jump Stunts ----------
static func jump_stunt(parent: Node, pos: Vector3, element: int) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var col: Color = COLORS[element] if element >= 0 and element < COLORS.size() else Color.WHITE
	match element:
		0:
			# Air: crisp swirling wind launch ring
			ring(parent, pos + Vector3(0, 0.15, 0), Color(0.95, 0.98, 1.0, 0.85), 2.8, 0.28)
		1:
			# Water: upward splash ring
			ring(parent, pos + Vector3(0, 0.15, 0), Color(0.50, 0.86, 1.0, 0.85), 2.5, 0.28)
			_splash(parent, pos + Vector3(0, 0.2, 0), false, false)
		2:
			# Earth: quick rock launch pillar popping under your feet!
			var rock := _spawn_real_rock(1.15, 1.35)
			var h: float = float(rock.get_meta("h", 1.5))
			parent.add_child(rock)
			rock.global_position = pos + Vector3(0.0, -h, 0.0)
			var tw := rock.create_tween()
			tw.tween_property(rock, "global_position:y", pos.y - 0.1, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.30)
			tw.tween_property(rock, "global_position:y", pos.y - h - 0.3, 0.22)
			tw.tween_callback(rock.queue_free)
		3:
			# Fire: jet-boot flame burst under feet
			_flames(parent, pos + Vector3(0, 0.2, 0), 0.55, false, 0.28, false)
			ring(parent, pos + Vector3(0, 0.15, 0), Color(1.0, 0.55, 0.12, 0.85), 2.4, 0.25)
		4:
			# Metal: chrome spring-plate burst
			ring(parent, pos + Vector3(0, 0.15, 0), Color(col.r, col.g, col.b, 0.9), 2.6, 0.25)
			burst(parent, pos + Vector3(0, 0.2, 0), 4, false, 0, false)
