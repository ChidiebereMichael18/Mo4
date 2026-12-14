extends Control

# Master of Four (Mo4) mobile touch controls: floating joystick (push outer rim to Surf!),
# drag-to-look camera, and 4 clean combat buttons (LIGHT, HEAVY, SPEC, SHIELD).
const STICK_RADIUS := 86.0
const DEAD_ZONE := 0.14
const SURF_ON_THRESH := 0.90
const SURF_OFF_THRESH := 0.76

var player = null
var enabled := false
var was_enabled := false
var touches := {}            # touch index -> {"kind", "start", "last", "t"}
var stick_index := -1
var stick_center := Vector2.ZERO
var stick_vec := Vector2.ZERO
var stick_raw_len := 0.0
var light_held := false
var stick_surfing := false
var surf_hold_t := 0.0
var repeat_t := 0.0


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func set_enabled(on: bool) -> void:
	enabled = on
	if not on and was_enabled:
		_release_all()
	was_enabled = on


func _exit_tree() -> void:
	_release_all()
	if is_instance_valid(player):
		player.set("touch_mode", false)


func _release_all() -> void:
	for i in touches.keys():
		var k: String = str(touches[i]["kind"])
		if k == "guard":
			_call("_guard_end")
		elif k == "surf":
			_call("_stop_glide")
	if stick_surfing:
		_call("_stop_glide")
	touches.clear()
	stick_index = -1
	stick_vec = Vector2.ZERO
	stick_raw_len = 0.0
	light_held = false
	stick_surfing = false
	surf_hold_t = 0.0
	_apply_move()


func _buttons() -> Dictionary:
	var s := _screen_size()
	var a := Vector2(s.x - 118.0, s.y - 118.0)
	# 4 clean core combat buttons (LIGHT, HEAVY, SHIELD, JUMP) + SPECIAL pops up ONLY when ready!
	var out := {
		"light":   {"pos": a,                        "r": 58.0, "label": "LIGHT",  "color": Color(0.80, 0.30, 0.12), "size": 17},
		"heavy":   {"pos": a + Vector2(-124, 16),    "r": 46.0, "label": "HEAVY",  "color": Color(0.64, 0.18, 0.18), "size": 14},
		"guard":   {"pos": a + Vector2(-94, -98),    "r": 45.0, "label": "SHIELD", "color": Color(0.14, 0.50, 0.64), "size": 13},
		"jump":    {"pos": a + Vector2(24, -124),    "r": 44.0, "label": "JUMP",   "color": Color(0.22, 0.52, 0.36), "size": 14},
		"pause":   {"pos": Vector2(s.x - 44.0, 44.0),"r": 24.0, "label": "II",     "color": Color(0.16, 0.18, 0.24), "size": 16},
	}
	# SPECIAL pops up glowing ONLY when off cooldown, and disappears cleanly while cooling down!
	if is_instance_valid(player) and float(player.get("special_cd")) <= 0.05:
		out["special"] = {"pos": a + Vector2(-196, -64), "r": 44.0, "label": "SPEC!", "color": Color(0.32, 0.42, 0.92), "size": 14}
	# 4 quick-tap Element Switcher pills along top-right
	var el_names := ["AIR", "WTR", "ERT", "FIR"]
	var el_cols := [Color(0.34, 0.62, 0.86), Color(0.10, 0.48, 0.88), Color(0.56, 0.42, 0.20), Color(0.84, 0.26, 0.12)]
	for ei in 4:
		out["el_%d" % ei] = {
			"pos": Vector2(s.x - 292.0 + float(ei) * 58.0, 44.0),
			"r": 23.0, "label": el_names[ei], "color": el_cols[ei], "size": 11
		}
	return out


func _button_at(p: Vector2) -> String:
	var b := _buttons()
	for k in b.keys():
		if p.distance_to(b[k]["pos"]) <= float(b[k]["r"]) * 1.15:
			return str(k)
	return ""


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()


