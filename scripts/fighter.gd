extends CharacterBody3D

signal died

enum Difficulty { EASY, NORMAL, HARD }
enum Mode { CHASE, SPRINT, RETREAT, STRAFE }

const AIR := 0
const WATER := 1
const EARTH := 2
const FIRE := 3

@export var team := 1                            # 0 = the player's side, 1 = the other side
@export var difficulty: Difficulty = Difficulty.NORMAL
@export_enum("Air", "Water", "Earth", "Fire") var element: int = 3
@export var element_scenes: Array[PackedScene]   # order: air, water, earth, fire
@export var defense_scenes: Array[PackedScene]   # order: air shield, ice wall, earth wall, fire wall
@export var hit_scene: PackedScene               # not used any more, kept so the Inspector keeps working
@export var max_health := 150.0
@export var respawn_after := 4.0                 # seconds after dying; 0 = stay dead
@export var fall_depth := 14.0                   # falling this far below where he spawned = dead
@export var land_ledge_drop := 1.5

const HEAVY_HIT := 18.0   # a single hit this strong knocks him down

# He fights from a distance: closer than NEAR he backs off, farther than FAR he moves in
const NEAR := 11.0
const FAR := 22.0
const SPRINT_DIST := 32.0

# Difficulty settings: Easy, Normal, Hard
#  light_gap = seconds between the steps of a light combo, heavy_gap = seconds between heavy attacks
const DIFF := [
	{"move_speed": 5.0, "react": 0.15, "attack_gap": 3.2, "light_gap": 1.2, "combo_len": 2, "dmg": 0.6, "aim_error": 0.25, "lead": 0.0, "special_gap": 12.0, "heavy_gap": 14.0},
	{"move_speed": 6.5, "react": 0.45, "attack_gap": 2.4, "light_gap": 1.0, "combo_len": 3, "dmg": 1.0, "aim_error": 0.10, "lead": 0.5, "special_gap": 8.0,  "heavy_gap": 9.0},
	{"move_speed": 8.0, "react": 0.80, "attack_gap": 1.5, "light_gap": 0.7, "combo_len": 4, "dmg": 1.3, "aim_error": 0.03, "lead": 0.9, "special_gap": 5.0,  "heavy_gap": 6.0},
]

# Cast clip (special)
const CAST_START := 0.1
const STREAM_START := 0.85
const STREAM_END := 1.6
const VOLLEY_TIME := 1.2
const CAST_END := 2.1

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Anim
@onready var hand: Node3D = get_node_or_null("%HandMarker")
@onready var hand_l: Node3D = get_node_or_null("%HandMarkerL")
@onready var foot: Node3D = get_node_or_null("%FootMarker")
var _hp_bar_root: Node3D = null
var _hp_bar_fill: MeshInstance3D = null
var _hp_bar_mat: StandardMaterial3D = null

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var player: Node3D = null          # his current target: the nearest living fighter on the other team
var health := 100.0
var dead := false
var down := false          # knocked down
var down_immune := 0.0
var frozen := 0.0          # seconds left frozen in ice
var busy := false          # playing a move, dodging, blocking or staggering
var attacking := false     # in the middle of a combo
var guarding := false
var armor := false         # super armor while casting the special
var flipping := false      # the dodge somersault is playing
var move_id := 0           # changes whenever a new move starts (cancels the old one)
var current_anim := ""
var mode := Mode.STRAFE
var attack_cd := 1.5
var special_cd := 3.0
var heavy_cd := 5.0
var guard_cd := 0.0
var dodge_cd := 0.0
var jump_cd := 0.0
var hit_cd := 0.0
var inv := 0.0
var stun := 0.0
var flinch := 0.0
var think_t := 0.0
var retarget_t := 0.0
var strafe_dir := 1.0
var strafe_t := 2.0
var dash_t := 0.0
var dash_vec := Vector3.ZERO
var knock := Vector3.ZERO  # push from hits, fades out by itself
var fire_special_idx := 0
var spawn_pos := Vector3.ZERO
var kill_set := false
var kill_y := -1000.0      # below this height he is dead
var hand_fx: Array = []
var ground_y := 0.0        # height of the ground he last stood on
var was_floor := true
var ai_role := "vanguard"  # "sentinel" (corner/post guard), "flanker" (agile runner), "vanguard", "boss"
var aggro_radius := 0.0    # 0 = always active (Versus); >0 = stands guard until player approaches or attacks
var alerted := true
var post_pos := Vector3.ZERO
var reposition_t := 0.0    # forces realistic running/flanking/dodging between bursts instead of spamming!
var recent_hits := 0       # tracks consecutive hits taken so AI breaks out of combos with a dodge/shield!
var recent_hits_t := 0.0
var _idle_swap_t := 0.0
var _idle_idx := 0
var training_passive := false  # true in Training Dojo when sparring is OFF (stands & absorbs combos!)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 2
	add_to_group("fighters")
	if team != 0:
		add_to_group("enemies")
	add_to_group("team_" + str(team))
	set_meta("team", team)
	_check_assets()
	_load_extra_anims()
	_ensure_bone_markers()
	var skel_fix: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel_fix != null and anim != null:
		anim.root_node = anim.get_path_to(skel_fix.get_parent())
		anim.clear_caches()
	Fx.setup(element_scenes, defense_scenes)
	health = max_health
	spawn_pos = global_position
	post_pos = global_position
	alerted = (aggro_radius <= 0.0)
	ground_y = global_position.y
	kill_y = global_position.y - fall_depth
	for c in ["block", "idle", "run", "walk"]:
		if anim.has_animation(c):
			anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	for c in ["jump", "Jump", "fall", "Fall", "rise", "Rise", "death", "Death", "die", "dodge", "flip", "landing", "attack", "kick", "uppercut", "cast2", "earthBlock", "waterBend", "hit"]:
		if anim.has_animation(c):
			anim.get_animation(c).loop_mode = Animation.LOOP_NONE
	_build_hp_bar()
	print("FIGHTER ready | team=", team, " element=", element, " scenes=", element_scenes.size(), " hit clip=", _clip(["hit", "hit_reaction"]), " death clip=", _clip(["death", "die"]))


func apply_character_model(path: String) -> void:
	if path == "" or not ResourceLoader.exists(path) or model == null or anim == null:
		return
	var ps: PackedScene = load(path)
	if ps == null:
		return
	anim.stop()
	var old_char := model.get_node_or_null("Character")
	if old_char != null:
		model.remove_child(old_char)
		old_char.queue_free()
	else:
		for ch in model.get_children():
			if ch.find_child("Skeleton3D", true, false) != null:
				model.remove_child(ch)
				ch.queue_free()
				break
	var new_char := ps.instantiate() as Node3D
	if new_char == null:
		return
	new_char.name = "Character"
	model.add_child(new_char)
	var skel: Skeleton3D = new_char.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel != null:
		var min_y := 999.0
		for bname in ["mixamorig_LeftToeBase", "mixamorig_RightToeBase", "LeftToeBase", "RightToeBase", "mixamorig_LeftFoot", "mixamorig_RightFoot", "LeftFoot", "RightFoot"]:
			var bi := skel.find_bone(bname)
			if bi >= 0:
				var y := skel.get_bone_global_rest(bi).origin.y * skel.scale.y
				if y < min_y:
					min_y = y
		new_char.position.y = clampf(-min_y + 0.17, 0.14, 0.24) if min_y < 900.0 else 0.16
	else:
		new_char.position.y = 0.16
	var anim_root: Node = skel.get_parent() if skel != null else new_char
	anim.root_node = anim.get_path_to(anim_root)
	# Retarget all clips in this instance's AnimationLibrary to the new skeleton name
	if anim.has_animation_library(""):
		var lib := anim.get_animation_library("")
		for cname in lib.get_animation_list():
			var a := lib.get_animation(cname)
			if a != null:
				_retarget_anim_tracks(a)
	anim.clear_caches()
	hand = null
	hand_l = null
	foot = null
	_ensure_bone_markers()
	current_anim = ""
	if anim.has_animation("idle"):
		anim.play("idle")


