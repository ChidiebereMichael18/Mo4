class_name Bend
extends RefCounted

# Element numbers: 0 air, 1 water, 2 earth, 3 fire, 4 metal
const AIR := 0
const WATER := 1
const EARTH := 2
const FIRE := 3
const RANGE := 45.0   # every shot travels about this far, whatever the element

# Timing of your extra clips (seconds). Tune with the clip lengths printed in the Output panel.
const EARTHBLOCK := {"start": 0.0, "peak": 0.55, "end": 1.5}
# waterBend: fluid hand sweep runs from "start" to "gather", then a snappy push sends the water out
const WATERBEND := {"start": 0.45, "gather": 1.95, "speed": 1.45}

# LIGHT attacks (J or left click): small shots.
#  pat   = shape: single, double, fan3, fan4, ring
#  speed = playback speed multiplier for that element's bending rhythm
#  fire  = how FIRE does this step differently (the kicks throw a spinning fire wheel)
const COMBO := [
	{"clip": "attack",   "start": 0.60, "end": 1.45, "releases": [1.05],       "from": "hand", "dmg": 1.0, "size": 1.0, "pat": "single", "speed": 1.05},
	{"clip": "kick",     "start": 0.40, "end": 1.25, "releases": [0.80],       "from": "foot", "dmg": 1.2, "size": 1.1, "pat": "double", "speed": 1.05,
		"fire": {"kind": "spin", "pat": "single", "scale": 1.5, "speed": 22.0, "damage": 9.0, "knockback": 3.0}},
	{"clip": "uppercut", "start": 0.0,  "end": 0.5,  "releases": [0.30],       "from": "hand", "dmg": 1.1, "size": 1.0, "pat": "single", "speed": 1.05},
	{"clip": "attack",   "start": 0.60, "end": 2.25, "releases": [1.05, 1.80], "from": "hand", "dmg": 1.0, "size": 1.0, "pat": "single", "speed": 1.05},
	{"clip": "kick",     "start": 1.20, "end": 0.20, "releases": [0.80],       "from": "foot", "dmg": 1.3, "size": 1.1, "pat": "ring",   "speed": 1.05,
		"fire": {"kind": "spin", "pat": "single", "scale": 1.9, "speed": 20.0, "damage": 10.0, "knockback": 3.5}},
	{"clip": "uppercut", "start": 0.5,  "end": 1.0,  "releases": [0.80],       "from": "hand", "dmg": 1.2, "size": 1.1, "pat": "fan3",   "speed": 1.05},
]

