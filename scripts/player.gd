extends CharacterBody3D

signal health_changed(value: float)

# ---------- Settings (editable in the Inspector) ----------
@export var speed := 10.6
@export var slide_speed := 18.5          # speed while sliding (hold Shift while moving)
@export var jump_velocity := 10.2
@export var gravity_mult := 2.65
@export var jump_skip := 0.3             # seconds of the jump clip to skip
@export var jump_speed_mult := 1.25      # playback speed of the jump clip
@export var flip_speed_mult := 1.35
@export var air_shot_delay := 0.20       # seconds between shots while flipping
@export var max_health := 300.0
@export var element_scenes: Array[PackedScene]   # order: air, water, earth, fire
@export var defense_scenes: Array[PackedScene]   # order: air shield, ice wall, earth wall, fire wall
@export var combo_reset := 2.2                   # seconds of pause before the light chain restarts
@export var light_cooldown := 0.14               # left click / J: seconds after the shot leaves before the next attack
@export var heavy_cooldown := 1.6                # right click / H
@export var uppercut_start := 0.0
@export var uppercut_peak := 0.35   # when the fist is highest: the rocks appear here
@export var uppercut_end := 0.9
@export var face_mouse_always := false           # true = body always faces aim direction, even while running

# Element lift (third Space press; Earth cannot lift)
@export var lift_height := 5.0
@export var lift_hover_time := 3.0
@export var lift_speed := 8.5
@export var descend_speed := 13.0
@export var land_ledge_drop := 1.5       # kept for inspector compatibility

# Camera: mouse controls yaw/pitch so you always see clearly
@export var cam_yaw_deg := 0.0
@export var cam_pitch_deg := -22.0
@export var cam_min_dist := 3.0
@export var cam_max_dist := 6.0

# Dodge (move + Mouse Thumb1 or Q): quick dash without leaving your mouse hand
@export var dodge_speed := 15.0
@export var dodge_duration := 0.28
@export var dodge_cooldown := 0.55

# Cast clip (special)
@export var cast_start := 0.1
@export var stream_start := 0.85
@export var stream_end := 1.6
@export var volley_time := 1.2
@export var cast_end := 2.1
@export var special_cooldown := 5.0
@export var wall_cooldown := 2.0

# Kept for inspector compatibility
@export var hit_scene: PackedScene
@export var fixed_camera := false
@export var mouse_sens := 0.003
@export var cam_turn_speed := 2.0
@export var aim_assist_deg := 0.0
@export var land_min_drop := 1.0
@export var fall_depth := 18.0

# Element numbers used everywhere in this script
const AIR := 0
const WATER := 1
const EARTH := 2
const FIRE := 3

const HEAVY_HIT := 18.0   # a single hit this strong (after blocking) knocks you down

var shake := 0.0
@onready var cam: Camera3D = $CameraPivot/SpringArm3D/Camera3D

# ---------- Node references ----------
@onready var pivot: Node3D = $CameraPivot
@onready var spring: SpringArm3D = $CameraPivot/SpringArm3D
@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Anim
@onready var hand: Node3D = %HandMarker
@onready var hand_l: Node3D = get_node_or_null("%HandMarkerL")
@onready var foot: Node3D = get_node_or_null("%FootMarker")
@onready var health_bar: ProgressBar = $HUD/HealthBar

# ---------- State ----------
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var jumps := 0                   # 0 = on the ground, 1 = jumped, 2 = double-jumped
var jumping := false             # true while mid-jump in the air
var busy := false
var in_move := false             # true while _run_move is driving the current clip
var flipping := false            # the double-jump flip is playing
var flip_busy := false           # fallback flip is playing
var deflect_t := 0.0             # perfect-guard deflect window
var flow := 0.0                  # 0..100 Avatar Flow / Chi meter (press E at 100%)
var combo_buffered := false      # buffers next click during an attack for snappy combos
var down_t := 0.0                # failsafe timer so player can never stay stuck knocked down
var _surf_spike_t := 0.0
var skate_attack_t := 0.0        # keeps elemental skate/surf active while moving + pressing J
var _hud_cd_slots: Array = []    # cooldown pills on HUD
var _hud_el_pills: Array = []    # [1 Air | 2 Water | 3 Earth | 4 Fire] pills
var _hud_hp_label: Label = null
var _hud_el_badge: PanelContainer = null
var _hud_toast: Label = null
var _hud_hp_fill: StyleBoxFlat = null
var _hud_flow_bar: ProgressBar = null
var _hud_flow_label: Label = null
var _hud_crosshair: Panel = null
var _hud_cross_style: StyleBoxFlat = null
var _hud_combo_label: Label = null
var _hit_combo := 0
var _hit_combo_t := 0.0
var lock_target: Node3D = null
var _lock_marker: MeshInstance3D = null
var current_anim := ""
var floor_y := 0.0               # height of the ground you last stood on
var kill_set := false
var kill_y := -18.0
var health := 100.0
var dead := false
var down := false                # knocked down (falling -> lying -> rising)
var down_immune := 0.0           # can't be knocked down again for a few seconds
var frozen := 0.0                # seconds left frozen in ice
var hit_cd := 0.0
var flinch := 0.0                # leans the body back when hit
var element := 0
var element_names := ["Air", "Water", "Earth", "Fire"]
var element_label := Label.new()
var move_id := 0                 # increases every time a new move starts (cancels the old one)
var guarding := false
var special_cd := 0.0
var wall_cd := 0.0
var light_cd := 0.0
var heavy_cd := 0.0
var air_shot_cd := 0.0
var fire_special_idx := 0
var water_special_idx := 0
var earth_special_idx := 0
var _idle_swap_t := 0.0
var _idle_idx := 0        # fire special cycles: 0 Lightning, 1 Stream, 2 Rocket
var knock := Vector3.ZERO        # push from hits, fades out by itself
var inv := 0.0                   # invulnerable time left (dodge)
var dodge_cd := 0.0
var dodge_t := 0.0
var dodge_vec := Vector3.ZERO
var last_dodge_ms := 0
var dodge_chain := 0
var touch_mode := false
var hand_fx: Array = []          # water in the hands and floating in front during water moves

var cam_yaw := 0.0
var cam_pitch := -22.0

# Sliding (hold Shift while moving)
var gliding := false
var slide_fx = null
var ride_lift := 0.0             # how high the character is raised while riding

# Element lift
var lift_on := false             # rising or hovering
var lift_down := false           # being lowered
var lift_used := false
var lift_t := 0.0
var lift_base := 0.0
var lift_fx: Node3D = null
var landed_from_lift := false

# Landing
var was_floor := true
var landing_busy := false

# Light combo state
var combo_index := 0
var step_variant := 0
var in_combo := false
var last_step_end_ms := 0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1 | 2           # the floor and the shield walls
	add_to_group("player")
	add_to_group("fighters")
	set_meta("team", 0)
	_check_assets()
	_apply_selected_character()
	_load_extra_anims()
	_ensure_bone_markers()
	Fx.setup(element_scenes, defense_scenes)
	anim.animation_finished.connect(_on_anim_finished)
	health = max_health
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Looping clips
	for c in ["block", "idle", "run", "walk"]:
		if anim.has_animation(c):
			anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR

	# One-shot clips
	for c in ["jump", "Jump", "fall", "Fall", "rise", "Rise", "death", "Death", "die", "dodge", "Roll", "roll", "flip", "landing", "attack", "kick", "uppercut", "cast2", "earthBlock", "waterBend", "hit"]:
		if anim.has_animation(c):
			anim.get_animation(c).loop_mode = Animation.LOOP_NONE

	_build_hud()
	_update_element_label()
	JapaneseTheme.style_fighter(self, element)

	# Mouse controls camera look smoothly; press Esc or Tab to toggle cursor
	cam_yaw = deg_to_rad(cam_yaw_deg)
	cam_pitch = cam_pitch_deg
	pivot.top_level = true
	pivot.global_position = global_position + Vector3(0, 1, 0)
	pivot.rotation = Vector3(0.0, cam_yaw, 0.0)
	spring.rotation = Vector3(deg_to_rad(cam_pitch), 0.0, 0.0)
	spring.collision_mask = 1
	spring.add_excluded_object(get_rid())
	spring.spring_length = cam_min_dist
	if not GameState.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _get_ref_hips_y() -> float:
	# Returns this character's true standing Hips Y-height from their built-in idle/run clip
	for ref_name in ["idle", "run"]:
		if anim != null and anim.has_animation(ref_name):
			var ra := anim.get_animation(ref_name)
			for ti in ra.get_track_count():
				if ra.track_get_type(ti) == Animation.TYPE_POSITION_3D:
					var sub := String(ra.track_get_path(ti).get_concatenated_subnames()).to_lower()
					if sub.ends_with("hips") and ra.track_get_key_count(ti) > 0:
						var v: Vector3 = ra.track_get_key_value(ti, 0)
						return v.y
	return 0.95


func _retarget_anim_tracks(a: Animation, lock_root_xz := false, ref_hips_y := -1.0) -> void:
	# Normalize Mixamo FBX track paths & Hips height so freshly dropped FBX clips NEVER sink into the floor or float!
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
		# Strip Mixamo XZ root-motion drift AND align Hips Y-height to this character's standing height!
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
	# Duplicate the default AnimationLibrary so mutating it NEVER corrupts shared C++ AnimationMixer caches across fighters!
	var orig_lib: AnimationLibrary = anim.get_animation_library("")
	var lib: AnimationLibrary = orig_lib.duplicate(false) as AnimationLibrary if orig_lib != null else AnimationLibrary.new()
	var extras := [
		["surf", ["res://assets/models/anims/surf.res", "res://assets/models/Skateboarding.fbx"], Animation.LOOP_LINEAR],
		["floating", ["res://assets/models/anims/floating.res", "res://assets/models/Floating.fbx"], Animation.LOOP_LINEAR],
		["flyingDodge", ["res://assets/models/anims/flyingDodge.res", "res://assets/models/FlyingDodge.fbx"], Animation.LOOP_NONE],
		["punch2", ["res://assets/models/anims/punch2.res", "res://assets/models/punch2.fbx"], Animation.LOOP_NONE],
		["stomp", ["res://assets/models/anims/stomp.res", "res://assets/models/Stomp.fbx"], Animation.LOOP_NONE],
		["flyingKick", ["res://assets/models/anims/flyingKick.res", "res://assets/models/FlyingKick.fbx", "res://assets/models/flyingKick.fbx", "res://assets/models/SpinningKick.fbx"], Animation.LOOP_NONE],
		["water1", ["res://assets/models/anims/water1.res", "res://assets/models/water1.fbx"], Animation.LOOP_NONE],
		["water2", ["res://assets/models/anims/water2.res", "res://assets/models/water2.fbx"], Animation.LOOP_NONE],
		["flyingLeg", ["res://assets/models/anims/flyingLeg.res", "res://assets/models/FlyingLeg.fbx"], Animation.LOOP_NONE],
		["roundhouseKick", ["res://assets/models/anims/roundhouseKick.res", "res://assets/models/Roundhouse Kick.fbx"], Animation.LOOP_NONE],
		["legSweep", ["res://assets/models/anims/legSweep.res", "res://assets/models/Leg Sweep.fbx"], Animation.LOOP_NONE],
		["runningKick", ["res://assets/models/anims/runningKick.res", "res://assets/models/runningKick.fbx"], Animation.LOOP_NONE],
		["twoHands", ["res://assets/models/anims/twoHands.res", "res://assets/models/TwoHands.fbx"], Animation.LOOP_NONE],
		["waterIdle", ["res://assets/models/anims/waterIdle.res", "res://assets/models/waterIdle.fbx"], Animation.LOOP_LINEAR],
		["earthFreeze", ["res://assets/models/anims/earthFreeze.res", "res://assets/models/EarthFreeze.fbx"], Animation.LOOP_NONE],
		["earthTrail", ["res://assets/models/anims/earthTrail.res", "res://assets/models/EarthTrail.fbx"], Animation.LOOP_NONE],
		["fightIdle1", ["res://assets/models/anims/fightIdle1.res", "res://assets/models/FightIdle1.fbx"], Animation.LOOP_LINEAR],
		["fightIdle2", ["res://assets/models/anims/fightIdle2.res", "res://assets/models/FightIdle2.fbx"], Animation.LOOP_LINEAR],
	]
	for item in extras:
		var clip_name: String = str(item[0])
		if lib.has_animation(clip_name):
			continue
		var loop_m: Animation.LoopMode = item[2]
		var lock_xz := (clip_name in ["flyingDodge", "flyingKick", "stomp", "punch2", "water1", "water2", "flyingLeg", "roundhouseKick", "legSweep", "runningKick", "twoHands", "waterIdle", "earthFreeze", "earthTrail", "fightIdle1", "fightIdle2"])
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
			dup.loop_mode = loop_m
			var ref_y := _get_ref_hips_y()
			_retarget_anim_tracks(dup, lock_xz, ref_y)
			lib.add_animation(clip_name, dup)
	anim.stop()
	if anim.has_animation_library(""):
		anim.remove_animation_library("")
	anim.add_animation_library("", lib)
	anim.clear_caches()


