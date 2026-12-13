extends "res://scripts/fire_wall.gd"

@export var rocks: Array[PackedScene]   # drag your rock models here
@export var count := 6
@export var width := 6.0
@export var min_height_scale := 2.2     # How tall the rocks stretch
@export var max_height_scale := 3.5     # Max height multiplier
@export var burst_depth := 5.0          # How deep underground they start
@export var wall_hp := 40.0             # damage before the shield breaks

var hp := 40.0
var _broken := false
var pillar_nodes: Array = []


func _ready() -> void:
	hp = wall_hp
	add_to_group("shields")
	add_to_group("walls")

	if solid_size == Vector3.ZERO:
		solid_size = Vector3(5, 2.0, 0.9)
	super()

	for c in find_children("*", "CollisionObject3D", true, false):
		var co := c as CollisionObject3D
		co.collision_layer = co.collision_layer | 2
		co.collision_mask = co.collision_mask | 1 | 2 | 4

	var visual := Node3D.new()
	add_child(visual)

	# Earth Defense Shield: uses our sculpted Big Rock 1B (or Moon Rock) recolored to ONE unified warm stone color!
	var wall_src: PackedScene = Fx.big_rock_scene if Fx.big_rock_scene != null else Fx.moon_rock_scene
	if wall_src == null and not rocks.is_empty():
		wall_src = rocks[0]
	var pillars := 5
	for i in pillars:
		var t := float(i) / float(pillars - 1)
		var arch := 1.0 - absf(t - 0.5) * 0.45
		var w_size := randf_range(1.25, 1.55)
		var h_mult := lerpf(1.20, 1.65, arch)
		var r: Node3D = Fx.make_rock(wall_src, w_size, h_mult) if wall_src != null else Fx.make_faceted_rock(0.75, 2.4, 0.55, 6)
		Fx.apply_earth_rock_color(r)
		visual.add_child(r)
		pillar_nodes.append(r)

		var rh: float = float(r.get_meta("h", 2.4))
		var x := lerpf(-width * 0.40, width * 0.40, t)
		r.rotation = Vector3(randf_range(-0.10, 0.10), randf() * TAU, randf_range(-0.10, 0.10))

		var end := Vector3(x, -0.15, randf_range(-0.14, 0.14))
		r.position = end + Vector3(0, -rh - 0.5, 0)

		create_tween().tween_property(r, "position", end, 0.24) \
			.set_delay(absf(t - 0.5) * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func pick_and_pluck_pillar(from_pos: Vector3, aim_dir: Vector3, max_dist := 7.5) -> Dictionary:
	# Lets the Earthbender aim at ANY individual pillar in their Earth Wall and punch JUST that one rock!
	var best: Node3D = null
	var best_dot := 0.72
	var flat_aim := Vector3(aim_dir.x, 0.0, aim_dir.z).normalized()
	for p in pillar_nodes:
		if not is_instance_valid(p) or not (p is Node3D):
			continue
		var pn := p as Node3D
		var to := pn.global_position - from_pos
		var flat := Vector3(to.x, 0.0, to.z)
		var dist := flat.length()
		if dist < 0.4 or dist > max_dist:
			continue
		var d := flat.normalized().dot(flat_aim)
		if d > best_dot:
			best_dot = d
			best = pn
	if best == null:
		return {}
	var world_pos := best.global_position + Vector3(0.0, 1.1, 0.0)
	pillar_nodes.erase(best)
	best.queue_free()
	var remaining := 0
	for p in pillar_nodes:
		if is_instance_valid(p):
			remaining += 1
	if remaining <= 0:
		queue_free()
	return {"pos": world_pos}


func take_damage(amount: float, _from_dir := Vector3.ZERO) -> void:
	if _broken:
		return
	var hit_elem: int = int(get_meta("hit_element", -1))
	set_meta("hit_element", -1)

	hp -= maxf(amount, 1.0)
	if is_inside_tree() and get_parent() != null:
		Fx.burst(get_parent(), global_position + Vector3(0, 0.9, 0), hit_elem if hit_elem >= 0 else 2, false, 0, false)

	if hp <= 0.0:
		_broken = true
		if is_inside_tree() and get_parent() != null:
			Fx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.55, 0.42, 0.25, 0.65), 2.2, 0.28)
			Fx.rock_chunks(get_parent(), global_position + Vector3(0, 0.85, 0), 3)
		queue_free()