func _get_ref_hips_y() -> float:
	for ref_name in ["idle", "run"]:
		if anim != null and anim.has_animation(ref_name):
			var ra := anim.get_animation(ref_name)
			for ti in ra.get_track_count():
				if ra.track_get_type(ti) == Animation.TYPE_POSITION_3D:
					var sub := String(ra.track_get_path(ti).get_concatenated_subnames()).to_lower()
					if sub.ends_with("hips") and ra.track_get_key_count(ti) > 0:
						var v: Vector3 = ra.track_get_key_value(ti, 0)
						return v.y
	return 0.90


func _retarget_anim_tracks(a: Animation, lock_root_xz := false, ref_hips_y := -1.0) -> void:
	var skel: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var skel_name := String(skel.name) if skel != null else "Skeleton3D"
	for ti in a.get_track_count():
		var np := a.track_get_path(ti)
		var sub := String(np.get_concatenated_subnames())
		if sub == "":
			continue
		if skel != null and skel.find_bone(sub) == -1:
			var alt := ("mixamorig_" + sub) if not sub.begins_with("mixamorig_") else sub.trim_prefix("mixamorig_")
			if skel.find_bone(alt) != -1:
				sub = alt
		a.track_set_path(ti, NodePath(skel_name + ":" + sub))
		if a.track_get_type(ti) == Animation.TYPE_POSITION_3D and sub.to_lower().ends_with("hips"):
			var kcount := a.track_get_key_count(ti)
			if kcount > 0:
				var first_v: Vector3 = a.track_get_key_value(ti, 0)
				var y_shift := (ref_hips_y - first_v.y) if ref_hips_y > 0.0 else 0.0
				for ki in kcount:
					var kv: Vector3 = a.track_get_key_value(ti, ki)
					var nx := first_v.x if lock_root_xz else kv.x
					var nz := first_v.z if lock_root_xz else kv.z
					var ny := maxf(kv.y + y_shift, 0.35)
					a.track_set_key_value(ti, ki, Vector3(nx, ny, nz))


static var _extra_anim_cache := {}

func _load_extra_anims() -> void:
	if anim == null:
		return
	# Duplicate the default AnimationLibrary so mutating it NEVER corrupts shared C++ AnimationMixer caches across fighters!
	var orig_lib: AnimationLibrary = anim.get_animation_library("")
	var lib: AnimationLibrary = orig_lib.duplicate(false) as AnimationLibrary if orig_lib != null else AnimationLibrary.new()
	var extras := [
		["flyingDodge", ["res://assets/models/anims/flyingDodge.res", "res://assets/models/FlyingDodge.fbx"]],
		["punch2", ["res://assets/models/anims/punch2.res", "res://assets/models/punch2.fbx"]],
		["stomp", ["res://assets/models/anims/stomp.res", "res://assets/models/Stomp.fbx"]],
		["flyingKick", ["res://assets/models/anims/flyingKick.res", "res://assets/models/FlyingKick.fbx", "res://assets/models/flyingKick.fbx", "res://assets/models/SpinningKick.fbx"]],
		["water1", ["res://assets/models/anims/water1.res", "res://assets/models/water1.fbx"]],
		["water2", ["res://assets/models/anims/water2.res", "res://assets/models/water2.fbx"]],
		["flyingLeg", ["res://assets/models/anims/flyingLeg.res", "res://assets/models/FlyingLeg.fbx"]],
		["roundhouseKick", ["res://assets/models/anims/roundhouseKick.res", "res://assets/models/Roundhouse Kick.fbx"]],
		["legSweep", ["res://assets/models/anims/legSweep.res", "res://assets/models/Leg Sweep.fbx"]],
		["runningKick", ["res://assets/models/anims/runningKick.res", "res://assets/models/runningKick.fbx"]],
		["twoHands", ["res://assets/models/anims/twoHands.res", "res://assets/models/TwoHands.fbx"]],
		["waterIdle", ["res://assets/models/anims/waterIdle.res", "res://assets/models/waterIdle.fbx"]],
		["earthFreeze", ["res://assets/models/anims/earthFreeze.res", "res://assets/models/EarthFreeze.fbx"]],
		["earthTrail", ["res://assets/models/anims/earthTrail.res", "res://assets/models/EarthTrail.fbx"]],
		["fightIdle1", ["res://assets/models/anims/fightIdle1.res", "res://assets/models/FightIdle1.fbx"]],
		["fightIdle2", ["res://assets/models/anims/fightIdle2.res", "res://assets/models/FightIdle2.fbx"]],
	]
	var ref_y := _get_ref_hips_y()
	for item in extras:
		var clip_name: String = str(item[0])
		if lib.has_animation(clip_name):
			continue
		if not _extra_anim_cache.has(clip_name):
			var found: Animation = null
			var paths: Array = item[1]
			for p in paths:
				var path_str: String = str(p)
				if not ResourceLoader.exists(path_str):
					continue
				var res: Resource = load(path_str)
				if res is Animation:
					found = (res as Animation).duplicate() as Animation
					break
				elif res is PackedScene:
					var inst := (res as PackedScene).instantiate()
					var ap: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
					if ap != null:
						for an in ap.get_animation_list():
							if String(an) == "RESET":
								continue
							var src_a := ap.get_animation(an)
							if src_a != null:
								found = src_a.duplicate() as Animation
								break
					inst.free()
					if found != null:
						break
			_extra_anim_cache[clip_name] = found
		var cached: Animation = _extra_anim_cache.get(clip_name, null) as Animation
		if cached != null:
			var dup := cached.duplicate() as Animation
			dup.loop_mode = Animation.LOOP_LINEAR if (clip_name in ["fightIdle1", "fightIdle2", "waterIdle"]) else Animation.LOOP_NONE
			_retarget_anim_tracks(dup, true, ref_y)
			lib.add_animation(clip_name, dup)
	anim.stop()
	if anim.has_animation_library(""):
		anim.remove_animation_library("")
	anim.add_animation_library("", lib)
	anim.clear_caches()