func _apply_selected_character() -> void:
	var idx := clampi(GameState.player_character, 0, GameState.CHARACTERS.size() - 1)
	if idx == 0:
		return
	var path := str(GameState.CHARACTERS[idx]["path"])
	if not ResourceLoader.exists(path):
		return
	var ps: PackedScene = load(path)
	if ps == null:
		return
	anim.stop()
	var old_char := model.get_node_or_null("Character")
	if old_char != null:
		model.remove_child(old_char)
		old_char.queue_free()
	var new_char := ps.instantiate() as Node3D
	if new_char == null:
		return
	new_char.name = "Character"
	model.add_child(new_char)
	_align_feet_to_floor(new_char)
	# Point Anim.root_node directly at the parent of Skeleton3D & clear mixer caches so animations never T-pose!
	var skel: Skeleton3D = new_char.find_child("Skeleton3D", true, false) as Skeleton3D
	var anim_root: Node = skel.get_parent() if skel != null else new_char
	anim.root_node = anim.get_path_to(anim_root)
	anim.clear_caches()
	current_anim = ""
	if anim.has_animation("idle"):
		anim.play("idle")
	hand = null
	hand_l = null
	foot = null


func _align_feet_to_floor(char_root: Node3D) -> void:
	# Automatically aligns any Mixamo character's feet/toes flush with y=0.0 so they never float OR sink!
	var skel: Skeleton3D = char_root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		char_root.position.y = 0.08
		return
	var min_y := 999.0
	for bname in ["mixamorig_LeftToeBase", "mixamorig_RightToeBase", "LeftToeBase", "RightToeBase", "mixamorig_LeftFoot", "mixamorig_RightFoot", "LeftFoot", "RightFoot"]:
		var bi := skel.find_bone(bname)
		if bi >= 0:
			var y := skel.get_bone_global_rest(bi).origin.y * skel.scale.y
			if y < min_y:
				min_y = y
	if min_y < 900.0:
		char_root.position.y = clampf(-min_y + 0.07, 0.02, 0.24)
	else:
		char_root.position.y = 0.08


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


func _build_hud() -> void:
	# Sleek top-left obsidian-and-gold fighter status card (never overlaps top-center scoreboard!)
	var status_card := PanelContainer.new()
	status_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_card.position = Vector2(16, 14)
	status_card.custom_minimum_size = Vector2(284, 72)
	var sc_st := StyleBoxFlat.new()
	sc_st.bg_color = Color(0.06, 0.08, 0.13, 0.84)
	sc_st.border_color = Color(0.92, 0.76, 0.38, 0.45)
	sc_st.set_border_width_all(2)
	sc_st.set_corner_radius_all(12)
	sc_st.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sc_st.shadow_size = 10
	sc_st.shadow_offset = Vector2(0, 4)
	sc_st.content_margin_left = 12
	sc_st.content_margin_right = 12
	sc_st.content_margin_top = 10
	sc_st.content_margin_bottom = 10
	status_card.add_theme_stylebox_override("panel", sc_st)
	$HUD.add_child(status_card)

	var sc_vb := VBoxContainer.new()
	sc_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_vb.add_theme_constant_override("separation", 6)
	status_card.add_child(sc_vb)

	# Re-parent & style health_bar inside the status card with crisp HP numbers
	if health_bar.get_parent() != null:
		health_bar.get_parent().remove_child(health_bar)
	health_bar.custom_minimum_size = Vector2(256, 22)
	health_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.05, 0.09, 0.92)
	bg.set_corner_radius_all(7)
	bg.border_color = Color(0.95, 0.82, 0.48, 0.35)
	bg.set_border_width_all(1)
	health_bar.add_theme_stylebox_override("background", bg)
	_hud_hp_fill = StyleBoxFlat.new()
	_hud_hp_fill.bg_color = Color(0.22, 0.82, 0.44)
	_hud_hp_fill.set_corner_radius_all(6)
	health_bar.add_theme_stylebox_override("fill", _hud_hp_fill)
	sc_vb.add_child(health_bar)

	_hud_hp_label = Label.new()
	_hud_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_hp_label.add_theme_font_size_override("font_size", 12)
	_hud_hp_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_hud_hp_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hud_hp_label.add_theme_constant_override("outline_size", 3)
	health_bar.add_child(_hud_hp_label)

	# Flow / Chi row
	var flow_row := HBoxContainer.new()
	flow_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow_row.add_theme_constant_override("separation", 8)
	sc_vb.add_child(flow_row)

	_hud_flow_bar = ProgressBar.new()
	_hud_flow_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_flow_bar.custom_minimum_size = Vector2(168, 12)
	_hud_flow_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_flow_bar.max_value = 100.0
	_hud_flow_bar.value = 0.0
	_hud_flow_bar.show_percentage = false
	var fbg := StyleBoxFlat.new()
	fbg.bg_color = Color(0.04, 0.05, 0.09, 0.92)
	fbg.set_corner_radius_all(5)
	_hud_flow_bar.add_theme_stylebox_override("background", fbg)
	var ffill := StyleBoxFlat.new()
	ffill.bg_color = Color(0.32, 0.72, 1.0)
	ffill.set_corner_radius_all(5)
	_hud_flow_bar.add_theme_stylebox_override("fill", ffill)
	flow_row.add_child(_hud_flow_bar)

	_hud_flow_label = Label.new()
	_hud_flow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_flow_label.text = "FLOW 0%"
	_hud_flow_label.add_theme_font_size_override("font_size", 12)
	_hud_flow_label.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	_hud_flow_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hud_flow_label.add_theme_constant_override("outline_size", 3)
	flow_row.add_child(_hud_flow_label)

	# 4 Sleek Element Switcher Pills right under the status card
	var pill_row := HBoxContainer.new()
	pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_row.position = Vector2(16, 92)
	pill_row.add_theme_constant_override("separation", 6)
	$HUD.add_child(pill_row)

	_hud_el_pills.clear()
	var el_pal := [Color(0.55, 0.78, 0.95), Color(0.18, 0.64, 0.98), Color(0.76, 0.58, 0.28), Color(0.96, 0.36, 0.14)]
	for i in 4:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.custom_minimum_size = Vector2(66, 24)
		var pst := StyleBoxFlat.new()
		pst.bg_color = Color(0.06, 0.08, 0.13, 0.78)
		pst.border_color = Color(1, 1, 1, 0.16)
		pst.set_border_width_all(1)
		pst.set_corner_radius_all(6)
		pst.content_margin_left = 6
		pst.content_margin_right = 6
		p.add_theme_stylebox_override("panel", pst)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "%d %s" % [i + 1, element_names[i].to_upper()]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		p.add_child(lbl)
		pill_row.add_child(p)
		_hud_el_pills.append({"panel": p, "style": pst, "label": lbl, "color": el_pal[i]})

	# Keep element_label hidden unless needed (e.g. death restart prompt)
	element_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	element_label.position = Vector2(16, 122)
	element_label.add_theme_font_size_override("font_size", 14)
	element_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	element_label.add_theme_constant_override("outline_size", 3)
	$HUD.add_child(element_label)

	# Toast label (DEFLECT!, AVATAR FLOW!, LIGHTNING!, etc.)
	_hud_toast = Label.new()
	_hud_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_hud_toast.offset_top = -125
	_hud_toast.offset_bottom = -70
	_hud_toast.offset_left = -200
	_hud_toast.offset_right = 200
	_hud_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_toast.add_theme_font_size_override("font_size", 34)
	_hud_toast.add_theme_color_override("font_color", Color(1.0, 0.94, 0.52))
	_hud_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_hud_toast.add_theme_constant_override("outline_size", 6)
	_hud_toast.modulate.a = 0.0
	$HUD.add_child(_hud_toast)

	# Animated Combo Counter on right side of screen (3 HIT!, 5 HIT!, 10 HIT!)
	_hud_combo_label = Label.new()
	_hud_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_combo_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_hud_combo_label.offset_left = -220
	_hud_combo_label.offset_right = -24
	_hud_combo_label.offset_top = -60
	_hud_combo_label.offset_bottom = 20
	_hud_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_combo_label.add_theme_font_size_override("font_size", 36)
	_hud_combo_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_hud_combo_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	_hud_combo_label.add_theme_constant_override("outline_size", 6)
	_hud_combo_label.modulate.a = 0.0
	$HUD.add_child(_hud_combo_label)

	# Crisp center aiming crosshair
	var ch_center := CenterContainer.new()
	ch_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	$HUD.add_child(ch_center)

	_hud_crosshair = Panel.new()
	_hud_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_crosshair.custom_minimum_size = Vector2(14, 14)
	_hud_cross_style = StyleBoxFlat.new()
	_hud_cross_style.bg_color = Color(1, 1, 1, 0.0)
	_hud_cross_style.border_color = Color(1, 1, 1, 0.85)
	_hud_cross_style.set_border_width_all(2)
	_hud_cross_style.set_corner_radius_all(7)
	_hud_crosshair.add_theme_stylebox_override("panel", _hud_cross_style)
	ch_center.add_child(_hud_crosshair)

	# Bottom-center modern action bar (6 sculpted tiles with keycap badges + element accent bars)
	var bar_holder := CenterContainer.new()
	bar_holder.name = "SkillBar"
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar_holder.offset_top = -82
	bar_holder.offset_bottom = -14
	bar_holder.visible = not GameState.touch_enabled()
	$HUD.add_child(bar_holder)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	bar_holder.add_child(row)

	_hud_cd_slots.clear()
	for spec in [
		{"key": "LMB / J", "name": "LIGHT"},
		{"key": "RMB / H", "name": "HEAVY"},
		{"key": "K",       "name": "SPECIAL"},
		{"key": "F",       "name": "SHIELD"},
		{"key": "Q",       "name": "DODGE"},
		{"key": "SHIFT",   "name": "SURF"},
	]:
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.custom_minimum_size = Vector2(96, 58)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.08, 0.13, 0.86)
		st.set_corner_radius_all(10)
		st.border_color = Color(0.92, 0.76, 0.38, 0.40)
		st.set_border_width_all(2)
		st.border_width_bottom = 4
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		st.shadow_size = 8
		st.shadow_offset = Vector2(0, 3)
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 5
		st.content_margin_bottom = 5
		panel.add_theme_stylebox_override("panel", st)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 3)
		panel.add_child(vb)

		var title := Label.new()
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.text = spec["name"]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color(0.97, 0.96, 0.92))
		title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		title.add_theme_constant_override("outline_size", 2)
		vb.add_child(title)

		var key_pill := PanelContainer.new()
		key_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kp_st := StyleBoxFlat.new()
		kp_st.bg_color = Color(0.14, 0.17, 0.24, 0.9)
		kp_st.set_corner_radius_all(5)
		kp_st.content_margin_left = 6
		kp_st.content_margin_right = 6
		kp_st.content_margin_top = 1
		kp_st.content_margin_bottom = 1
		key_pill.add_theme_stylebox_override("panel", kp_st)
		var sub := Label.new()
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub.text = spec["key"]
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
		key_pill.add_child(sub)
		var kc := CenterContainer.new()
		kc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kc.add_child(key_pill)
		vb.add_child(kc)

		row.add_child(panel)
		_hud_cd_slots.append({"panel": panel, "style": st, "sub": sub, "key": spec["key"], "title": title})