# Element-specific light combos so each bending style feels distinct
const ELEMENT_COMBOS := [
	# AIR: fast, agile — straight punch, flowing sweep (water2), roundhouseKick, original kick, uppercut & flyingKick!
	[
		{"clip": "punch2",         "start": 0.0,  "end": 99.0, "releases": [0.50], "release_frac": true, "from": "hand", "dmg": 1.0, "size": 1.0, "pat": "single", "speed": 1.20},
		{"clip": "roundhouseKick", "start": 0.0,  "end": 99.0, "releases": [0.48], "release_frac": true, "from": "foot", "dmg": 1.2, "size": 1.12,"pat": "double", "speed": 1.25},
		{"clip": "water2",         "start": 0.0,  "end": 99.0, "releases": [0.52], "release_frac": true, "from": "hand", "dmg": 1.1, "size": 1.05,"pat": "fan3",   "speed": 1.28},
		{"clip": "kick",           "start": 0.40, "end": 1.22, "releases": [0.78],                       "from": "foot", "dmg": 1.15,"size": 1.1, "pat": "single", "speed": 1.22},
		{"clip": "uppercut",       "start": 0.0,  "end": 0.52, "releases": [0.30],                       "from": "hand", "dmg": 1.1, "size": 1.05,"pat": "single", "speed": 1.20},
		{"clip": "flyingKick",     "start": 0.85, "end": 99.0, "releases": [0.64], "release_frac": true, "from": "foot", "dmg": 1.35,"size": 1.2, "pat": "ring",   "speed": 1.42},
	],
	# WATER: fluid arm-styled waterbending (water1 -> water2 -> punch2) — clean Water Stream & Ice Knife rhythm!
	[
		{"clip": "water1", "start": 0.0, "end": 99.0, "releases": [0.50], "release_frac": true, "from": "hand", "dmg": 1.05, "size": 1.0, "pat": "single", "speed": 1.25},
		{"clip": "water2", "start": 0.0, "end": 99.0, "releases": [0.52], "release_frac": true, "from": "hand", "dmg": 1.15, "size": 1.05,"pat": "single", "speed": 1.25},
		{"clip": "punch2", "start": 0.0, "end": 99.0, "releases": [0.50], "release_frac": true, "from": "hand", "dmg": 1.20, "size": 1.05,"pat": "double", "speed": 1.22},
	],
	# EARTH: deliberate, weighty Avatar-style strikes (single slabs & pillars ripped out of the ground — NEVER spammy!)
	[
		{"clip": "punch2",         "start": 0.0,  "end": 99.0, "releases": [0.50], "release_frac": true, "from": "hand", "dmg": 1.35,"size": 1.12,"pat": "single", "speed": 1.05},
		{"clip": "uppercut",       "start": 0.0,  "end": 0.55, "releases": [0.32],                       "from": "hand", "dmg": 1.45,"size": 1.18,"pat": "single", "speed": 1.00},
		{"clip": "roundhouseKick", "start": 0.0,  "end": 99.0, "releases": [0.48], "release_frac": true, "from": "foot", "dmg": 1.45,"size": 1.20,"pat": "single", "speed": 1.10},
		{"clip": "kick",           "start": 0.40, "end": 1.25, "releases": [0.80],                       "from": "foot", "dmg": 1.40,"size": 1.18,"pat": "single", "speed": 1.05},
		{"clip": "flyingKick",     "start": 0.85, "end": 99.0, "releases": [0.64], "release_frac": true, "from": "foot", "dmg": 1.60,"size": 1.28,"pat": "single", "speed": 1.25},
	],
	# FIRE: full martial arts mix — punch2, roundhouseKick, water2 sweep, original kick, uppercut & flyingKick!
	[
		{"clip": "punch2",         "start": 0.0,  "end": 99.0, "releases": [0.50], "release_frac": true, "from": "hand", "dmg": 1.05,"size": 1.0, "pat": "single", "speed": 1.18},
		{"clip": "roundhouseKick", "start": 0.0,  "end": 99.0, "releases": [0.48], "release_frac": true, "from": "foot", "dmg": 1.25,"size": 1.1, "pat": "double", "speed": 1.25,
			"fire": {"kind": "spin", "pat": "single", "scale": 1.45, "speed": 25.0, "damage": 9.5, "knockback": 3.0}},
		{"clip": "water2",         "start": 0.0,  "end": 99.0, "releases": [0.52], "release_frac": true, "from": "hand", "dmg": 1.1, "size": 1.05,"pat": "double", "speed": 1.25},
		{"clip": "kick",           "start": 0.40, "end": 1.22, "releases": [0.78],                       "from": "foot", "dmg": 1.2, "size": 1.08,"pat": "single", "speed": 1.22,
			"fire": {"kind": "spin", "pat": "single", "scale": 1.5, "speed": 24.0, "damage": 9.5, "knockback": 3.2}},
		{"clip": "uppercut",       "start": 0.0,  "end": 0.54, "releases": [0.30],                       "from": "hand", "dmg": 1.15,"size": 1.05,"pat": "fan3",   "speed": 1.16},
		{"clip": "flyingKick",     "start": 0.85, "end": 99.0, "releases": [0.64], "release_frac": true, "from": "foot", "dmg": 1.35,"size": 1.15,"pat": "ring",   "speed": 1.42,
			"fire": {"kind": "spin", "pat": "single", "scale": 1.8, "speed": 22.0, "damage": 10.5, "knockback": 3.6}},
	],
]


static func combo_for(element: int) -> Array:
	if element >= 0 and element < ELEMENT_COMBOS.size():
		return ELEMENT_COMBOS[element]
	return COMBO