func _ensure_bone_markers() -> void:
	var skel: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	if hand == null:
		hand = _attach_bone_marker(skel, ["mixamorig_RightHand", "RightHand"], "HandMarker")
	if hand_l == null:
		hand_l = _attach_bone_marker(skel, ["mixamorig_LeftHand", "LeftHand"], "HandMarkerL")
	if foot == null:
		foot = _attach_bone_marker(skel, ["mixamorig_RightFoot", "RightFoot"], "FootMarker")


func _attach_bone_marker(skel: Skeleton3D, bone_names: Array, marker_name: String) -> Marker3D:
	for bn in bone_names:
		var idx := skel.find_bone(bn)
		if idx >= 0:
			var ba := BoneAttachment3D.new()
			ba.bone_name = bn
			ba.bone_idx = idx
			var mk := Marker3D.new()
			mk.name = marker_name
			ba.add_child(mk)
			skel.add_child(ba)
			return mk
	return null


func _build_hp_bar() -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, 2.35, 0.0)
	add_child(_hp_bar_root)

	var bg := MeshInstance3D.new()
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(1.26, 0.14)
	bg.mesh = bg_q
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.no_depth_test = true
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.albedo_color = Color(0.06, 0.07, 0.1, 0.8)
	bg.material_override = bg_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_root.add_child(bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fill_q := QuadMesh.new()
	fill_q.size = Vector2(1.2, 0.09)
	_hp_bar_fill.mesh = fill_q
	_hp_bar_mat = StandardMaterial3D.new()
	_hp_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_bar_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bar_mat.no_depth_test = true
	_hp_bar_mat.albedo_color = Color(0.3, 0.9, 0.45) if team == 0 else Color(0.95, 0.28, 0.24)
	_hp_bar_fill.material_override = _hp_bar_mat
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_bar_fill.position.z = 0.005
	_hp_bar_root.add_child(_hp_bar_fill)
	_update_hp_bar()


func _update_hp_bar() -> void:
	if _hp_bar_root == null or not is_instance_valid(_hp_bar_root):
		return
	_hp_bar_root.visible = not dead
	var ratio := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
	if is_instance_valid(_hp_bar_fill):
		_hp_bar_fill.scale.x = maxf(ratio, 0.001)
	if _hp_bar_mat != null:
		_hp_bar_mat.albedo_color = Color(0.3, 0.9, 0.45) if int(get_meta("team", team)) == 0 else Color(0.95, 0.28, 0.24)


# Fills any empty slot in the scene lists from your scene files
func _fill(arr: Array[PackedScene], paths: Array, label: String) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for i in paths.size():
		var s: PackedScene = null
		if i < arr.size():
			s = arr[i]
		if s == null:
			for p in paths[i]:
				if ResourceLoader.exists(p):
					s = load(p)
					break
		if s == null:
			print("FIGHTER ", label, " slot ", i, " is MISSING")
		out.append(s)
	return out


func _check_assets() -> void:
	element_scenes = _fill(element_scenes, [
		["res://scenes/air_blast.tscn"],
		["res://scenes/water_orb.tscn", "res://scenes/water_orb1.tscn"],
		["res://scenes/rock.tscn"],
		["res://scenes/fireball.tscn"],
		["res://scenes/rock.tscn"],
	], "ELEMENT")
	defense_scenes = _fill(defense_scenes, [
		["res://scenes/air_shield.tscn"],
		["res://scenes/ice_wall.tscn"],
		["res://scenes/earth_wall.tscn"],
		["res://scenes/firewall.tscn", "res://scenes/fire_wall.tscn"],
		["res://scenes/earth_wall.tscn"],
	], "DEFENSE")


# The first clip name that exists in his library ("" if none)
func _clip(names: Array) -> String:
	for n in names:
		if anim.has_animation(n):
			return n
	return ""


# ---------- Targets ----------
func _target_ok() -> bool:
	return player != null and is_instance_valid(player) and not player.get("dead")


# The nearest living fighter on the other team
func _pick_target():
	var best = null
	var best_d := INF
	var seen := {}
	for g in ["fighters", "enemies", "player"]:
		for f in get_tree().get_nodes_in_group(g):
			if f == self or seen.has(f) or f.get("dead"):
				continue
			seen[f] = true
			if int(f.get_meta("team", 0)) == team:
				continue
			var d := global_position.distance_to(f.global_position)
			if d < best_d:
				best_d = d
				best = f
	return best


# ---------- Main loop ----------
func _physics_process(delta: float) -> void:
	attack_cd = maxf(0.0, attack_cd - delta)
	special_cd = maxf(0.0, special_cd - delta)
	heavy_cd = maxf(0.0, heavy_cd - delta)
	guard_cd = maxf(0.0, guard_cd - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	jump_cd = maxf(0.0, jump_cd - delta)
	hit_cd = maxf(0.0, hit_cd - delta)
	down_immune = maxf(0.0, down_immune - delta)
	inv = maxf(0.0, inv - delta)
	stun = maxf(0.0, stun - delta)
	reposition_t = maxf(0.0, reposition_t - delta)
	recent_hits_t = maxf(0.0, recent_hits_t - delta)
	if recent_hits_t <= 0.0:
		recent_hits = 0
	flinch = move_toward(flinch, 0.0, delta * 2.5)

	if not is_on_floor():
		velocity.y -= gravity * 1.6 * delta
	else:
		ground_y = global_position.y
		if not kill_set:
			kill_set = true
			kill_y = global_position.y - fall_depth

	# Fell out of the arena
	if not dead and global_position.y < kill_y:
		print("FIGHTER fell out of the arena")
		health = 0.0
		_die()
		return

	retarget_t -= delta
	if retarget_t <= 0.0 or not _target_ok():
		retarget_t = 0.5
		player = _pick_target()

	# Frozen in ice: can't do anything until it shatters
	if frozen > 0.0 and not dead:
		frozen -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_slide_with_knock(delta)
		if frozen <= 0.0:
			frozen = 0.0
			anim.speed_scale = 1.0
			busy = false
			current_anim = ""
		return

	if dead or down or not _target_ok():
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_slide_with_knock(delta)
		_check_landing()
		_update_animation()
		return

	var d: Dictionary = DIFF[difficulty]
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / dist if dist > 0.01 else Vector3.FORWARD

	# Guard / Sentinel awareness: wait at corner post until player enters sight range or attacks!
	if not alerted:
		if dist <= aggro_radius:
			alerted = true
			_alert_nearby_allies(20.0)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_slide_with_knock(delta)
			_check_landing()
			_update_animation()
			return
	if dist > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
	if not flipping:
		model.rotation.x = lerpf(model.rotation.x, -flinch, 14.0 * delta)

	strafe_t -= delta
	if strafe_t <= 0.0:
		strafe_t = randf_range(1.2, 2.8)
		strafe_dir = 1.0 if randf() < 0.5 else -1.0

	# Training Dojo passive mode: stands guard and lets the player practice combos/moves freely!
	if training_passive:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_slide_with_knock(delta)
		_check_landing()
		_update_animation()
		return

	# Think a few times a second, only when free to act
	if not busy and not attacking and stun <= 0.0 and dash_t <= 0.0:
		think_t -= delta
		if think_t <= 0.0:
			think_t = 0.12
			_think(dist, d)

	_locomote(delta, dist, dir, d)
	_slide_with_knock(delta)
	_check_landing()
	_update_animation()


# Moves the body, adding the push from hits on top without disturbing normal movement
func _slide_with_knock(delta: float) -> void:
	# a push from a hit never carries you off the edge of the arena
	if knock.length() > 0.5 and is_on_floor():
		var ahead := global_position + Vector3(knock.x, 0.0, knock.z).normalized() * 1.8
		var q := PhysicsRayQueryParameters3D.create(ahead + Vector3(0, 0.6, 0), ahead + Vector3(0, -2.5, 0), 1)
		q.exclude = [get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			knock = Vector3.ZERO
	var saved := velocity
	velocity.x += knock.x
	velocity.z += knock.z
	move_and_slide()
	velocity = Vector3(saved.x, velocity.y, saved.z)
	knock *= exp(-6.0 * delta)


func _alert_nearby_allies(radius := 22.0) -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == self or not is_instance_valid(f) or f.get("dead"):
			continue
		if int(f.get_meta("team", -1)) == team:
			if global_position.distance_to(f.global_position) <= radius:
				f.set("alerted", true)


# ---------- Deciding what to do (Tiered Avatar AI: Easy = mission foot soldiers; Normal/Hard/Boss = smart masters!) ----------
func _think(dist: float, d: Dictionary) -> void:
	var is_smart := (difficulty != Difficulty.EASY or ai_role == "boss")
	# 1. Active defense: Bosses & skilled fighters react sharply; Easy mission soldiers only occasionally block/dodge
	var threat = _find_threat()
	var react_chance := float(d["react"]) if not is_smart else minf(float(d["react"]) + (0.28 if ai_role in ["flanker", "boss"] else 0.16), 0.92)
	if threat != null and randf() < react_chance:
		var prefer_guard := 0.70 if (element == EARTH or ai_role == "sentinel") else (0.20 if element == AIR else 0.45)
		if guard_cd <= 0.0 and randf() < prefer_guard:
			_guard()
		elif dodge_cd <= 0.0:
			_dodge(threat)
		elif is_smart and is_on_floor() and jump_cd <= 0.0 and element == AIR:
			velocity.y = 9.0
			jump_cd = 1.4
		return

	if is_smart and recent_hits >= 2:
		recent_hits = 0
		if dodge_cd <= 0.0 and (element == AIR or randf() < 0.65):
			_dodge({"direction": _flat_dir_to_player()})
			reposition_t = randf_range(0.55, 0.95)
			return
		elif guard_cd <= 0.0:
			_guard()
			return

	# 2. Read the player's state (only Captains, Hard AI & Bosses punish openings & counter shields!)
	var p_guarding: bool = bool(player.get("guarding"))
	var p_down: bool = bool(player.get("down"))
	var p_frozen: bool = float(player.get("frozen")) > 0.2
	var p_vulnerable: bool = p_down or p_frozen

	if is_smart and p_vulnerable and dist < 30.0:
		if special_cd <= 0.0 and dist > 7.0:
			_special()
			reposition_t = 0.7
			return
		if heavy_cd <= 0.0:
			_heavy()
			reposition_t = 0.6
			return
		if attack_cd <= 0.0:
			_attack()
			return

	if is_smart and p_guarding and dist < 24.0:
		if heavy_cd <= 0.0 and randf() < 0.55:
			_heavy()
			reposition_t = 0.8
			return
		mode = Mode.STRAFE
		strafe_t = 1.4
		reposition_t = 0.55
		return

	# 3. If currently repositioning/flanking/retreating, prioritize athletic movement over firing
	var hp_ratio := health / maxf(max_health, 1.0)
	if reposition_t > 0.0:
		if ai_role == "flanker" or element == AIR:
			mode = Mode.SPRINT if dist > 17.0 else Mode.STRAFE
		elif ai_role == "sentinel":
			mode = Mode.RETREAT if dist < 13.0 else Mode.STRAFE
		elif hp_ratio < 0.35 and dist < 14.0:
			mode = Mode.RETREAT
		else:
			mode = Mode.STRAFE if dist < 20.0 else Mode.CHASE
		return

	# 4. Role & Element-based tactical spacing & proactive defense
	var ideal_near := 13.0 if element == WATER else (8.5 if element == FIRE else (10.5 if element == EARTH else 12.0))
	var ideal_far := 24.0 if element == WATER else (17.0 if element == FIRE else 21.0)

	if ai_role == "sentinel":
		if dist < 9.5 and guard_cd <= 0.0 and randf() < 0.50:
			_guard()
			reposition_t = 0.75
			return
		if dist < 11.0 and dodge_cd <= 0.0 and randf() < 0.50:
			_dodge({"direction": _flat_dir_to_player()})
			reposition_t = 0.85
			return
	elif element == EARTH and dist < 9.5:
		# Earthbenders punish close-range rushers with Heavy/Special or Earth Wall!
		if special_cd <= 0.0 and randf() < 0.55:
			_special()
			reposition_t = 0.9
			return
		if heavy_cd <= 0.0 and randf() < 0.65:
			_heavy()
			reposition_t = 0.8
			return
	elif element == AIR and dist < 10.0 and dodge_cd <= 0.0 and randf() < 0.55:
		# Airbenders evade pressure effortlessly
		_dodge({"direction": _flat_dir_to_player()})
		reposition_t = 0.65
		return
	elif (ai_role == "flanker" or element == FIRE) and dist > ideal_far and dist < 32.0 and randf() < 0.50:
		mode = Mode.SPRINT
		reposition_t = randf_range(0.6, 1.0)
		return

	# 5. Choose when to attack (smart range selection + natural athletic rhythm)
	if special_cd <= 0.0 and dist > 9.0 and dist < 32.0 and randf() < (0.62 if ai_role == "boss" else 0.42):
		_special()
		reposition_t = randf_range(0.85, 1.45)
		return
	if heavy_cd <= 0.0 and dist > 7.0 and dist < 30.0 and randf() < 0.52:
		_heavy()
		reposition_t = randf_range(0.75, 1.25)
		return
	if attack_cd <= 0.0 and dist < (32.0 if ai_role == "sentinel" else 27.0):
		_attack()
		reposition_t = randf_range(0.45, 1.05) if ai_role != "boss" else randf_range(0.35, 0.75)
		return

	# 6. Tactical movement when weapons are on cooldown
	if ai_role == "sentinel":
		var off_post := global_position.distance_to(post_pos)
		if dist < ideal_near:
			mode = Mode.RETREAT
		elif off_post > 9.0 and dist > 20.0:
			mode = Mode.STRAFE
		else:
			mode = Mode.STRAFE if dist < 26.0 else Mode.CHASE
	elif dist > SPRINT_DIST:
		mode = Mode.SPRINT
	elif dist > ideal_far:
		mode = Mode.CHASE
	elif dist < ideal_near:
		mode = Mode.RETREAT
	else:
		mode = Mode.STRAFE


func _ally_separation() -> Vector3:
	# Keeps teammates spread out so they flank from multiple angles instead of clumping!
	var push := Vector3.ZERO
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == self or not is_instance_valid(f) or f.get("dead") or not (f is Node3D):
			continue
		if int(f.get_meta("team", -1)) != team:
			continue
		var diff: Vector3 = global_position - (f as Node3D).global_position
		diff.y = 0.0
		var d := diff.length()
		if d > 0.05 and d < 5.5:
			push += diff.normalized() * ((5.5 - d) / 5.5)
	return push


func _locomote(delta: float, dist: float, dir: Vector3, d: Dictionary) -> void:
	if dash_t > 0.0:
		dash_t -= delta
		velocity.x = dash_vec.x
		velocity.z = dash_vec.z
		dash_vec = dash_vec.lerp(Vector3.ZERO, 1.0 - exp(-4.5 * delta))
		return

	var side := dir.cross(Vector3.UP) * strafe_dir
	var spd: float = float(d["move_speed"]) * (1.12 if element == AIR else 1.0)
	var accel := spd * 7.5 if is_on_floor() else 20.0
	var wish := Vector3.ZERO
	if guarding or stun > 0.0:
		wish = Vector3.ZERO
	elif attacking:
		wish = side * 0.45         # drift sideways while shooting
		spd = 3.2
		if dist < NEAR - 2.0:
			wish = -dir * 0.75     # back away if you rush him
	elif busy:
		wish = Vector3.ZERO
	else:
		match mode:
			Mode.CHASE:
				wish = (dir + side * 0.25).normalized()
			Mode.SPRINT:
				wish = (dir + side * 0.18).normalized()
				spd *= 1.65
			Mode.RETREAT:
				wish = (-dir + side * 0.35).normalized()
				if is_on_wall():
					wish = side   # cornered: slip sideways
			Mode.STRAFE:
				wish = side
		# Blend in ally separation so squads surround & flank cleanly!
		var sep := _ally_separation()
		if sep.length() > 0.05:
			wish = (wish + sep * 0.85).normalized()
	velocity.x = move_toward(velocity.x, wish.x * spd, accel * delta)
	velocity.z = move_toward(velocity.z, wish.z * spd, accel * delta)

	# Stuck behind something: jump over it and switch sides
	if wish.length() > 0.1 and is_on_wall() and is_on_floor() and jump_cd <= 0.0:
		velocity.y = 8.5
		jump_cd = 0.9
		strafe_dir = -strafe_dir


# ---------- Helpers ----------
func _flat_dist() -> float:
	var to := player.global_position - global_position
	to.y = 0.0
	return to.length()


func _flat_dir_to_player() -> Vector3:
	var to := player.global_position - global_position
	to.y = 0.0
	return to.normalized() if to.length() > 0.01 else Vector3.FORWARD


func _chest_pos(side := 0.0) -> Vector3:
	var aim := _flat_dir_to_player()
	return global_position + Vector3(0, 1.5, 0) + aim * 0.9 + aim.cross(Vector3.UP) * 0.35 * side


func _hand_pos() -> Vector3:
	return hand.global_position if hand != null else _chest_pos()


func _foot_pos() -> Vector3:
	var p := foot.global_position if foot != null else _chest_pos()
	p.y = maxf(p.y, global_position.y + 1.18)
	return p + _flat_dir_to_player() * 0.55


func _aim_at_player(from: Vector3, spd: float) -> Vector3:
	var d: Dictionary = DIFF[difficulty]
	var target_pos: Vector3 = player.global_position + Vector3(0, 1.0, 0)
	var lead := float(d["lead"])
	if lead > 0.0:
		var t := from.distance_to(target_pos) / maxf(spd, 1.0)
		target_pos += player.velocity * t * lead
	var aim := (target_pos - from).normalized()
	var err := float(d["aim_error"])
	return aim.rotated(Vector3.UP, randf_range(-err, err))


# The nearest enemy shot that is flying at us
func _find_threat():
	var best = null
	var best_d := 999.0
	var me := global_position + Vector3(0, 1.0, 0)
	for p in get_tree().get_nodes_in_group("projectiles"):
		if not is_instance_valid(p):
			continue
		var sh = p.shooter
		if sh == self:
			continue
		if is_instance_valid(sh) and int(sh.get_meta("team", -1)) == team:
			continue
		var to_me: Vector3 = me - p.global_position
		var dist := to_me.length()
		if dist > 20.0 or dist < 1.2:
			continue
		if p.direction.dot(to_me.normalized()) < 0.76:
			continue
		if dist < best_d:
			best_d = dist
			best = p
	return best


# One projectile (used by every attack shape)
func _shoot(aim: Vector3, origin: Vector3, dmg: float, size: float, variant := 0, extra := {}) -> void:
	if not _target_ok() or element >= element_scenes.size() or element_scenes[element] == null:
		return
	var d: Dictionary = DIFF[difficulty]
	Bend.spawn(self, element_scenes[element], element, aim, origin, global_position.y, is_on_floor(),
		dmg * float(d["dmg"]), size, variant, extra, player)


# Aimed at the target, with the difficulty's accuracy and prediction
func _aimed(from: Vector3) -> Vector3:
	return _aim_at_player(from, float(Bend.STATS[element]["speed"]))


# ---------- Move runner ----------
func _run_move(clip: String, start: float, end: float, events: Array, speed_mult := 1.0) -> bool:
	if not anim.has_animation(clip):
		push_warning("Animation not found: " + clip)
		return false
	var a := anim.get_animation(clip)
	a.loop_mode = Animation.LOOP_NONE
	var clip_len := maxf(a.length, 0.05)
	var s_pos := clampf(start, 0.0, clip_len)
	var e_pos := clampf(end, 0.0, clip_len)
	move_id += 1
	var my := move_id
	var reverse := s_pos > e_pos
	busy = true
	current_anim = clip
	anim.speed_scale = 1.0
	var spd := maxf(speed_mult, 0.2)
	anim.play(clip, 0.06, -spd if reverse else spd, reverse)
	anim.seek(s_pos, true)

	for e in events:
		var ev_t := clampf(float(e[0]), 0.0, clip_len)
		await _wait_until(clip, ev_t, my, reverse)
		if move_id != my or dead or not is_inside_tree() or anim.current_animation != clip:
			return false
		e[1].call()

	await _wait_until(clip, e_pos, my, reverse)
	if move_id != my or dead or not is_inside_tree():
		return false
	busy = false
	current_anim = ""
	return true


func _wait_until(clip: String, t: float, id: int, reverse := false) -> void:
	while id == move_id and not dead and is_inside_tree() and anim.current_animation == clip:
		var p := anim.current_animation_position
		if (reverse and p <= t) or (not reverse and p >= t):
			return
		var tree := get_tree()
		if tree == null:
			return
		await tree.process_frame


func _busy_for(t: float) -> void:
	move_id += 1
	var my := move_id
	busy = true
	await get_tree().create_timer(t).timeout
	if move_id == my and not dead:
		busy = false
		current_anim = ""


# ---------- Light combo ----------
func _attack() -> void:
	var d: Dictionary = DIFF[difficulty]
	attacking = true
	attack_cd = 99.0
	var combo_list := Bend.combo_for(element)
	var steps: int = d["combo_len"]
	for i in steps:
		if dead or down or frozen > 0.0 or not _target_ok():
			break
		var step: Dictionary = combo_list[i % combo_list.size()]
		var variant: int = i % Bend.VARIANTS[element].size()
		var events := []
		for r in step["releases"]:
			events.append([r, _step_hit.bind(step, variant)])
		var ok: bool = await _run_move(step["clip"], step["start"], step["end"], events, float(step.get("speed", 1.0)))
		if not ok or not _target_ok() or _flat_dist() > 45.0:
			break
		await get_tree().create_timer(float(d["light_gap"])).timeout     # a pause between steps: no spamming
	attacking = false
	attack_cd = float(d["attack_gap"]) * randf_range(0.8, 1.25)


func _step_hit(step: Dictionary, variant: int) -> void:
	if not _target_ok() or dead:
		return
	var origin := _hand_pos() if step["from"] == "hand" else _foot_pos()
	var st := Bend.step_style(step, element)
	var pat: String = st["pat"]
	# the round burst only reaches close targets; from far away he fans his shots instead
	if pat == "ring" and _flat_dist() > 12.0:
		pat = "fan4"
	Bend.pattern(pat, _aimed(origin), origin, global_position + Vector3(0, 1.2, 0),
		float(step["dmg"]), float(step["size"]), variant, st["extra"], _shoot)


# ---------- Heavy attack ----------
func _heavy() -> void:
	var d: Dictionary = DIFF[difficulty]
	heavy_cd = float(d["heavy_gap"]) * randf_range(0.9, 1.2)
	attack_cd = maxf(attack_cd, 1.5)
	attacking = true
	var h: Dictionary = Bend.HEAVY
	await _run_move(h["clip"], h["start"], h["end"], [[h["release"], _heavy_shot]])
	attacking = false


func _heavy_shot() -> void:
	if not _target_ok() or dead:
		return
	var origin := _hand_pos()
	_shoot(_aimed(origin), origin, float(Bend.HEAVY["dmg"]), float(Bend.HEAVY["size"]), 0, Bend.HEAVY_STYLE[element])


# ---------- Water cast: gather the water (waterBend), then a snappy push sends it out ----------
func _water_cast(action: Callable) -> void:
	if not anim.has_animation("waterBend"):
		await _run_move("cast2", CAST_START, CAST_END, [[VOLLEY_TIME, action]])
		return
	_water_hands(true)
	var spd := float(Bend.WATERBEND.get("speed", 1.45))
	var ok: bool = await _run_move("waterBend", Bend.WATERBEND["start"], Bend.WATERBEND["gather"], [], spd)
	if ok and not dead and not down and frozen <= 0.0:
		if anim.has_animation("attack"):
			await _run_move("attack", 0.6, 1.38, [[1.02, action]], 1.25)
		else:
			action.call()
	_water_hands(false)


func _water_hands(on: bool) -> void:
	for n in hand_fx:
		if is_instance_valid(n):
			n.queue_free()
	hand_fx.clear()
	if not on:
		return
	for h in [hand, hand_l]:
		if h != null:
			hand_fx.append(Fx.hand_water(h))
	hand_fx.append(Fx.water_float(model))


# ---------- Special ----------
func _special() -> void:
	var d: Dictionary = DIFF[difficulty]
	special_cd = float(d["special_gap"]) * randf_range(0.9, 1.2)
	attack_cd = maxf(attack_cd, 1.0)
	armor = true
	match element:
		AIR:
			if anim.has_animation("twoHands"):
				var th_len := anim.get_animation("twoHands").length
				await _run_move("twoHands", 0.0, th_len, [[th_len * 0.52, _air_tornado]], 1.25)
			else:
				await _run_move("cast2", CAST_START, CAST_END, [[VOLLEY_TIME, _air_tornado]])
		WATER:
			if anim.has_animation("twoHands"):
				var th_len := anim.get_animation("twoHands").length
				await _run_move("twoHands", 0.0, th_len, [[th_len * 0.52, _water_freeze]], 1.25)
			else:
				await _water_cast(_water_freeze)
		EARTH:
			await _earth_combo()
		FIRE:
			var fmode := fire_special_idx % 3
			fire_special_idx += 1
			if fmode == 0:
				if anim.has_animation("twoHands"):
					var th_len := anim.get_animation("twoHands").length
					Fx.lightning_charge(model, maxf(th_len * 0.52 / 1.2, 0.5))
					await _run_move("twoHands", 0.0, th_len, [[th_len * 0.52, _fire_lightning]], 1.2)
				else:
					Fx.lightning_charge(model, maxf(VOLLEY_TIME - CAST_START, 0.5))
					await _run_move("cast2", CAST_START, CAST_END, [[VOLLEY_TIME, _fire_lightning]], 1.1)
			elif fmode == 1:
				var events := []
				var n := 8
				for i in n:
					var t := STREAM_START + i * (STREAM_END - STREAM_START) / float(n - 1)
					var side := 1.0 if i % 2 == 0 else -1.0
					events.append([t, func(): _fire_stream_shot(side)])
				await _run_move("cast2", CAST_START, CAST_END, events)
			else:
				await _run_move("cast2", CAST_START, CAST_END, [[VOLLEY_TIME, _fire_rocket]])
	armor = false


func _fire_stream_shot(side: float) -> void:
	if not _target_ok() or dead:
		return
	var origin := _chest_pos(side)
	_shoot(_aimed(origin), origin, 0.8, 1.0)


func _fire_rocket() -> void:
	if not _target_ok() or dead:
		return
	var origin := _hand_pos()
	_shoot(_aimed(origin), origin, 1.0, 2.4, 0,
		{"speed": 40.0, "damage": 26.0, "knockback": 4.5, "explode": 5.0, "knockdown": true})


func _fire_lightning() -> void:
	if not _target_ok() or dead:
		return
	var origin := _hand_pos()
	var end_pos: Vector3 = player.global_position + Vector3(0.0, 1.0, 0.0)
	Fx.lightning_bolt(get_parent(), origin, end_pos, self, 24.0 * float(DIFF[difficulty]["dmg"]))


func _air_tornado() -> void:
	if not _target_ok() or dead:
		return
	var vis: Node3D = Fx.air_tornado(5.6)
	var aim := _flat_dir_to_player()
	var pos := global_position + aim * 5.0
	Zone.create(get_parent(), pos, self, AIR, {
		"duration": 4.0, "radius": 3.0, "height": 6.0, "tick_damage": 9.0 * float(DIFF[difficulty]["dmg"]),
		"pull": 5.0, "lift": 4.5, "move_dir": aim, "move_speed": 5.0, "knockdown_end": true}, vis)


# Water special: surging Flush of Water that flash-freezes into Ice on contact!
func _water_freeze() -> void:
	if not _target_ok() or dead:
		return
	var origin := _hand_pos()
	_shoot(_aimed(origin), origin, 1.0, 1.55, 0, {
		"kind": "whip", "speed": 32.0, "damage": 12.0 * float(DIFF[difficulty]["dmg"]),
		"knockback": 2.0, "homing": 2.0, "freeze_on_hit": 2.6, "no_rise": true
	})


# Earth Special: Earth Trail -> rolling floor trail of sculpted rocks pushing & knocking down the target!
func _earth_combo() -> void:
	if not _target_ok():
		return
	var aim := _flat_dir_to_player()
	var dmg_m: float = float(DIFF[difficulty]["dmg"])
	var et_clip := _clip(["earthTrail", "stomp"])
	if et_clip != "":
		var s_len := anim.get_animation(et_clip).length
		var impact_t := clampf(s_len * 0.45, 0.22, 0.65)
		await _run_move(et_clip, 0.0, minf(s_len, 1.25), [[impact_t, func():
			if not dead:
				Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, ground_y, global_position.z), aim, self, dmg_m)
		]], 1.2)
	else:
		Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, ground_y, global_position.z), aim, self, dmg_m)