func _down(i: int, p: Vector2) -> void:
	var s := _screen_size()
	var b := _button_at(p)
	if b != "":
		touches[i] = {"kind": b, "start": p, "last": p, "t": Time.get_ticks_msec()}
		_press(b)
		return
	if p.x < s.x * 0.45 and stick_index == -1:
		stick_index = i
		stick_center = Vector2(clampf(p.x, STICK_RADIUS + 14.0, s.x * 0.45), clampf(p.y, STICK_RADIUS + 14.0, s.y - STICK_RADIUS - 14.0))
		stick_vec = Vector2.ZERO
		touches[i] = {"kind": "stick", "start": p, "last": p, "t": Time.get_ticks_msec()}
		return
	touches[i] = {"kind": "look", "start": p, "last": p, "t": Time.get_ticks_msec()}


func _drag(i: int, p: Vector2) -> void:
	if not touches.has(i):
		return
	var t: Dictionary = touches[i]
	var prev: Vector2 = t["last"]
	t["last"] = p
	if t["kind"] == "stick":
		var raw := (p - stick_center) / STICK_RADIUS
		stick_raw_len = raw.length()
		stick_vec = raw.normalized() if stick_raw_len > 1.0 else raw
		_apply_move()
	elif t["kind"] == "look" and is_instance_valid(player):
		var delta_p := p - prev
		var yaw: float = float(player.get("cam_yaw")) - delta_p.x * 0.0055
		var pitch: float = clampf(float(player.get("cam_pitch")) - delta_p.y * 0.22, -48.0, 22.0)
		player.set("cam_yaw", yaw)
		player.set("cam_pitch", pitch)
		var piv = player.get("pivot")
		var spr = player.get("spring")
		if piv != null:
			piv.rotation = Vector3(0.0, yaw, 0.0)
		if spr != null:
			spr.rotation = Vector3(deg_to_rad(pitch), 0.0, 0.0)


func _up(i: int) -> void:
	if not touches.has(i):
		return
	var kind: String = str(touches[i]["kind"])
	if kind == "stick":
		# Quick flick of the movement joystick triggers an acrobatic Dodge / Somersault!
		var held_ms := Time.get_ticks_msec() - int(touches[i]["t"])
		if held_ms < 200 and stick_raw_len >= 0.62 and not stick_surfing:
			_call("_dodge")
		stick_index = -1
		stick_vec = Vector2.ZERO
		stick_raw_len = 0.0
		surf_hold_t = 0.0
		if stick_surfing:
			stick_surfing = false
			_call("_stop_glide")
		_apply_move()
	elif kind == "guard":
		_call("_guard_end")
	elif kind == "light":
		light_held = false
	touches.erase(i)


func _press(b: String) -> void:
	if b.begins_with("el_"):
		var ei := int(b.trim_prefix("el_"))
		if is_instance_valid(player) and player.has_method("_set_element"):
			player.call("_set_element", ei)
		return
	match b:
		"light":
			light_held = true
			repeat_t = 0.25
			_call("_attack")
		"heavy":
			_call("_heavy")
		"special":
			_call("_special")
		"guard":
			_call("_guard_start")
		"jump":
			_jump()
		"pause":
			MatchManager._toggle_pause()


func _call(method: String) -> void:
	if is_instance_valid(player) and player.has_method(method):
		player.call(method)


func _jump() -> void:
	Input.action_press("jump")
	await get_tree().create_timer(0.08).timeout
	Input.action_release("jump")


func _apply_move() -> void:
	var v := stick_vec
	if v.length() < DEAD_ZONE:
		v = Vector2.ZERO
	_set_action("right", maxf(v.x, 0.0))
	_set_action("left", maxf(-v.x, 0.0))
	_set_action("back", maxf(v.y, 0.0))
	_set_action("forward", maxf(-v.y, 0.0))


func _set_action(act: String, strength: float) -> void:
	if strength > 0.01:
		Input.action_press(act, strength)
	else:
		Input.action_release(act)