func _show_toast(msg: String, col := Color(1.0, 0.95, 0.55)) -> void:
	if _hud_toast == null:
		return
	_hud_toast.text = msg
	_hud_toast.add_theme_color_override("font_color", col)
	_hud_toast.modulate.a = 1.0
	var tw := _hud_toast.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_hud_toast, "modulate:a", 0.0, 0.35)


func _update_hud() -> void:
	if _hud_hp_fill != null:
		var r := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
		_hud_hp_fill.bg_color = Color(0.22, 0.82, 0.44) if r > 0.5 else (Color(0.95, 0.72, 0.2) if r > 0.25 else Color(0.92, 0.24, 0.22))
	if _hud_hp_label != null:
		_hud_hp_label.text = "%d / %d HP" % [int(ceil(health)), int(max_health)]
	if _hud_flow_bar != null:
		_hud_flow_bar.value = flow
	if _hud_flow_label != null:
		if flow >= 100.0:
			_hud_flow_label.text = "FLOW READY [E]"
			_hud_flow_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42))
		else:
			_hud_flow_label.text = "FLOW %d%%" % int(flow)
			_hud_flow_label.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
	if _hud_cross_style != null:
		var aimed_on := _lock_ok() or _front_target(38.0, 0.84) != null
		_hud_cross_style.border_color = Color(1.0, 0.86, 0.30, 0.96) if aimed_on else Color(1.0, 1.0, 1.0, 0.80)
	if _hud_cd_slots.size() < 6:
		return
	var sb := $HUD.get_node_or_null("SkillBar")
	if sb != null:
		sb.visible = not (touch_mode or GameState.touch_enabled())
	var el_col: Color = Fx.COLORS[element] if element >= 0 and element < Fx.COLORS.size() else Color.WHITE
	var cds := [light_cd, heavy_cd, special_cd, wall_cd, dodge_cd, 0.0]
	for i in 6:
		var slot: Dictionary = _hud_cd_slots[i]
		var cd: float = cds[i]
		var st: StyleBoxFlat = slot["style"]
		var sub: Label = slot["sub"]
		if i == 2:
			sub.text = "K / G" if (element == FIRE and cd <= 0.05) else (("%.1fs" % cd) if cd > 0.05 else str(slot["key"]))
		if cd > 0.05:
			st.border_color = Color(0.38, 0.40, 0.46, 0.35)
			st.bg_color = Color(0.05, 0.06, 0.09, 0.65)
			sub.text = "%.1fs" % cd
			sub.add_theme_color_override("font_color", Color(0.98, 0.54, 0.42))
		else:
			var active_surf := (i == 5 and gliding)
			st.border_color = Color(1.0, 0.88, 0.42, 0.95) if active_surf else Color(el_col, 0.78)
			st.bg_color = Color(el_col.r * 0.25, el_col.g * 0.25, el_col.b * 0.25, 0.88) if active_surf else Color(0.07, 0.09, 0.15, 0.86)
			if i != 2:
				sub.text = str(slot["key"])
			sub.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0))


# Fills any empty slot in the scene lists from your scene files, and prints what it found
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
			print(label, " slot ", i, " is MISSING - tell me the real file name for it")
		out.append(s)
	return out


func _check_assets() -> void:
	element_scenes = _fill(element_scenes, [
		["res://scenes/air_blast.tscn"],
		["res://scenes/water_orb.tscn", "res://scenes/water_orb1.tscn"],
		["res://scenes/rock.tscn"],
		["res://scenes/fireball.tscn"],
	], "ELEMENT")
	defense_scenes = _fill(defense_scenes, [
		["res://scenes/air_shield.tscn"],
		["res://scenes/ice_wall.tscn"],
		["res://scenes/earth_wall.tscn"],
		["res://scenes/firewall.tscn", "res://scenes/fire_wall.tscn"],
	], "DEFENSE")


func _clip(names: Array) -> String:
	for n in names:
		if anim.has_animation(n):
			return n
	return ""


# ---------- Aim & Camera Direction ----------
func _facing() -> Vector3:
	return Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))


func _lock_ok() -> bool:
	return lock_target != null and is_instance_valid(lock_target) and not lock_target.get("dead")


func _toggle_lock_on() -> void:
	if _lock_ok():
		_clear_lock_on()
		_show_toast("FREE AIM", Color(0.82, 0.88, 0.96))
		return
	var fwd := -pivot.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else _facing()
	var best: Node3D = null
	var best_score := 9999.0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == self or not is_instance_valid(f) or f.get("dead") or not Teams.is_enemy(self, f) or not (f is Node3D):
			continue
		var fn := f as Node3D
		var to := fn.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist < 0.5 or dist > 45.0:
			continue
		var dot := to.normalized().dot(fwd)
		if dot < 0.15:
			continue
		var score := dist * (1.4 - dot)
		if score < best_score:
			best_score = score
			best = fn
	if best != null:
		lock_target = best
		_attach_lock_marker(best)
		_show_toast("LOCKED ON", Color(1.0, 0.86, 0.36))


func _clear_lock_on() -> void:
	lock_target = null
	if _lock_marker != null and is_instance_valid(_lock_marker):
		_lock_marker.queue_free()
	_lock_marker = null


func _attach_lock_marker(target: Node3D) -> void:
	if _lock_marker != null and is_instance_valid(_lock_marker):
		_lock_marker.queue_free()
	var m := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.45, 0.45, 0.45)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.86, 0.28)
	mat.no_depth_test = true
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(0.0, 2.75, 0.0)
	m.rotation_degrees.z = 180.0
	target.add_child(m)
	var tw := m.create_tween().set_loops()
	tw.tween_property(m, "rotation:y", TAU, 1.1).as_relative()
	_lock_marker = m


func _aim_direction() -> Vector3:
	# Pure facing/camera aim — NEVER snaps to enemies behind your back! Only tracks lock_target when Lock-On is active.
	if _lock_ok():
		var to_t := lock_target.global_position - global_position
		to_t.y = 0.0
		if to_t.length() > 0.1:
			return to_t.normalized()
	var fwd := -pivot.global_basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length() > 0.01 else _facing()


func _target_point(maxd := 25.0) -> Vector3:
	if _lock_ok() and global_position.distance_to(lock_target.global_position) <= maxd:
		return lock_target.global_position
	var fwd := _aim_direction()
	return global_position + fwd * minf(12.0, maxd)


func _front_target(max_dist := 38.0, min_dot := 0.84) -> Node3D:
	# Smart face-to-face lock: ONLY picks an enemy directly in front of your camera/facing cone (never behind you!)
	var fwd := _aim_direction()
	var best: Node3D = null
	var best_score := 9999.0
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == self or not is_instance_valid(f) or f.get("dead") or not Teams.is_enemy(self, f) or not (f is Node3D):
			continue
		var fn := f as Node3D
		var to := fn.global_position - global_position
		var flat := Vector3(to.x, 0.0, to.z)
		var dist := flat.length()
		if dist < 0.8 or dist > max_dist:
			continue
		var dot := flat.normalized().dot(fwd)
		if dot < min_dot:
			continue
		var score := dist * (1.35 - dot)
		if score < best_score:
			best_score = score
			best = fn
	return best


func _smart_aim(from_pos: Vector3) -> Vector3:
	# Smart face-to-face target lock: locks onto enemies you are staring straight at (never behind you!)
	if _lock_ok():
		var aim_pt := lock_target.global_position + Vector3(0.0, 1.15, 0.0)
		var d := aim_pt - from_pos
		if d.length() > 0.1:
			return d.normalized()
	var front := _front_target(38.0, 0.84)
	if front != null:
		var aim_pt := front.global_position + Vector3(0.0, 1.15, 0.0)
		var d := aim_pt - from_pos
		if d.length() > 0.1:
			return d.normalized()
	var base := _aim_direction()
	# Standing on the floor: always shoot level horizontally (only pitch UP if explicitly looking skyward)
	if is_on_floor() and not _lifted():
		if cam != null and is_instance_valid(cam):
			var cam_y := (-cam.global_transform.basis.z).y
			if cam_y > 0.14:
				return Vector3(base.x, clampf(cam_y, 0.0, 0.45), base.z).normalized()
		return base
	# Airborne / lifted: allow gentle downward aim toward grounded enemies
	if cam != null and is_instance_valid(cam):
		var cam_fwd := -cam.global_transform.basis.z
		cam_fwd.y = clampf(cam_fwd.y, -0.35, 0.25)
		if cam_fwd.length() > 0.01:
			return cam_fwd.normalized()
	return Vector3(base.x, -0.15, base.z).normalized()


func _mouse_point(y: float) -> Vector3:
	if touch_mode:
		# no mouse on a phone: aim at the nearest enemy
		var e := _nearest_enemy()
		if e != null:
			return Vector3(e.global_position.x, y, e.global_position.z)
		var f := _facing()
		return Vector3(global_position.x + f.x * 8.0, y, global_position.z + f.z * 8.0)
	var mp := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(mp)
	var dirn := cam.project_ray_normal(mp)
	var hit = Plane(Vector3.UP, y).intersects_ray(from, dirn)
	if hit == null:
		return Vector3.INF
	return hit


func _face(d: Vector3, rate: float, delta: float) -> void:
	if d.length() < 0.01:
		return
	model.rotation.y = lerp_angle(model.rotation.y, atan2(d.x, d.z), rate * delta)


# ---------- Input (Mouse Look + Left/Right Click + Dodge + Abilities) ----------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_yaw -= event.relative.x * mouse_sens
		cam_pitch = clampf(cam_pitch - event.relative.y * mouse_sens * 55.0, -65.0, 12.0)
		pivot.rotation = Vector3(0.0, cam_yaw, 0.0)
		spring.rotation = Vector3(deg_to_rad(cam_pitch), 0.0, 0.0)

	if event is InputEventKey and not event.echo:
		if event.pressed:
			match event.physical_keycode:
				KEY_1: _set_element(AIR)
				KEY_2: _set_element(WATER)
				KEY_3: _set_element(EARTH)
				KEY_4: _set_element(FIRE)
				KEY_H: _heavy()
				KEY_K: _special()
				KEY_G: _fire_lightning_direct()
				KEY_E: _flow_burst()
				KEY_F: _guard_start()
				KEY_Q: _dodge()
				KEY_V: _toggle_lock_on()
				KEY_ESCAPE, KEY_TAB:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
				KEY_R:
					if dead:
						get_tree().reload_current_scene()
		elif event.physical_keycode == KEY_F:
			_guard_end()

	if event is InputEventMouseButton:
		if touch_mode or GameState.touch_enabled():
			return
		if event.pressed:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_attack()
				MOUSE_BUTTON_RIGHT:
					_heavy()
				MOUSE_BUTTON_MIDDLE:
					_toggle_lock_on()
				MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2:
					_dodge()