func _earth_rock_scene() -> PackedScene:
	if Fx.rock_scenes.size() > 0:
		return Fx.rock_scenes[randi() % Fx.rock_scenes.size()]
	return null


func _earth_lift(pos: Vector3) -> void:
	var vis := Node3D.new()
	var scene := _earth_rock_scene()
	if scene != null:
		for i in 5:
			var rock := Fx.make_rock(scene, randf_range(1.0, 1.8), 1.6)
			var a := TAU * float(i) / 5.0
			rock.position = Vector3(cos(a), 0.0, sin(a)) * 1.3
			rock.rotation.y = randf() * TAU
			vis.add_child(rock)
		var mid := Fx.make_rock(scene, 2.2, 1.8)
		vis.add_child(mid)
	pos.y = global_position.y
	Fx.ring(get_parent(), pos + Vector3(0, 0.08, 0), Color(Fx.COLORS[EARTH], 0.7), 2.6, 0.4)
	Zone.create(get_parent(), pos, self, EARTH, {
		"delay": 0.35, "duration": 1.2, "radius": 2.4, "height": 4.0,
		"launch": 10.0, "knockdown_start": true, "rise_visual": true}, vis)


func _flying_kick(target_pos: Vector3) -> void:
	var to := target_pos - global_position
	to.y = 0.0
	var dist := clampf(to.length(), 4.0, 16.0)
	var dir := to.normalized() if to.length() > 0.1 else Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))
	model.rotation.y = atan2(dir.x, dir.z)
	dash_vec = dir * (dist / 0.6)
	dash_t = 0.6
	inv = 0.5
	velocity.y = 5.5
	_run_move("kick", 0.4, 1.25, [])
	await get_tree().create_timer(0.62).timeout
	if dead:
		return
	Fx.explode(get_parent(), global_position, 5.0, 20.0 * float(DIFF[difficulty]["dmg"]), EARTH, self, true)