func _process(delta: float) -> void:
	if not enabled:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player != null:
			player.set("touch_mode", true)
	if light_held:
		repeat_t -= delta
		if repeat_t <= 0.0:
			repeat_t = 0.14
			_call("_attack")
	# Pushing the movement joystick all the way to the outer rim automatically triggers elemental Surf!
	if stick_index != -1 and stick_raw_len >= SURF_ON_THRESH:
		surf_hold_t += delta
		if not stick_surfing and surf_hold_t >= 0.16:
			stick_surfing = true
			_call("_start_glide")
	else:
		surf_hold_t = 0.0
		if stick_surfing and (stick_index == -1 or stick_raw_len < SURF_OFF_THRESH):
			stick_surfing = false
			_call("_stop_glide")
	queue_redraw()


func _cooldown(k: String) -> float:
	if not is_instance_valid(player):
		return 0.0
	match k:
		"light":
			return clampf(float(player.get("light_cd")) / maxf(float(player.get("light_cooldown")), 0.01), 0.0, 1.0)
		"heavy":
			return clampf(float(player.get("heavy_cd")) / maxf(float(player.get("heavy_cooldown")), 0.01), 0.0, 1.0)
		"special":
			return clampf(float(player.get("special_cd")) / 8.0, 0.0, 1.0)
		"guard":
			return clampf(float(player.get("wall_cd")) / maxf(float(player.get("wall_cooldown")), 0.01), 0.0, 1.0)
		"dodge":
			return clampf(float(player.get("dodge_cd")) / maxf(float(player.get("dodge_cooldown")), 0.01), 0.0, 1.0)
	return 0.0


func _is_down(k: String) -> bool:
	for i in touches.keys():
		if touches[i]["kind"] == k:
			return true
	return false


func _text(t: String, center: Vector2, size: int, col := Color(1, 1, 1, 0.96)) -> void:
	var f: Font = ThemeDB.fallback_font
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(center.x - w * 0.5, center.y + size * 0.35)
	draw_string(f, pos + Vector2(1.5, 1.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, col.a * 0.85))
	draw_string(f, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	if not enabled:
		return
	var s := _screen_size()
	var active := stick_index != -1
	var center := stick_center if active else Vector2(148.0, s.y - 148.0)
	draw_circle(center, STICK_RADIUS, Color(0.06, 0.08, 0.13, 0.58 if active else 0.34))
	var rim_col := Color(0.32, 0.88, 1.0, 0.96) if stick_surfing else Color(0.95, 0.78, 0.36, 0.75 if active else 0.36)
	draw_arc(center, STICK_RADIUS, 0.0, TAU, 48, rim_col, 4.5 if stick_surfing else 3.0)
	var knob_col := Color(0.45, 0.94, 1.0, 0.92) if stick_surfing else Color(0.95, 0.82, 0.42, 0.78 if active else 0.36)
	draw_circle(center + stick_vec * STICK_RADIUS, 32.0, knob_col)
	if stick_surfing:
		_text("SURF", center + Vector2(0.0, -STICK_RADIUS - 16.0), 13, Color(0.45, 0.94, 1.0, 0.96))

	var cur_el := int(player.get("element")) if is_instance_valid(player) else -1
	var b := _buttons()
	for k in b.keys():
		var key_s: String = str(k)
		var d: Dictionary = b[key_s]
		var col: Color = d["color"]
		var pos: Vector2 = d["pos"]
		var r: float = float(d["r"])
		var is_el_active := (key_s == "el_%d" % cur_el)
		draw_circle(pos, r, Color(0.06, 0.08, 0.13, 0.82))
		draw_circle(pos, r - 3.0, Color(col.r, col.g, col.b, 0.88 if (_is_down(key_s) or is_el_active) else 0.46))
		var rim := Color(1.0, 0.86, 0.36, 0.98) if (_is_down(key_s) or is_el_active) else Color(0.95, 0.78, 0.36, 0.55)
		draw_arc(pos, r, 0.0, TAU, 40, rim, 3.0 if is_el_active else 2.2)
		var cd := _cooldown(key_s)
		if cd > 0.0:
			draw_circle(pos, r, Color(0, 0, 0, 0.52))
			draw_arc(pos, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * cd, 40, Color(1.0, 0.90, 0.45, 0.95), 5.0)
		_text(str(d["label"]), pos, int(d["size"]))