func _aim_world_point(max_dist := 35.0) -> Vector3:
	if cam == null:
		return _target_point(max_dist)
	var from := cam.global_position
	var dir := -cam.global_transform.basis.z.normalized()
	var to := from + dir * max_dist
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 1 | 2
	var exclude: Array[RID] = [get_rid()]
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is CollisionObject3D:
			exclude.append(e.get_rid())
	query.exclude = exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		return hit["position"]
	return to


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func on_hit_landed(dmg: float) -> void:
	add_shake(clampf(dmg * 0.01, 0.03, 0.18))
	flow = minf(100.0, flow + 12.0)
	_hit_combo += 1
	_hit_combo_t = 3.2
	if _hud_combo_label != null and _hit_combo >= 2:
		_hud_combo_label.text = "%d HIT!" % _hit_combo
		var c := Color(1.0, 0.96, 0.85) if _hit_combo < 5 else (Color(1.0, 0.84, 0.28) if _hit_combo < 10 else Color(1.0, 0.42, 0.18))
		_hud_combo_label.add_theme_color_override("font_color", c)
		_hud_combo_label.modulate.a = 1.0
		_hud_combo_label.scale = Vector2(1.28, 1.28)
		var ctw := _hud_combo_label.create_tween()
		ctw.tween_property(_hud_combo_label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _hud_cross_style != null and _hud_crosshair != null:
		_hud_cross_style.border_color = Color(1.0, 0.92, 0.35, 1.0)
		var tw := _hud_crosshair.create_tween()
		tw.tween_property(_hud_cross_style, "border_color", Color(1.0, 1.0, 1.0, 0.85), 0.18)


func _physics_process(delta: float) -> void:
	shake = move_toward(shake, 0.0, delta * 1.2)
	cam.h_offset = randf_range(-1.0, 1.0) * shake
	cam.v_offset = randf_range(-1.0, 1.0) * shake
	_update_camera_follow(delta)
	special_cd = maxf(0.0, special_cd - delta)
	wall_cd = maxf(0.0, wall_cd - delta)
	light_cd = maxf(0.0, light_cd - delta)
	heavy_cd = maxf(0.0, heavy_cd - delta)
	air_shot_cd = maxf(0.0, air_shot_cd - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	hit_cd = maxf(0.0, hit_cd - delta)
	down_immune = maxf(0.0, down_immune - delta)
	inv = maxf(0.0, inv - delta)
	deflect_t = maxf(0.0, deflect_t - delta)
	flinch = move_toward(flinch, 0.0, delta * 2.5)
	if _hit_combo_t > 0.0:
		_hit_combo_t -= delta
		if _hit_combo_t <= 0.0:
			_hit_combo = 0
			if _hud_combo_label != null:
				_hud_combo_label.modulate.a = 0.0
	if lock_target != null and not _lock_ok():
		_clear_lock_on()
	if _lock_ok():
		var to_l := lock_target.global_position - global_position
		to_l.y = 0.0
		if to_l.length() > 0.5:
			var target_yaw := atan2(-to_l.x, -to_l.z)
			cam_yaw = lerp_angle(cam_yaw, target_yaw, 8.0 * delta)
			pivot.rotation = Vector3(0.0, cam_yaw, 0.0)
	_update_hud()

	if dead:
		_apply_gravity(delta)
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		_slide_with_knock(delta)
		return

	if frozen > 0.0:
		frozen -= delta
		_apply_gravity(delta)
		velocity.x = 0.0
		velocity.z = 0.0
		_slide_with_knock(delta)
		if frozen <= 0.0:
			frozen = 0.0
			anim.speed_scale = 1.0
			down = false
			down_t = 0.0
			busy = false
			jumping = false
			current_anim = ""
		return

	if down:
		down_t += delta
		if down_t >= 3.2:
			down = false
			down_t = 0.0
			down_immune = 3.0
			busy = false
			anim.speed_scale = 1.0
			current_anim = ""
	else:
		down_t = 0.0

	_apply_gravity(delta)
	_handle_jump()
	_handle_lift(delta)
	_handle_slide()
	if Input.is_action_just_pressed("attack"):
		_attack()
	_move(delta)
	_slide_with_knock(delta)
	_check_landing()
	if kill_set and global_position.y < kill_y:
		print("PLAYER FELL | y=", snappedf(global_position.y, 0.1), " kill_y=", snappedf(kill_y, 0.1))
		_die()
		return
	_update_animation()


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


func _update_camera_follow(delta: float) -> void:
	var focus := global_position + Vector3(0.0, 1.35, 0.0)
	pivot.global_position = pivot.global_position.lerp(focus, 1.0 - exp(-12.0 * delta))
	var e := _nearest_enemy()
	var dist := cam_min_dist
	if e != null:
		var sep := global_position.distance_to(e.global_position)
		dist = clampf(cam_min_dist + sep * 0.25, cam_min_dist, cam_max_dist)
	spring.spring_length = lerpf(spring.spring_length, dist, 1.0 - exp(-5.0 * delta))
	# Dynamic FOV boost when surfing, dodging, or flying for crisp Flowbound speed feel
	var target_fov := 86.0 if gliding else (82.0 if dodge_t > 0.0 else (79.0 if _lifted() else 74.0))
	cam.fov = lerpf(cam.fov, target_fov, 1.0 - exp(-9.0 * delta))


# ---------- Physics ----------
func _lifted() -> bool:
	return lift_on or lift_down


func _apply_gravity(delta: float) -> void:
	if _lifted():
		return   # the element is carrying you
	if is_on_floor() and velocity.y <= 0.0:
		jumps = 0
		jumping = false
		lift_used = false
		floor_y = global_position.y
		if not kill_set:                       # the fall height is measured from the floor you first stand on
			kill_set = true
			kill_y = global_position.y - fall_depth
	else:
		velocity.y -= gravity * gravity_mult * delta


func _handle_jump() -> void:
	if guarding or down or flip_busy or landing_busy:
		return
	if not Input.is_action_just_pressed("jump"):
		return
	if _lifted():
		lift_on = false
		lift_down = true
		_dissolve_lift_fx()
		return
	if is_on_floor() and not jumping:
		_stop_glide()
		_cancel_combo()
		velocity.y = jump_velocity
		jumps = 1
		jumping = true
		flipping = false
		busy = false
		Fx.jump_stunt(get_parent(), global_position, element)
		var j_clip := _clip(["jump", "Jump"])
		if j_clip != "":
			var a := anim.get_animation(j_clip)
			a.loop_mode = Animation.LOOP_NONE
			current_anim = j_clip
			anim.play(j_clip, 0.0, jump_speed_mult)
			if jump_skip > 0.0:
				anim.seek(jump_skip, true)
	elif jumps == 1:
		_cancel_combo()
		jumping = false
		velocity.y = jump_velocity * 0.95
		jumps = 2
		Fx.jump_stunt(get_parent(), global_position, element)
		_start_flip()
	elif jumps >= 2 and not lift_used and element != EARTH:
		jumping = false
		_start_lift()


func _move(delta: float) -> void:
	if down:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		return

	if dodge_t > 0.0:
		dodge_t -= delta
		velocity.x = dodge_vec.x
		velocity.z = dodge_vec.z
		# Smooth athletic momentum decay during running kicks / dodges (no abrupt brick-wall stop!)
		if not (current_anim in ["dodge", "flyingDodge", "Roll", "roll"]):
			dodge_vec = dodge_vec.lerp(Vector3.ZERO, 1.0 - exp(-5.5 * delta))
		if dodge_t <= 0.0 and busy and current_anim in ["dodge", "flyingDodge", "Roll", "roll"]:
			busy = false
			current_anim = ""
		return

	var input := Input.get_vector("left", "right", "forward", "back")
	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var dir := cam_basis * Vector3(input.x, 0.0, input.y)
	dir.y = 0.0
	dir = dir.normalized()
	var moving := dir.length() > 0.1
	var spd := 0.0 if guarding else speed
	var accel := (86.0 if moving else 64.0) if is_on_floor() else 28.0
	if gliding:
		spd = slide_speed
		accel = 22.0
	elif _lifted():
		spd = speed * 0.90
	elif busy:
		spd = 0.0 if is_on_floor() else speed * 0.55   # plant feet solidly during attacks — zero sideways foot-sliding!
		accel = 38.0
	velocity.x = move_toward(velocity.x, dir.x * spd, accel * delta)
	velocity.z = move_toward(velocity.z, dir.z * spd, accel * delta)

	if not flip_busy:
		var prev_yaw := model.rotation.y
		if guarding or busy:
			_face(_aim_direction(), 34.0, delta)
		else:
			if gliding or (moving and not face_mouse_always):
				_face(dir, 11.0 if gliding else 18.0, delta)
			else:
				_face(_aim_direction(), 20.0, delta)
		# Smooth athletic forward lean when running/surfing + subtle bank into sharp turns!
		var horiz_spd := Vector2(velocity.x, velocity.z).length()
		var run_lean := clampf(horiz_spd / maxf(speed, 1.0), 0.0, 1.0) * 0.09 if (moving and is_on_floor() and not busy) else 0.0
		var target_lean := (0.28 if gliding else run_lean) - flinch
		model.rotation.x = lerpf(model.rotation.x, target_lean, 12.0 * delta)
		var yaw_delta := angle_difference(prev_yaw, model.rotation.y)
		var target_bank := clampf(-yaw_delta * (4.5 if gliding else 2.2), -0.22, 0.22) if (moving or gliding) else 0.0
		model.rotation.z = lerpf(model.rotation.z, target_bank, 10.0 * delta)
		model.position.y = lerpf(model.position.y, ride_lift if gliding else 0.0, 10.0 * delta)


# ---------- Element lift ----------
func _handle_lift(delta: float) -> void:
	if not _lifted():
		return
	if down or dead or flip_busy:
		_end_lift()
		return
	lift_t += delta
	if lift_on:
		if global_position.y < lift_base + lift_height - 0.05:
			velocity.y = lift_speed
		else:
			velocity.y = 0.0
		if lift_t >= lift_hover_time:
			lift_on = false
			lift_down = true
			_dissolve_lift_fx()
	if lift_down:
		velocity.y = -descend_speed
		if is_on_floor() or lift_t >= lift_hover_time + 2.5:
			_end_lift()
			return
	_update_lift_fx()


func _start_lift() -> void:
	if element >= element_scenes.size() or element_scenes[element] == null:
		return
	flipping = false
	jumping = false
	busy = false
	current_anim = ""
	lift_on = true
	lift_down = false
	lift_used = true
	landed_from_lift = true
	lift_t = 0.0
	lift_base = floor_y
	_stop_glide()
	_cancel_combo()
	_build_lift_fx()
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", element, global_position)
	Fx.ring(get_parent(), Vector3(global_position.x, lift_base + 0.08, global_position.z), Color(Fx.COLORS[element], 0.55), 2.2, 0.35)
	add_shake(0.1)


func _build_lift_fx() -> void:
	_free_lift_fx()
	var parent := get_parent()
	match element:
		AIR:
			lift_fx = Fx.air_tornado(1.0, 0.28, 0.95, 10)
			parent.add_child(lift_fx)
		WATER:
			lift_fx = Fx.water_column()
			parent.add_child(lift_fx)
		FIRE:
			lift_fx = Fx.fire_jets()
			model.add_child(lift_fx)
			lift_fx.position = Vector3(0, 0.05, 0)
	_update_lift_fx()


func _update_lift_fx() -> void:
	if not is_instance_valid(lift_fx):
		return
	var base := Vector3(global_position.x, lift_base, global_position.z)
	var height := maxf(global_position.y - lift_base, 0.1)
	match element:
		AIR:
			lift_fx.global_position = base
			lift_fx.scale = Vector3(1.0, clampf(height + 0.35, 0.8, 7.5), 1.0)
		WATER:
			lift_fx.global_position = base
			Fx.set_water_column_height(lift_fx, height + 0.35)


func _dissolve_lift_fx() -> void:
	if not is_instance_valid(lift_fx):
		return
	var n := lift_fx
	if n.get_parent() == model:
		lift_fx = null
		n.queue_free()
		return
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ZERO, 0.30)
	tw.tween_callback(func():
		if is_instance_valid(n) and n != lift_fx:
			n.queue_free()
	)


func _end_lift() -> void:
	lift_on = false
	lift_down = false
	_free_lift_fx()


func _free_lift_fx() -> void:
	var n := lift_fx
	lift_fx = null
	if not is_instance_valid(n):
		return
	if n.get_parent() == model:
		n.queue_free()
		return
	var tw := n.create_tween()
	tw.tween_property(n, "scale", n.scale * 0.01, 0.25)
	tw.tween_callback(n.queue_free)


# ---------- Slide on your element (hold Shift while moving, OR move + press J!) ----------
func _handle_slide() -> void:
	var dt := get_physics_process_delta_time()
	skate_attack_t = maxf(0.0, skate_attack_t - dt)
	var moving := Input.get_vector("left", "right", "forward", "back").length() > 0.1
	var shift := Input.is_physical_key_pressed(KEY_SHIFT)
	var want_surf := shift or skate_attack_t > 0.0
	if want_surf and moving and is_on_floor() and not busy and not guarding and not down and not _lifted() and not gliding:
		_start_glide()
	if gliding and (not want_surf or not moving or not is_on_floor() or down):
		_stop_glide()
	if gliding and element == EARTH:
		_surf_spike_t -= dt
		if _surf_spike_t <= 0.0:
			_surf_spike_t = 0.075
			Fx.earth_surf_spike(get_parent(), global_position)


func _start_glide() -> void:
	if gliding or down or element >= element_scenes.size() or element_scenes[element] == null:
		return
	gliding = true
	_cancel_combo()
	ride_lift = 0.0
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", element, global_position)
	match element:
		AIR:
			var sc := Fx.air_scooter()
			model.add_child(sc)
			ride_lift = 0.65
			slide_fx = sc
		WATER:
			var ws := Fx.water_surf()
			model.add_child(ws)
			ride_lift = 0.16
			slide_fx = ws
		EARTH:
			var scene := _earth_rock_scene()
			if scene != null:
				var slab := Fx.make_slab(scene, 1.5, 0.25)
				Fx.apply_earth_rock_color(slab)
				slab.rotation.y = randf() * TAU
				model.add_child(slab)
				ride_lift = 0.25
				slide_fx = slab
		FIRE:
			var jets := Fx.fire_jets()
			jets.position = Vector3(0, 0.05, 0)
			model.add_child(jets)
			slide_fx = jets


func _stop_glide() -> void:
	gliding = false
	skate_attack_t = 0.0
	ride_lift = 0.0
	if is_instance_valid(slide_fx):
		slide_fx.queue_free()
	slide_fx = null


func _earth_rock_scene() -> PackedScene:
	if Fx.rock_scenes.size() > 0:
		return Fx.rock_scenes[randi() % Fx.rock_scenes.size()]
	if element_scenes.size() > EARTH:
		return element_scenes[EARTH]
	return null


# ---------- Dodge / Air-Dash (Move + Mouse Thumb1 or Q): works on ground AND mid-air! ----------
func _dodge() -> void:
	if dead or down or guarding or _lifted() or dodge_cd > 0.0 or flip_busy or frozen > 0.0:
		return
	var input := Input.get_vector("left", "right", "forward", "back")
	var has_move := input.length() > 0.1
	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var dir := cam_basis * Vector3(input.x, 0.0, input.y) if has_move else _facing()
	dir.y = 0.0
	if dir.length() < 0.05:
		dir = _facing()
	dir = dir.normalized()

	var now_ms := Time.get_ticks_msec()
	if now_ms - last_dodge_ms > 2600:
		dodge_chain = 0
	dodge_chain += 1
	last_dodge_ms = now_ms

	_stop_glide()
	_cancel_combo()
	move_id += 1
	var roll_clip := _clip(["flyingDodge", "flip"])
	var use_twirl := (roll_clip == "flyingDodge")
	var ra: Animation = anim.get_animation(roll_clip) if roll_clip != "" else null
	var clip_spd := 1.45 if use_twirl else 1.4
	var skip_t := minf(0.24, ra.length * 0.18) if (use_twirl and ra != null) else 0.0
	var dur := clampf(((ra.length if ra != null else 0.5) - skip_t) / clip_spd, 0.35, 0.95)

	# Move + Q (e.g. W + Q): acrobatic moving somersault dash in your movement direction! Standing Q: nimble twirl in place.
	dodge_vec = (dir * dodge_speed) if has_move else Vector3.ZERO
	dodge_t = dur if use_twirl else dodge_duration
	inv = dodge_t + 0.12
	dodge_cd = dodge_cooldown
	if element == WATER:
		Fx.water_dodge_burst(get_parent(), global_position)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", element, global_position)
	flipping = false
	jumping = false
	busy = true
	model.rotation.y = atan2(dir.x, dir.z)

	if roll_clip != "" and ra != null:
		ra.loop_mode = Animation.LOOP_NONE
		anim.speed_scale = 1.0
		current_anim = roll_clip
		anim.play(roll_clip, 0.04, clip_spd)
		if skip_t > 0.0:
			anim.seek(skip_t, true)
	else:
		current_anim = ""
		busy = false


func _busy_for(t: float) -> void:
	move_id += 1
	var my := move_id
	busy = true
	await get_tree().create_timer(t).timeout
	if move_id == my and not dead:
		busy = false
		current_anim = ""


# ---------- Helpers ----------
func _set_element(i: int) -> void:
	if i < element_scenes.size():
		if gliding:
			_stop_glide()
		if _lifted() and i == EARTH:
			_end_lift()
		element = i
		if _lifted():
			_build_lift_fx()
		JapaneseTheme.style_fighter(self, element)
		_update_element_label()


func _update_element_label() -> void:
	element_label.text = ""
	for i in _hud_el_pills.size():
		var item: Dictionary = _hud_el_pills[i]
		var pst: StyleBoxFlat = item["style"]
		var lbl: Label = item["label"]
		var col: Color = item["color"]
		var active := (i == element)
		pst.bg_color = Color(col.r * 0.36, col.g * 0.36, col.b * 0.36, 0.94) if active else Color(0.06, 0.08, 0.13, 0.68)
		pst.border_color = Color(0.98, 0.84, 0.42, 0.95) if active else Color(1, 1, 1, 0.14)
		pst.set_border_width_all(2 if active else 1)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92) if active else Color(0.68, 0.72, 0.80))