# ---------- Defense ----------
func _guard() -> void:
	if not _target_ok():
		return
	guard_cd = 4.0
	guarding = true
	move_id += 1
	var my := move_id
	busy = true
	current_anim = "block"
	if anim.has_animation("block"):
		anim.play("block", 0.1)
	if element < defense_scenes.size() and defense_scenes[element] != null:
		_spawn_defense()
	await get_tree().create_timer(randf_range(1.0, 1.8)).timeout
	if move_id == my and not dead:
		guarding = false
		busy = false
		current_anim = ""


func _spawn_defense() -> void:
	if not _target_ok():
		return
	var w = defense_scenes[element].instantiate()
	var aim := _flat_dir_to_player()
	if "owner_node" in w:
		w.owner_node = self
	if "element" in w:
		w.element = element
	get_parent().add_child(w)
	if element == AIR:
		Fx.to_air_shield(w)
	elif element == WATER:
		Fx.to_water_shield(w)
	var dist: float = w.get("spawn_distance") if "spawn_distance" in w else 2.5
	w.global_position = global_position + aim * dist
	w.look_at(w.global_position + aim, Vector3.UP)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", element, w.global_position)


func _dodge(threat) -> void:
	dodge_cd = 1.2
	var side: Vector3 = threat.direction.cross(Vector3.UP).normalized()
	if randf() < 0.5:
		side = -side
	dash_vec = side * 12.0
	dash_t = 0.3
	inv = 0.4
	velocity.y = 4.0
	model.rotation.y = atan2(side.x, side.z)
	if anim.has_animation("flyingDodge") and randf() < 0.55:
		current_anim = "flyingDodge"
		anim.play("flyingDodge", 0.05)
	elif anim.has_animation("dodge"):
		current_anim = "dodge"
		anim.play("dodge", 0.05)
	else:
		flipping = true
		Fx.flip_body(model, 1.0, get_tree(), 0.42)
		get_tree().create_timer(0.46).timeout.connect(func(): flipping = false)
	_busy_for(0.46)