# HEAVY attack (H or right click): the power-punch clip, then one big shot of your element
const HEAVY := {"clip": "attack", "start": 2.50, "end": 3.00, "release": 2.75, "dmg": 1.0, "size": 1.0}
const HEAVY_STYLE := [
	{"speed": 32.0, "damage": 12.0, "knockback": 9.0, "scale": 1.85, "knockdown": true},                         # air (heavy horizontal tornado)
	{"kind": "wave", "speed": 22.0, "damage": 18.0, "knockback": 8.5, "scale": 2.25, "knockdown": true},         # water (massive heavy tidal push + ice floor trail)
	{"speed": 15.0, "damage": 16.0, "knockback": 5.0, "scale": 2.1, "knockdown": true},                          # earth
	{"speed": 20.0, "damage": 14.0, "knockback": 5.0, "scale": 2.3, "knockdown": true, "explode": 3.5},          # fire
]

# Base stats per element: air, water, earth, fire
const STATS := [
	{"speed": 35.0, "damage": 5.0,  "knockback": 5.0, "arc": 0.0, "homing": 0.0, "pierce": true},
	{"speed": 24.0, "damage": 6.5,  "knockback": 3.0, "arc": 0.0, "homing": 3.5, "pierce": false},
	{"speed": 20.0, "damage": 8.0,  "knockback": 2.5, "arc": 0.5, "homing": 0.0, "pierce": false},
	{"speed": 26.0, "damage": 8.0,  "knockback": 1.5, "arc": 0.0, "homing": 0.0, "pierce": false},
]

# The styles of J for each element. They cycle on every step of the combo.
const VARIANTS := [
	[{}],   # air
	[   # water: sleek normal-sized water stream -> razor-sharp ice knife!
		{"kind": "whip", "speed": 30.0, "damage": 7.5, "knockback": 2.4, "homing": 2.0},
		{"kind": "ice",  "speed": 40.0, "damage": 8.5, "knockback": 2.0, "homing": 0.0},
	],
	[   # earth: compact faceted stone chunk -> angular rock spike (ONE clean rock style!)
		{"kind": "slab",   "scale": 0.92, "speed": 30.0, "damage": 11.0, "knockback": 3.4},
		{"kind": "pillar", "scale": 0.96, "speed": 28.0, "damage": 13.0, "knockback": 4.2},
	],
	[   # fire: red fire, blue fire, a round fireball
		{},
		{"kind": "blue", "speed": 34.0, "damage": 10.0, "knockback": 2.0},
		{"scale": 1.6, "speed": 22.0, "damage": 10.0, "knockback": 2.5},
	],
]


# The shape and style of a light step for this element (fire throws a spinning wheel on kicks)
static func step_style(step: Dictionary, element: int) -> Dictionary:
	var pat: String = step.get("pat", "single")
	var extra := {}
	if element == FIRE and step.has("fire"):
		extra = step["fire"].duplicate()
		pat = extra.get("pat", pat)
	return {"pat": pat, "extra": extra}