func _chest_pos(side := 0.0) -> Vector3:
	var aim := _aim_direction()
	return global_position + Vector3(0, 1.5, 0) + aim * 0.9 + aim.cross(Vector3.UP) * 0.35 * side


func _foot_pos() -> Vector3:
	var p := foot.global_position if foot != null else _chest_pos()
	# Keep kick-launched blasts (especially large Fire wheels) safely above the floor so they never clip & die on spawn!
	p.y = maxf(p.y, global_position.y + 1.18)
	return p + _aim_direction() * 0.55


func _nearest_enemy() -> Node3D:
	return Teams.nearest_enemy(self)


func _shoot(aim: Vector3, origin: Vector3, dmg: float, size: float, variant := 0, extra := {}) -> void:
	if element >= element_scenes.size() or element_scenes[element] == null:
		return
	var homing_t: Node3D = lock_target if _lock_ok() else null
	Bend.spawn(self, element_scenes[element], element, aim, origin, floor_y, is_on_floor() and not _lifted(), dmg, size, variant, extra, homing_t)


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
	in_move = true
	flipping = false
	jumping = false
	current_anim = clip
	anim.speed_scale = 1.0
	var spd := maxf(speed_mult * 1.28, 0.25)
	anim.play(clip, 0.05, -spd if reverse else spd, reverse)
	anim.seek(s_pos, true)

	for e in events:
		var ev_t := clampf(float(e[0]), 0.0, clip_len)
		await _wait_until(clip, ev_t, my, reverse)
		if move_id != my or dead or not is_inside_tree() or anim.current_animation != clip:
			if move_id == my:
				in_move = false
			return false
		e[1].call()

	await _wait_until(clip, e_pos, my, reverse)
	if move_id != my or dead or not is_inside_tree():
		if move_id == my:
			in_move = false
		return false
	in_move = false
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


# ---------- Light attack (Left Click / J) ----------
func _light_steps() -> Array:
	var list := Bend.combo_for(element)
	if not _lifted():
		return list
	var out := []
	for s in list:
		if s["from"] == "hand":
			out.append(s)
	return out if not out.is_empty() else list


func _attack() -> void:
	if dead or down or guarding or flip_busy or landing_busy or frozen > 0.0 or element_scenes.is_empty():
		return
	if flipping:
		_air_shot()
		return
	# Already surfing on Shift: fire smoothly while staying on your elemental surf!
	if gliding:
		if light_cd <= 0.0:
			_surf_shot()
		return
	if busy or light_cd > 0.0:
		if in_combo:
			combo_buffered = true
		return
	# Moving / running + J: unleash FlyingLeg or RunningKick dynamically on the move!
	var moving := Input.get_vector("left", "right", "forward", "back").length() > 0.1
	if moving and is_on_floor() and not _lifted():
		var run_clips: Array = []
		if anim.has_animation("runningKick"):
			run_clips.append("runningKick")
		if anim.has_animation("flyingLeg"):
			run_clips.append("flyingLeg")
		if not run_clips.is_empty():
			_run_attack_kick(str(run_clips[randi() % run_clips.size()]))
			return
	if Time.get_ticks_msec() - last_step_end_ms > combo_reset * 1000.0:
		combo_index = randi() % maxi(_light_steps().size(), 1)
	_combo_step()


func _run_attack_kick(clip_name: String) -> void:
	var aim := _aim_direction()
	var aim_flat := Vector3(aim.x, 0.0, aim.z)
	aim_flat = aim_flat.normalized() if aim_flat.length() > 0.05 else _facing()
	step_variant = combo_index % Bend.VARIANTS[element].size()
	combo_index += 1
	var c_len := anim.get_animation(clip_name).length
	var skip_s := minf(0.20, c_len * 0.16)
	var rel_t := clampf(c_len * 0.50, skip_s + 0.08, c_len - 0.05)
	# Crisp forward lunge directly along the kick direction — no sideways sliding!
	dodge_vec = aim_flat * 7.5
	dodge_t = 0.24
	var step := {"clip": clip_name, "from": "foot", "dmg": 1.2, "size": 1.12, "pat": "single"}
	if element == FIRE:
		step["fire"] = {"kind": "spin", "pat": "single", "scale": 1.5, "speed": 25.0, "damage": 9.5, "knockback": 3.2}
	await _run_move(clip_name, skip_s, c_len, [[rel_t, _step_hit.bind(step, true)]], 1.42)
	last_step_end_ms = Time.get_ticks_msec()


func _surf_shot() -> void:
	var origin := hand.global_position if hand != null else _chest_pos()
	var aim := _smart_aim(origin)
	step_variant = combo_index % Bend.VARIANTS[element].size()
	combo_index += 1
	_shoot(aim, origin, 1.0, 1.0, step_variant)
	light_cd = maxf(light_cooldown, 0.24)


func _air_shot() -> void:
	if air_shot_cd > 0.0:
		return
	air_shot_cd = air_shot_delay
	var origin := hand.global_position
	_shoot(_smart_aim(origin), origin, 0.8, 1.0)