# ---------- Freeze / Electric Shock ----------
func freeze(t: float, ice := true) -> void:
	if dead or inv > 0.0 or frozen > 0.0:
		return
	frozen = t
	guarding = false
	attacking = false
	armor = false
	flipping = false
	busy = true
	move_id += 1
	_water_hands(false)
	anim.speed_scale = 0.0
	if ice:
		Fx.ice_block(self, t)
	else:
		Fx.shock_fx(self, model, t)


# ---------- Health and hit reactions ----------
# A number that floats up from a fighter when he is hit
func _popup(amount: float, he: int) -> void:
	var p := get_parent()
	if p == null:
		return
	var l := Label3D.new()
	l.text = str(int(round(amount)))
	l.font_size = 64
	l.outline_size = 14
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	var c: Color = Fx.COLORS[he] if he >= 0 and he < Fx.COLORS.size() else Color(1, 1, 1)
	l.modulate = c.lightened(0.3)
	l.outline_modulate = Color(0, 0, 0, 0.9)
	p.add_child(l)
	l.global_position = global_position + Vector3(randf_range(-0.4, 0.4), 2.7, randf_range(-0.2, 0.2))
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.5, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


func take_damage(amount: float, from_dir := Vector3.ZERO) -> void:
	if dead or inv > 0.0:
		return
	if not alerted:
		alerted = true
		_alert_nearby_allies(24.0)
	var he: int = get_meta("hit_element", -1)
	var light: bool = get_meta("hit_light", false)
	set_meta("hit_light", false)
	if guarding:
		amount *= 0.2
		from_dir *= 0.3
	# If trapped in a Neck-High Rock Prison, ANY hit SHATTERS the stone; if frozen in Ice, Water/Ice shots SHATTER the ice!
	var shattered_prison := false
	if get_meta("earth_prison", null) != null and is_instance_valid(get_meta("earth_prison", null)):
		shattered_prison = Fx.shatter_earth_prison(self, from_dir)
		if shattered_prison:
			frozen = 0.0
			anim.speed_scale = 1.0
			busy = false
			current_anim = ""
			amount += 18.0
			if has_node("/root/Audio"):
				get_node("/root/Audio").call("sfx", "earth2", global_position, 2.0, 0.05, 1.1)
	elif he == WATER and get_meta("ice_prison", null) != null and is_instance_valid(get_meta("ice_prison", null)):
		shattered_prison = Fx.shatter_ice_prison(self)
		if shattered_prison:
			frozen = 0.0
			anim.speed_scale = 1.0
			busy = false
			current_anim = ""
			amount += 16.0
			if has_node("/root/Audio"):
				get_node("/root/Audio").call("sfx", "iceCrack", global_position, 2.0, 0.05, 1.2)
	health = maxf(0.0, health - amount)
	recent_hits += 1
	recent_hits_t = 2.4
	_update_hp_bar()
	print("FIGHTER hit ", snappedf(amount, 0.1), " | hp ", snappedf(health, 0.1), " / ", max_health)
	_popup(amount, he)
	var flat := Vector3(from_dir.x, 0.0, from_dir.z)
	knock += flat * (5.5 if shattered_prison else (1.5 if light else 4.5))   # big launch on prison shatter!
	Fx.flash(model, he, get_tree())
	flinch = 0.25 if light else 0.9                         # leans back (big, because the camera is far)
	if health <= 0.0:
		_die()
	elif shattered_prison:
		knock_down(from_dir)
	elif frozen > 0.0:
		pass
	elif amount >= HEAVY_HIT and not guarding and not armor and not light:
		knock_down(from_dir)                                # a heavy blast puts him on the ground
	elif not guarding and not armor and not light and not down and hit_cd <= 0.0 and amount >= 4.0:
		# stagger, then a short window where he can't be staggered again
		hit_cd = 1.6
		stun = 0.4
		attacking = false
		if is_on_floor():
			velocity.y = maxf(velocity.y, 3.0)               # a little hop back
		var c := _clip(["hit", "hit_reaction"])
		if c != "":
			current_anim = c
			anim.play(c, 0.05, 1.6)
		_busy_for(0.45)