# Creates one projectile and adds it to the scene
static func spawn(shooter: Node3D, scene: PackedScene, element: int, aim: Vector3, start: Vector3, floor_y: float, on_floor: bool, dmg: float, size: float, variant: int, extra: Dictionary, target: Node3D) -> Node3D:
	if scene == null:
		return null
	var p = scene.instantiate()
	var s: Dictionary = STATS[element].duplicate()
	s.merge(VARIANTS[element][variant % VARIANTS[element].size()], true)
	s.merge(extra, true)
	var spd: float = s["speed"]
	var kind: String = s.get("kind", "")

	# Everything is set BEFORE add_child, because the projectile reads lifetime in _ready()
	p.element = element
	p.variant = 1 if (kind == "ice" or kind == "blue") else 0
	p.speed = spd
	p.damage = dmg * float(s["damage"])
	p.knockback = s["knockback"]
	p.arc = s["arc"]
	p.homing = s["homing"]
	p.pierce = s["pierce"]
	p.lifetime = float(s.get("range", RANGE)) / spd
	p.knockdown = s.get("knockdown", false)
	p.explode_radius = s.get("explode", 0.0)
	p.pass_walls = bool(s.get("pass_walls", false))
	if "freeze_on_hit" in p:
		p.freeze_on_hit = float(s.get("freeze_on_hit", 0.0))
	p.direction = aim
	p.shooter = shooter
	p.target = target

	match kind:
		"blue":
			Fx.recolor_fire(p, Color(0.3, 0.55, 1.0), Color(0.75, 0.92, 1.0))
		"spin":
			Fx.fire_wheel(p)
		"whip":
			Fx.to_water_vfx(p, "whip")
		"slash":
			Fx.to_water_vfx(p, "slash")
		"wave":
			Fx.to_water_vfx(p, "wave")
		"ice":
			p.set_meta("is_ice", true)
			Fx.to_water_vfx(p, "ice")
	if element == AIR:
		Fx.to_air_vfx(p)
	elif element == WATER and kind == "":
		Fx.to_water_vfx(p, "whip")
	elif element == EARTH:
		var spin := p.get_node_or_null("Spin")
		if spin != null:
			for c in spin.get_children():
				c.queue_free()
			var slab_kind := "heavy" if (p.knockdown or kind == "wall_rock") else kind
			var slab := Fx.make_earth_slab(slab_kind)
			spin.add_child(slab)

	# Earth tears dramatically UP out of the ground in front of your stance (skipped when punching a rock straight out of your Earth Wall!)
	var skip_rise := bool(s.get("no_rise", false))
	if element == EARTH and on_floor and not skip_rise:
		var flat := Vector3(aim.x, 0.0, aim.z).normalized()
		p.rise_time = 0.28
		p.rise_height = 1.45
		start = Vector3(shooter.global_position.x, floor_y, shooter.global_position.z) + flat * 1.85
		Fx.ring(shooter.get_parent(), start + Vector3(0.0, 0.06, 0.0), Color(0.58, 0.48, 0.34, 0.72), 1.6, 0.26)
	elif element == WATER and on_floor and not skip_rise:
		var flat := Vector3(aim.x, 0.0, aim.z).normalized()
		p.rise_time = 0.16
		p.rise_height = maxf(start.y - floor_y, 0.8)
		start = Vector3(start.x, floor_y, start.z) + flat * 1.0

	shooter.get_parent().add_child(p)
	p.global_position = start
	if aim.length() > 0.01:
		p.look_at(p.global_position + aim, Vector3.UP)
	var mult := size * float(s.get("scale", 1.0))
	if element == EARTH:
		p.scale *= mult   # preserve the organic rock shape variation from _ready()
	else:
		p.scale = Vector3.ONE * mult
	if shooter.has_node("/root/Audio"):
		if kind == "ice":
			shooter.get_node("/root/Audio").call("sfx", "iceFreeze", start, -1.0, 0.08, 1.0)
		else:
			shooter.get_node("/root/Audio").call("shot", element, start)
	return p


# Fires the shape of an attack. `shoot` is a function(aim, origin, dmg, size, variant, extra).
static func pattern(pat: String, aim: Vector3, origin: Vector3, center: Vector3, dmg: float, size: float, variant: int, extra: Dictionary, shoot: Callable) -> void:
	match pat:
		"double":
			var side := aim.cross(Vector3.UP).normalized() * 0.45
			shoot.call(aim, origin + side, dmg * 0.7, size * 0.85, variant, extra)
			shoot.call(aim, origin - side, dmg * 0.7, size * 0.85, variant, extra)
		"fan3":
			for a in [-0.32, 0.0, 0.32]:
				shoot.call(aim.rotated(Vector3.UP, a), origin, dmg * 0.6, size * 0.85, variant, extra)
		"fan4":
			for a in [-0.48, -0.16, 0.16, 0.48]:
				shoot.call(aim.rotated(Vector3.UP, a), origin, dmg * 0.5, size * 0.8, variant, extra)
		"ring":
			var ex := extra.duplicate()
			ex["range"] = 13.0
			ex["speed"] = 20.0
			for i in 8:
				var a := TAU * float(i) / 8.0
				var d := Vector3(sin(a), 0.0, cos(a))
				shoot.call(d, center + d * 0.9, dmg * 0.6, size * 0.8, variant, ex)
		_:
			shoot.call(aim, origin, dmg, size, variant, extra)