func _combo_step() -> void:
	var list := _light_steps()
	var step: Dictionary = list[combo_index % list.size()]
	step_variant = combo_index % Bend.VARIANTS[element].size()
	combo_index += 1
	in_combo = true

	var events := []
	var rel: Array = step["releases"]
	var clip_name: String = str(step["clip"])
	var use_frac: bool = bool(step.get("release_frac", false))
	var clip_len := anim.get_animation(clip_name).length if anim.has_animation(clip_name) else 1.0
	for i in rel.size():
		var rt: float = float(rel[i]) * clip_len if use_frac else float(rel[i])
		events.append([rt, _step_hit.bind(step, i == rel.size() - 1)])

	var finished: bool = await _run_move(clip_name, float(step["start"]), float(step["end"]), events, float(step.get("speed", 1.0)))
	if not finished:
		combo_buffered = false
		return
	in_combo = false
	last_step_end_ms = Time.get_ticks_msec()
	if combo_buffered and not dead and not down and not guarding and not gliding and frozen <= 0.0:
		combo_buffered = false
		light_cd = 0.0
		_combo_step()


func _try_punch_earth_wall() -> bool:
	# Aim at ANY individual pillar in ANY Earth Wall (yours OR your opponent's!) and punch JUST that rock straight at your target!
	var aim := _aim_direction()
	for w in get_tree().get_nodes_in_group("shields"):
		if not is_instance_valid(w) or not w.has_method("pick_and_pluck_pillar"):
			continue
		var res: Dictionary = w.call("pick_and_pluck_pillar", global_position, aim, 7.5)
		if not res.is_empty():
			var rock_pos: Vector3 = res["pos"]
			var shot_aim := _smart_aim(rock_pos)
			Fx.ring(get_parent(), rock_pos, Color(0.78, 0.76, 0.72, 0.8), 2.2, 0.24)
			_shoot(shot_aim, rock_pos, 1.0, 1.0, 0, {
				"kind": "wall_rock", "speed": 34.0, "damage": 18.0, "knockback": 4.8,
				"knockdown": true, "no_rise": true, "pass_walls": true, "scale": 1.05
			})
			add_shake(0.16)
			return true
	return false


func _step_hit(step: Dictionary, is_last: bool) -> void:
	if element == EARTH and _try_punch_earth_wall():
		if is_last:
			light_cd = 0.24
		return
	var origin := hand.global_position if step["from"] == "hand" else _foot_pos()
	var st := Bend.step_style(step, element)
	var pat: String = st["pat"]
	Bend.pattern(pat, _smart_aim(origin), origin, global_position + Vector3(0, 1.2, 0),
		float(step["dmg"]), float(step["size"]), step_variant, st["extra"], _shoot)
	if element == EARTH and pat == "ring":
		Fx.earth_spike_ring(get_parent(), Vector3(global_position.x, floor_y, global_position.z), 8, 3.0)
	elif element == FIRE and pat == "ring":
		Fx.fire_nova_ring(get_parent(), Vector3(global_position.x, floor_y, global_position.z), 4.4)
	if is_last:
		light_cd = 0.28 if element == EARTH else light_cooldown


func _cancel_combo() -> void:
	in_combo = false
	in_move = false
	combo_buffered = false
	combo_index = 0
	move_id += 1


# ---------- Heavy attack (Right Click / H) ----------
func _heavy() -> void:
	if dead or down or guarding or gliding or flip_busy or flipping or busy or landing_busy or frozen > 0.0 or heavy_cd > 0.0 or element_scenes.is_empty():
		return
	heavy_cd = heavy_cooldown
	light_cd = maxf(light_cd, 0.8)
	if element == EARTH and anim.has_animation("legSweep"):
		var ls_len := anim.get_animation("legSweep").length
		_run_move("legSweep", 0.0, ls_len, [[ls_len * 0.48, _heavy_hit]], 1.25)
		return
	if element == WATER:
		var wc := _clip(["water2", "water1", "waterBend"])
		if wc == "water2" or wc == "water1":
			var w_len := anim.get_animation(wc).length
			_run_move(wc, 0.0, w_len, [[w_len * 0.52, _heavy_hit]], 1.25)
			return
		elif wc == "waterBend":
			_water_move(_heavy_hit, 1.85, false)
			return
	var h: Dictionary = Bend.HEAVY
	_run_move(h["clip"], h["start"], h["end"], [[h["release"], _heavy_hit]])


func _heavy_hit() -> void:
	var origin := hand.global_position
	var aim := _smart_aim(origin)
	if element == WATER:
		# Pure ground Ice-Spike Trail (just like Earth's rock trail — NO flying airplane wave!)
		Fx.ice_wave_line(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 9, 2.45)
		add_shake(0.20)
		return
	if element == EARTH:
		# Earth Heavy (H - Leg Sweep): wide 3-lane rising ground rock rupture wave that launches & knocks down!
		Fx.earth_heavy_wave(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 1.0)
		add_shake(0.22)
		return
	_shoot(aim, origin, float(Bend.HEAVY["dmg"]), float(Bend.HEAVY["size"]), 0, Bend.HEAVY_STYLE[element])
	add_shake(0.18)


# ---------- Earth clips ----------
func _earth_cast_clip() -> Array:
	if anim.has_animation("earthBlock"):
		return ["earthBlock", Bend.EARTHBLOCK["start"], Bend.EARTHBLOCK["peak"], Bend.EARTHBLOCK["end"]]
	if anim.has_animation("uppercut"):
		return ["uppercut", uppercut_start, uppercut_peak, uppercut_end]
	return ["", 0.0, 0.0, 0.0]


# ---------- Water move ----------
func _water_move(action: Callable, speed_override := 0.0, show_aura := true) -> void:
	if not anim.has_animation("waterBend"):
		action.call()
		return
	if show_aura:
		_water_hands(true, true)
		Fx.ring(get_parent(), global_position + Vector3(0, 0.08, 0), Color(0.45, 0.84, 1.0, 0.55), 2.0, 0.35)
	var spd := speed_override if speed_override > 0.0 else float(Bend.WATERBEND.get("speed", 1.45))
	var ok: bool = await _run_move("waterBend", Bend.WATERBEND["start"], Bend.WATERBEND["gather"], [], spd)
	if not ok or dead or down or frozen > 0.0:
		_water_hands(false)
		return
	if anim.has_animation("attack"):
		await _run_move("attack", 0.6, 1.38, [[1.02, action]], 1.25)
	else:
		action.call()
	_water_hands(false)


func _water_hands(on: bool, with_orbit := true) -> void:
	for n in hand_fx:
		if is_instance_valid(n):
			n.queue_free()
	hand_fx.clear()
	if not on:
		return
	for h in [hand, hand_l]:
		if h != null:
			hand_fx.append(Fx.hand_water(h))
	if with_orbit:
		hand_fx.append(Fx.water_float(model))


# ---------- Defense (F) ----------
func _guard_start() -> void:
	if dead or down or _lifted() or flipping or frozen > 0.0:
		return
	_stop_glide()
	deflect_t = 0.28   # brief perfect-guard window to deflect incoming projectiles back!
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("shot", element, global_position)
	if element == EARTH:
		if wall_cd > 0.0 or defense_scenes.size() <= element or defense_scenes[element] == null:
			return
		wall_cd = wall_cooldown
		_cancel_combo()
		var c := _earth_cast_clip()
		if c[0] == "":
			_spawn_defense()
		else:
			_run_move(c[0], c[1], c[3], [[c[2], _spawn_defense]])
		return
	if element == WATER and anim.has_animation("waterBend"):
		if wall_cd > 0.0 or busy or defense_scenes.size() <= WATER or defense_scenes[WATER] == null:
			return
		wall_cd = wall_cooldown
		_cancel_combo()
		_water_move(_spawn_defense)
		return
	if guarding or busy or not is_on_floor():
		return
	guarding = true
	busy = true
	_cancel_combo()
	current_anim = "block"
	if anim.has_animation("block"):
		anim.play("block", 0.1)
	if wall_cd <= 0.0 and element < defense_scenes.size() and defense_scenes[element] != null:
		wall_cd = wall_cooldown
		_spawn_defense()


func _guard_end() -> void:
	if not guarding:
		return
	guarding = false
	busy = false
	current_anim = ""


func can_deflect() -> bool:
	return deflect_t > 0.0 and not dead and not down and frozen <= 0.0


func on_deflect(_proj: Node) -> void:
	deflect_t = 0.0
	wall_cd = maxf(0.0, wall_cd - 0.5)
	flow = minf(100.0, flow + 30.0)
	add_shake(0.22)
	_show_toast("DEFLECT!", Color(1.0, 0.96, 0.55))


func _flow_burst() -> void:
	if dead or down or frozen > 0.0 or flow < 100.0:
		return
	flow = 0.0
	special_cd = 0.0
	heavy_cd = 0.0
	wall_cd = 0.0
	dodge_cd = 0.0
	_show_toast("ELEMENTAL FLOW!", Color(1.0, 0.94, 0.48))
	add_shake(0.30)
	for el in 4:
		Fx.slash_arc(get_parent(), global_position + Vector3(0, 1.0 + el * 0.15, 0), model.rotation.y + el * PI * 0.5, el, 14.0, 2.2)
		Fx.ring(get_parent(), global_position + Vector3(0, 0.15, 0), Color(Fx.COLORS[el], 0.8), 5.5 + el * 0.8, 0.45)
	Fx.earth_spike_ring(get_parent(), Vector3(global_position.x, floor_y, global_position.z), 12, 4.2)
	Fx.explode(get_parent(), global_position + Vector3(0, 1.0, 0), 7.5, 32.0, element, self, true)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "round_gong", global_position, 0.0, 0.05)


func _spawn_defense() -> void:
	var w = defense_scenes[element].instantiate()
	var aim := _aim_direction()
	if "owner_node" in w:
		w.owner_node = self
	if "element" in w:
		w.element = element
	if w.has_method("set_lifetime"):
		w.set_lifetime(10.0)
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


# ---------- Special (K) ----------
func _special() -> void:
	if busy or dead or down or guarding or flipping or frozen > 0.0 or _lifted() or special_cd > 0.0 or element_scenes.is_empty():
		return
	_stop_glide()
	var aim := _aim_direction()
	model.rotation.y = atan2(aim.x, aim.z)

	match element:
		AIR:
			special_cd = 7.0
			if anim.has_animation("twoHands"):
				var th_len := anim.get_animation("twoHands").length
				_run_move("twoHands", 0.0, th_len, [[th_len * 0.52, _air_tornado]], 1.25)
			else:
				_run_move("cast2", cast_start, cast_end, [[volley_time, _air_tornado]])
		WATER:
			special_cd = 7.5
			var wmode := water_special_idx % 2
			water_special_idx += 1
			if wmode == 0:
				_water_ring_barrage()
			elif anim.has_animation("twoHands"):
				var th_len := anim.get_animation("twoHands").length
				_run_move("twoHands", 0.0, th_len, [[th_len * 0.52, _water_freeze]], 1.25)
			else:
				_water_move(_water_freeze)
		EARTH:
			special_cd = 7.5
			var emode := earth_special_idx % 2
			earth_special_idx += 1
			if emode == 0:
				_earth_rock_prison()
			else:
				_earth_stone_crush()
		FIRE:
			special_cd = 6.0
			var mode := fire_special_idx % 3
			fire_special_idx += 1
			if mode == 0:
				_cast_lightning()
			elif mode == 1:
				var events := []
				var n := 6
				for i in n:
					var t := stream_start + i * (stream_end - stream_start) / float(n - 1)
					var side := 1.0 if i % 2 == 0 else -1.0
					events.append([t, func(): _shoot(_aim_direction(), _chest_pos(side), 0.8, 1.0)])
				_run_move("cast2", cast_start, cast_end, events)
			else:
				_run_move("cast2", cast_start, cast_end, [[volley_time, _fire_rocket]])