# Heavy hits: launched backward, play fall -> lie -> rise clips. Can't happen again for 4 seconds.
func knock_down(dir := Vector3.ZERO) -> void:
	if dead or down or down_immune > 0.0 or inv > 0.0 or frozen > 0.0:
		return
	print("FIGHTER KNOCKED DOWN")
	down = true
	guarding = false
	attacking = false
	armor = false
	busy = true
	move_id += 1
	var my := move_id
	_water_hands(false)
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.01 else -Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))
	knock += d * 14.0
	velocity.y = 8.0

	var fall_clip := _clip(["fall", "Fall"])
	var rise_clip := _clip(["rise", "Rise"])
	if fall_clip != "" and rise_clip != "":
		var fa := anim.get_animation(fall_clip)
		var ra := anim.get_animation(rise_clip)
		anim.speed_scale = 1.0
		fa.loop_mode = Animation.LOOP_NONE
		current_anim = fall_clip
		anim.stop()
		anim.play(fall_clip, 0.0, 1.0)
		await get_tree().create_timer(clampf(fa.length, 0.35, 1.25)).timeout
		if dead:
			return
		_land_thud()
		await get_tree().create_timer(0.65).timeout
		if dead:
			return
		anim.speed_scale = 1.0
		ra.loop_mode = Animation.LOOP_NONE
		current_anim = rise_clip
		anim.stop()
		anim.play(rise_clip, 0.0, 1.0)
		await get_tree().create_timer(clampf(ra.length, 0.35, 1.25)).timeout
		if dead:
			return
		anim.stop()
	else:
		var hc := _clip(["hit", "hit_reaction"])
		if hc != "":
			anim.play(hc, 0.05, 0.7)
		var tw := create_tween()
		tw.tween_property(model, "rotation:x", -1.45, 0.3)
		tw.tween_callback(_land_thud)
		tw.tween_interval(1.0)
		tw.tween_property(model, "rotation:x", 0.0, 0.4)
		await tw.finished

	down = false
	down_immune = 4.0
	if not dead:
		busy = false
		current_anim = ""