func _metal_special() -> void:
	var target_pos := _target_point(32.0)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "earth2", global_position, 0.0, 0.12, 1.2)
	Fx.metal_barrage(get_parent(), global_position + Vector3(0.0, 1.5, 0.0), target_pos, self)
	add_shake(0.22)


func _fire_lightning_direct() -> void:
	if element != FIRE or busy or dead or down or guarding or flipping or frozen > 0.0 or _lifted() or special_cd > 0.0:
		return
	_stop_glide()
	special_cd = 6.5
	var aim := _aim_direction()
	model.rotation.y = atan2(aim.x, aim.z)
	_cast_lightning()


func _cast_lightning() -> void:
	_show_toast("LIGHTNING!", Color(0.45, 0.90, 1.0))
	if anim.has_animation("twoHands"):
		var th_len := anim.get_animation("twoHands").length
		var rel_t := th_len * 0.52
		Fx.lightning_charge(model, maxf(rel_t / 1.2, 0.5))
		_run_move("twoHands", 0.0, th_len, [[rel_t, _fire_lightning_strike]], 1.2)
	else:
		Fx.lightning_charge(model, maxf(volley_time - cast_start, 0.5))
		_run_move("cast2", cast_start, cast_end, [[volley_time, _fire_lightning_strike]], 1.15)


func _fire_lightning_strike() -> void:
	var origin := hand.global_position
	var end_pos: Vector3
	if _lock_ok() and global_position.distance_to(lock_target.global_position) <= 40.0:
		end_pos = lock_target.global_position + Vector3(0.0, 1.1, 0.0)
	else:
		end_pos = origin + _smart_aim(origin) * 32.0
	Fx.lightning_bolt(get_parent(), origin, end_pos, self, 34.0)
	# Follow up with 2 sky-strike storm bolts around the impact!
	var ground_pos := Vector3(end_pos.x, lock_target.global_position.y if _lock_ok() else floor_y, end_pos.z)
	for i in 2:
		var off := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
		_strike_later(ground_pos + off, 0.35 * float(i + 1))
	add_shake(0.28)


func _strike_later(pos: Vector3, wait: float) -> void:
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
	if dead or not is_inside_tree():
		return
	Fx.sky_strike(get_parent(), pos, self, 18.0)


func _air_tornado() -> void:
	var vis: Node3D = Fx.air_tornado(5.4)
	var aim := _aim_direction()
	var pos := global_position + aim * 5.0
	pos.y = floor_y
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "air", pos, 1.0, 0.06, 2.0)
	Zone.create(get_parent(), pos, self, AIR, {
		"duration": 3.5, "radius": 2.8, "height": 5.5, "tick_damage": 8.0,
		"pull": 4.5, "lift": 4.0, "move_dir": aim, "move_speed": 5.0, "knockdown_end": true}, vis)
	add_shake(0.12)


# Water Special 1 (K): Katara-style rotating Water Ring around your hands -> rapid Ice-Knife Barrage until the water runs out!
func _water_ring_barrage() -> void:
	if get_parent() == null or not is_inside_tree():
		return
	_show_toast("ICE KNIFE BARRAGE!", Color(0.45, 0.90, 1.0))
	move_id += 1
	var my := move_id
	busy = true
	in_move = true
	flipping = false
	jumping = false

	var clip := _clip(["waterIdle", "waterBend", "idle"])
	if clip != "":
		var a := anim.get_animation(clip)
		a.loop_mode = Animation.LOOP_LINEAR
		current_anim = clip
		anim.speed_scale = 1.0
		anim.play(clip, 0.08, 1.2)

	# Summon the thick swirling Katara-style ocean-blue Water Ring encircling the waterbender!
	var ring_vfx: Node3D = Fx.water_encircle_ring(model)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "water", global_position, 0.5, 0.05, 1.6)
	Fx.ring(get_parent(), global_position + Vector3(0.0, 0.1, 0.0), Color(0.18, 0.72, 1.0, 0.78), 3.4, 0.35)

	await get_tree().create_timer(0.32).timeout
	if dead or down or frozen > 0.0 or move_id != my:
		if is_instance_valid(ring_vfx):
			ring_vfx.queue_free()
		return

	# Fire 10 razor-sharp Ice Knives peeling off the rotating water ring, shrinking the ring until the water is gone!
	var shots := 10
	for i in shots:
		if dead or down or frozen > 0.0 or move_id != my or not is_inside_tree():
			break
		var aim_dir := _aim_direction()
		model.rotation.y = atan2(aim_dir.x, aim_dir.z)
		var ang := TAU * float(i) / float(shots)
		var spawn_pt := global_position + Vector3(cos(ang) * 0.95, 1.35 + sin(ang * 2.0) * 0.18, sin(ang) * 0.95)
		var shot_aim := _smart_aim(spawn_pt)
		var is_last := (i == shots - 1)
		Bend.spawn(self, element_scenes[WATER], WATER, shot_aim, spawn_pt, floor_y, false,
			1.45 if is_last else 0.9, 1.45 if is_last else 1.05, 1,
			{"kind": "ice", "speed": 44.0, "damage": 12.0 if is_last else 7.5, "knockdown": is_last}, _nearest_enemy())
		add_shake(0.06)

		# Shrink the rotating water ring as each ice knife consumes the water!
		if is_instance_valid(ring_vfx):
			var remain := maxf(1.0 - float(i + 1) / float(shots), 0.08)
			var tw := ring_vfx.create_tween()
			tw.tween_property(ring_vfx, "scale", Vector3.ONE * remain, 0.11)

		await get_tree().create_timer(0.14).timeout

	if is_instance_valid(ring_vfx):
		ring_vfx.queue_free()
	if move_id == my and not dead:
		in_move = false
		busy = false
		current_anim = ""


func _water_freeze() -> void:
	# Surging Flush of Water that flash-freezes into jagged Ice the instant it touches an enemy!
	var origin := hand.global_position if hand != null else _chest_pos()
	var aim := _smart_aim(origin)
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "water", origin, 0.8, 0.05, 1.4)
	Fx.ring(get_parent(), origin, Color(0.18, 0.76, 1.0, 0.8), 2.2, 0.26)
	_shoot(aim, origin, 1.0, 1.65, 0, {
		"kind": "whip", "speed": 34.0, "damage": 14.0, "knockback": 2.2,
		"homing": 2.6, "freeze_on_hit": 3.4, "no_rise": true
	})
	add_shake(0.16)


func _fire_rocket() -> void:
	var origin := hand.global_position
	_shoot(_smart_aim(origin), origin, 1.0, 2.0, 0,
		{"speed": 40.0, "damage": 24.0, "knockback": 4.0, "explode": 4.2, "knockdown": true})
	add_shake(0.18)


# Earth Special 1 (K): Neck-High Rock Prison! Traps enemy in solid stone up to their neck — kick/hit to SHATTER!
func _earth_rock_prison() -> void:
	var aim := _aim_direction()
	var target: Node3D = lock_target if _lock_ok() else _front_target(32.0, 0.55)
	if target == null:
		target = _nearest_enemy()
	var do_trap := func():
		if target != null and is_instance_valid(target) and not target.get("dead") and global_position.distance_to(target.global_position) <= 34.0:
			var tpos := target.global_position
			# Quick ground crack pulse racing from your stomp to the target
			var steps := 5
			for i in steps:
				var pt := global_position.lerp(tpos, float(i + 1) / float(steps))
				pt.y = tpos.y + 0.08
				Fx.ring(get_parent(), pt, Color(0.78, 0.76, 0.72, 0.65), 1.4, 0.22)
			if target.has_method("encase_in_rock"):
				target.call("encase_in_rock", 4.2)
			elif target.has_method("freeze"):
				target.call("freeze", 4.2)
			if has_node("/root/Audio"):
				get_node("/root/Audio").call("sfx", "earth2", tpos, 1.5, 0.05, 1.4)
			_show_toast("ROCK PRISON!", Color(0.86, 0.84, 0.76))
			add_shake(0.24)
		else:
			Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 1.0)
			add_shake(0.22)

	var ef_clip := _clip(["earthFreeze", "stomp"])
	if ef_clip != "":
		var s_len := anim.get_animation(ef_clip).length
		await _run_move(ef_clip, 0.0, s_len, [[s_len * 0.48, do_trap]], 1.25)
	else:
		do_trap.call()


# Earth Special 2 (K): Full Earth Trail -> rolling floor trail of sculpted rocks that pushes & knocks down enemies!
func _earth_stone_crush() -> void:
	var aim := _aim_direction()
	model.rotation.y = atan2(aim.x, aim.z)
	var et_clip := _clip(["earthTrail", "stomp"])
	if et_clip != "":
		var s_len := anim.get_animation(et_clip).length
		var impact_t := s_len * 0.48
		await _run_move(et_clip, 0.0, s_len, [[impact_t, func():
			Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 1.0)
			add_shake(0.24)
		]], 1.25)
	else:
		var c := _earth_cast_clip()
		if c[0] != "":
			await _run_move(c[0], c[1], c[3], [[c[2], func():
				Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 1.0)
				add_shake(0.24)
			]], 1.15)
		else:
			Fx.earth_stomp_trail(get_parent(), Vector3(global_position.x, floor_y, global_position.z), aim, self, 1.0)
			add_shake(0.24)


func _earth_monolith_volley(monolith_scene: PackedScene, base_pos: Vector3) -> void:
	if get_parent() == null or not is_inside_tree():
		return
	var monolith := Fx.make_rock(monolith_scene, 2.3, 1.45)
	var h: float = float(monolith.get_meta("h", 3.4))
	get_parent().add_child(monolith)
	monolith.global_position = Vector3(base_pos.x, base_pos.y - h, base_pos.z)
	monolith.rotation.y = atan2(_aim_direction().x, _aim_direction().z)

	# Rise dramatically out of the floor
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("sfx", "earth2", base_pos, 1.0, 0.06, 1.6)
	var tw := monolith.create_tween()
	tw.tween_property(monolith, "global_position:y", base_pos.y - 0.1, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.ring(get_parent(), Vector3(base_pos.x, base_pos.y + 0.08, base_pos.z), Color(Fx.COLORS[EARTH], 0.7), 3.0, 0.35)
	add_shake(0.18)

	await tw.finished
	if dead or not is_instance_valid(monolith):
		if is_instance_valid(monolith):
			monolith.queue_free()
		return

	# Rapid-fire 8 boulders out of the monolith, chipping/shrinking it down until it shatters!
	var shots := 8
	for i in shots:
		if dead or not is_instance_valid(monolith) or not is_inside_tree():
			break
		var remain := 1.0 - float(i + 1) / float(shots + 1)
		var spawn_pt := Vector3(base_pos.x, base_pos.y + maxf(h * remain * 0.65, 0.8), base_pos.z)
		var shot_aim := _smart_aim(spawn_pt)
		var is_last := (i == shots - 1)
		Bend.spawn(self, element_scenes[EARTH], EARTH, shot_aim, spawn_pt, floor_y, false,
			1.25 if is_last else 0.95, 1.35 if is_last else 0.95, i % 2,
			{"speed": 30.0, "knockdown": is_last}, _nearest_enemy())
		Fx.burst(get_parent(), spawn_pt, EARTH, is_last, 0, false)
		add_shake(0.08)

		# Shrink the monolith as pieces break off it
		var shrink_tw := monolith.create_tween()
		shrink_tw.tween_property(monolith, "scale", Vector3(maxf(remain, 0.25), maxf(remain, 0.2), maxf(remain, 0.25)), 0.14)
		await get_tree().create_timer(0.18).timeout

	# Final crumble & rock chunks
	if is_instance_valid(monolith):
		Fx.rock_chunks(get_parent(), Vector3(base_pos.x, base_pos.y + 0.8, base_pos.z), 3)
		monolith.queue_free()


func _cover_in_stone(center: Vector3) -> void:
	var scene := _earth_rock_scene()
	if scene == null or get_parent() == null:
		return
	var shell := Node3D.new()
	get_parent().add_child(shell)
	shell.global_position = Vector3(center.x, floor_y, center.z)

	var count := 4
	for i in count:
		var angle := TAU * float(i) / float(count)
		var slab := Fx.make_slab(scene, 1.4, 0.35)
		shell.add_child(slab)
		slab.position = Vector3(cos(angle) * 1.15, 0.0, sin(angle) * 1.15)
		slab.rotation.y = -angle + PI * 0.5
		slab.scale = Vector3(1.0, 0.1, 1.0)
		var tw := slab.create_tween()
		tw.tween_property(slab, "scale", Vector3(1.0, 4.5, 1.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	Fx.ring(get_parent(), Vector3(center.x, floor_y + 0.06, center.z), Color(Fx.COLORS[EARTH], 0.6), 2.4, 0.35)
	add_shake(0.14)
	get_tree().create_timer(1.3).timeout.connect(func():
		if is_instance_valid(shell):
			shell.queue_free()
	)


# Avatar-style Earth Special: erupts a massive Earth Pillar straight UP from the ground under the enemy!
func _drop_crushing_boulder(center: Vector3) -> void:
	var scene := _earth_rock_scene()
	if scene == null or get_parent() == null:
		return

	var pillar := Fx.make_rock(scene, 2.2, 2.4)
	var h: float = float(pillar.get_meta("h", 4.0))
	get_parent().add_child(pillar)
	var rise_start := Vector3(center.x, floor_y - h, center.z)
	var rise_end := Vector3(center.x, floor_y - 0.15, center.z)
	pillar.global_position = rise_start

	var tw := pillar.create_tween()
	tw.tween_property(pillar, "global_position", rise_end, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	if dead:
		if is_instance_valid(pillar):
			pillar.queue_free()
		return

	# Launch & shatter from below (Toph / Bumi rising pillar!)
	Fx.ring(get_parent(), Vector3(center.x, floor_y + 0.08, center.z), Color(Fx.COLORS[EARTH], 0.7), 3.4, 0.35)
	Fx.explode(get_parent(), Vector3(center.x, floor_y + 1.2, center.z), 3.8, 26.0, EARTH, self, true)
	add_shake(0.25)

	await get_tree().create_timer(0.65).timeout
	if is_instance_valid(pillar):
		var down_tw := pillar.create_tween()
		down_tw.tween_property(pillar, "global_position", rise_start, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		down_tw.tween_callback(pillar.queue_free)


# ---------- Freeze / Electric Shock ----------
func freeze(t: float, ice := true) -> void:
	if dead or inv > 0.0 or frozen > 0.0:
		return
	frozen = t
	guarding = false
	flipping = false
	jumping = false
	_stop_glide()
	_end_lift()
	_cancel_combo()
	_water_hands(false)
	busy = true
	anim.speed_scale = 0.0
	if ice:
		Fx.ice_block(self, t)
	else:
		Fx.shock_fx(self, model, t)


# ---------- Health and hit reactions ----------
func take_damage(amount: float, from_dir := Vector3.ZERO) -> void:
	if dead or inv > 0.0:
		return
	var he: int = get_meta("hit_element", -1)
	var light: bool = get_meta("hit_light", false)
	set_meta("hit_light", false)
	if guarding:
		amount *= 0.2
		from_dir *= 0.3
	else:
		_stop_glide()
	health = maxf(0.0, health - amount)
	print("PLAYER hit ", snappedf(amount, 0.1), " | hp ", snappedf(health, 0.1))
	add_shake(0.08 if guarding else 0.2)
	health_bar.value = health
	health_changed.emit(health)
	var flat := Vector3(from_dir.x, 0.0, from_dir.z)
	knock += flat * (1.5 if light else 4.5)
	Fx.flash(model, he, get_tree())
	flinch = 0.25 if light else 0.9
	if health <= 0.0:
		_die()
	elif frozen > 0.0:
		pass
	elif amount >= HEAVY_HIT and not guarding and not light:
		knock_down(from_dir)
	elif not guarding and not light and not down:
		busy = false
		hit_cd = 0.4
		_cancel_combo()
		flipping = false
		if is_on_floor() and not _lifted():
			velocity.y = maxf(velocity.y, 2.5)
		var c := _clip(["hit", "hit_reaction"])
		if c != "":
			current_anim = c
			anim.play(c, 0.04, 1.5)
		_busy_for(0.35)


func knock_down(dir := Vector3.ZERO) -> void:
	if dead or down or down_immune > 0.0 or inv > 0.0 or frozen > 0.0:
		return
	down = true
	guarding = false
	flipping = false
	jumping = false
	_stop_glide()
	_end_lift()
	_cancel_combo()
	_water_hands(false)
	busy = true
	move_id += 1
	var my := move_id

	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.01 else -_facing()
	knock += d * 14.0
	velocity.y = 8.0

	var fall_clip := _clip(["fall", "Fall"])
	if fall_clip != "":
		var fa := anim.get_animation(fall_clip)
		fa.loop_mode = Animation.LOOP_NONE
		anim.speed_scale = 1.0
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

	var rise_clip := _clip(["rise", "Rise"])
	if rise_clip != "":
		var ra := anim.get_animation(rise_clip)
		ra.loop_mode = Animation.LOOP_NONE
		anim.speed_scale = 1.0
		current_anim = rise_clip
		anim.stop()
		anim.play(rise_clip, 0.0, 1.0)
		await get_tree().create_timer(clampf(ra.length, 0.35, 1.25)).timeout
		if dead:
			return

	anim.stop()
	anim.speed_scale = 1.0
	down = false
	down_t = 0.0
	down_immune = 4.0
	busy = false
	current_anim = ""


func _land_thud() -> void:
	Fx.slam_crater(get_parent(), global_position)
	add_shake(0.24)


func _die() -> void:
	if dead:
		return
	print("PLAYER DIED | health=", snappedf(health, 0.1), " y=", snappedf(global_position.y, 0.1))
	dead = true
	down = false
	guarding = false
	flipping = false
	jumping = false
	landing_busy = false
	frozen = 0.0
	anim.speed_scale = 1.0
	busy = true
	move_id += 1
	_stop_glide()
	_end_lift()
	_water_hands(false)
	_cancel_combo()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	element_label.text = "You were defeated - press R to restart"
	var d_clip := _clip(["death", "Death", "die", "Die"])
	if d_clip != "":
		anim.get_animation(d_clip).loop_mode = Animation.LOOP_NONE
		current_anim = d_clip
		anim.stop()
		anim.play(d_clip, 0.0, 1.0)


# ---------- Animation ----------
func _air_time() -> float:
	var g := gravity * gravity_mult
	var h := maxf(0.0, global_position.y - floor_y)
	return (velocity.y + sqrt(velocity.y * velocity.y + 2.0 * g * h)) / g


func _clip_speed(anim_name: String, skip: float) -> float:
	if not anim.has_animation(anim_name):
		return 1.0
	var length := anim.get_animation(anim_name).length - skip
	return clampf(length / maxf(_air_time(), 0.1), 0.7, 2.5)


func _play(anim_name: String, blend := 0.12, start := 0.0, speed_scale := 1.0) -> void:
	if anim_name == "" or not anim.has_animation(anim_name):
		return
	if anim_name == current_anim and anim.is_playing():
		anim.speed_scale = 1.0
		return
	current_anim = anim_name
	anim.speed_scale = 1.0
	anim.play(anim_name, blend, speed_scale)
	if start > 0.0:
		anim.seek(start, true)


func _update_animation() -> void:
	if dead or down or busy or landing_busy or flip_busy or frozen > 0.0:
		return
	if gliding:
		var surf_clip := _clip(["surf", "block", "idle"])
		_play(surf_clip, 0.12, 0.0, 1.0)
		return
	if _lifted():
		var stance := _clip(["floating", "block", "idle"])
		_play(stance, 0.14, 0.0, 0.85)
		return

	if not is_on_floor():
		if not jumping and velocity.y < -1.2:
			var fall_c := _clip(["fall", "Fall", "jump", "Jump"])
			if fall_c != "" and fall_c != current_anim:
				anim.speed_scale = 1.0
				current_anim = fall_c
				anim.play(fall_c, 0.10, 1.15)
		return

	jumping = false
	var horizontal := Vector2(velocity.x, velocity.z).length()
	if horizontal > 0.45:
		var run_clip := _clip(["run", "walk"])
		var run_spd := clampf(horizontal / maxf(speed, 0.1), 1.0, 1.48)
		if run_clip != "" and (run_clip != current_anim or not anim.is_playing()):
			current_anim = run_clip
			anim.play(run_clip, 0.08, run_spd)
		elif run_clip == current_anim:
			anim.speed_scale = run_spd
	else:
		anim.speed_scale = 1.0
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
			_play(str(idles[_idle_idx % idles.size()]), 0.22, 0.0, 1.0)
		else:
			_play("idle", 0.14, 0.0, 1.0)


func _start_flip() -> void:
	if not anim.has_animation("flip"):
		return
	move_id += 1
	in_move = false
	flipping = true
	jumping = false
	busy = true
	current_anim = "flip"
	anim.speed_scale = 1.0
	anim.stop()
	anim.play("flip", 0.0, _clip_speed("flip", 0.0) * flip_speed_mult)


func _check_landing() -> void:
	var on := is_on_floor() and velocity.y <= 0.0
	if on and not was_floor:
		var drop := floor_y - global_position.y
		if flipping:
			flipping = false
			busy = false
		jumping = false
		if current_anim in ["jump", "Jump", "fall", "Fall"]:
			current_anim = ""
		var land_clip := _clip(["landing", "land"])
		if land_clip != "" and (drop >= land_min_drop or landed_from_lift) and not dead and not down and not busy and not guarding:
			landing_busy = true
			anim.speed_scale = 1.0
			current_anim = land_clip
			anim.play(land_clip, 0.06, 1.5)
			Fx.ring(get_parent(), global_position + Vector3(0, 0.08, 0), Color(Fx.COLORS[element], 0.45), 1.6, 0.25)
			var my := move_id
			get_tree().create_timer(0.24).timeout.connect(func():
				if landing_busy and move_id == my:
					landing_busy = false
					if current_anim == land_clip:
						current_anim = ""
			)
		landed_from_lift = false
	was_floor = on


func _setup_camera_rig() -> void:
	cam_yaw = deg_to_rad(cam_yaw_deg)
	cam_pitch = cam_pitch_deg
	pivot.top_level = true
	pivot.global_position = global_position + Vector3(0.0, 1.4, 0.0)
	pivot.rotation = Vector3(0.0, cam_yaw, 0.0)
	spring.rotation = Vector3(deg_to_rad(cam_pitch), 0.0, 0.0)
	spring.collision_mask = 1
	spring.add_excluded_object(get_rid())
	spring.spring_length = maxf(cam_min_dist, 6.5)
	if not GameState.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_anim_finished(anim_name: StringName) -> void:
	if dead:
		return
	if guarding or down or frozen > 0.0:
		return
	var n := String(anim_name)
	if n == "flip":
		flipping = false
		jumping = false
		busy = false
		current_anim = ""
	elif n in ["dodge", "flyingDodge", "Roll", "roll"]:
		dodge_t = 0.0
		busy = false
		current_anim = ""
	elif n in ["landing", "land"]:
		landing_busy = false
		current_anim = ""
	elif n in ["jump", "Jump"]:
		if is_on_floor():
			jumping = false
			current_anim = ""
	elif busy and not in_combo and not in_move:
		busy = false
		current_anim = ""