func _land_thud() -> void:
	Fx.slam_crater(get_parent(), global_position)


func encase_in_rock(duration := 4.2) -> void:
	if dead or down:
		return
	frozen = maxf(frozen, duration)
	guarding = false
	attacking = false
	busy = true
	move_id += 1
	anim.speed_scale = 0.0
	velocity = Vector3.ZERO
	Fx.earth_prison(self, duration)


func _die() -> void:
	if dead:
		return
	print("FIGHTER DIED")
	dead = true
	_update_hp_bar()
	guarding = false
	attacking = false
	armor = false
	flipping = false
	frozen = 0.0
	anim.speed_scale = 1.0
	busy = true
	move_id += 1
	_water_hands(false)
	var c := _clip(["death", "die"])
	if c != "":
		current_anim = c
		anim.play(c, 0.1)
	else:
		create_tween().tween_property(model, "rotation:x", -1.5, 0.4)   # no clip: fall backward
	died.emit()
	if respawn_after > 0.0:
		await get_tree().create_timer(respawn_after).timeout
		_respawn()


func _respawn() -> void:
	health = max_health
	dead = false
	down = false
	busy = false
	attacking = false
	guarding = false
	frozen = 0.0
	inv = 0.0
	current_anim = ""
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	model.rotation.x = 0.0
	model.position = Vector3.ZERO
	anim.speed_scale = 1.0
	global_position = spawn_pos
	ground_y = spawn_pos.y
	attack_cd = 2.0
	special_cd = 3.0
	heavy_cd = 5.0
	_update_hp_bar()


# ---------- Animation ----------
func _play(anim_name: String, blend := 0.15, start := 0.0, speed_scale := 1.0) -> void:
	if anim_name == "" or anim_name == current_anim or not anim.has_animation(anim_name):
		return
	current_anim = anim_name
	anim.play(anim_name, blend, speed_scale)
	if start > 0.0:
		anim.seek(start, true)


# Landing: the "landing" clip plays ONLY after dropping onto lower ground than where he took off
func _check_landing() -> void:
	var on := is_on_floor()
	if on and not was_floor:
		var drop := ground_y - global_position.y
		var c := _clip(["landing", "land"])
		if drop >= land_ledge_drop and c != "" and not dead and not down and not attacking and not guarding:
			current_anim = c
			anim.play(c, 0.05)
			velocity.x *= 0.3
			velocity.z *= 0.3
			_busy_for(minf(anim.get_animation(c).length, 0.8))
	was_floor = on


func _update_animation() -> void:
	if dead or down or busy or attacking or stun > 0.0 or frozen > 0.0:
		return
	var horizontal := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor():
		if velocity.y > 0.5:
			_play("jump", 0.08, 0.3, 1.4)
		else:
			_play(_clip(["fall", "idle"]), 0.15)
	elif horizontal > 0.5:
		_play(_clip(["run", "walk"]))
	else:
		_idle_swap_t -= get_physics_process_delta_time()
		var idles: Array = []
		if anim.has_animation("fightIdle1"):
			idles.append("fightIdle1")
		if anim.has_animation("fightIdle2"):
			idles.append("fightIdle2")
		if not idles.is_empty():
			if _idle_swap_t <= 0.0:
				_idle_swap_t = randf_range(4.2, 6.8)
				_idle_idx = (_idle_idx + 1) % idles.size()
			_play(str(idles[_idle_idx % idles.size()]), 0.20, 0.0, 1.0)
		else:
			_play("idle")
