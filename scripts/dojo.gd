extends Node3D

# Master of Four (Mo4) — Solo Training Dojo (Enclosed Traditional Wooden Hall, NO Enemies)
# Practice all 4 elements, combos, Earth Wall rock punches, Water Flush freeze, Surfing, and Specials freely!

const PLAYER_SCENE := "res://scenes/player.tscn"

var player: Node3D = null
var ui_layer: CanvasLayer
var pause_panel: Control
var touch: Control = null


func _ready() -> void:
	DojoHall.build(self)
	_spawn_player()
	_build_ui()
	if has_node("/root/Audio"):
		get_node("/root/Audio").call("music", "battle_theme")


func _spawn_player() -> void:
	var ps: PackedScene = load(PLAYER_SCENE)
	if ps == null:
		return
	player = ps.instantiate() as Node3D
	player.position = Vector3(0.0, 0.2, 8.0)
	add_child(player)
	if player.has_method("_set_element"):
		player.call("_set_element", GameState.player_element)
	player.set_meta("team", 0)
	var m := player.get_node_or_null("Model")
	if m is Node3D:
		(m as Node3D).rotation.y = PI


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 60
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)

	var top := UiKit.label("TRAINING DOJO   |   [1-4] Switch Element   ·   [C] Reset Cooldowns & Max Flow   ·   [ESC] Pause", 15, Color(1.0, 0.92, 0.68))
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 300
	top.offset_right = -24
	top.offset_top = 12
	top.offset_bottom = 38
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(top)

	if GameState.touch_enabled():
		var t_script = load("res://scripts/touch_controls.gd")
		if t_script != null:
			touch = t_script.new()
			touch.set_anchors_preset(Control.PRESET_FULL_RECT)
			touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
			touch.process_mode = Node.PROCESS_MODE_ALWAYS
			ui_layer.add_child(touch)

	# Pause Overlay
	var pdim := ColorRect.new()
	pdim.color = Color(0, 0, 0, 0.72)
	pdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pdim.visible = false
	ui_layer.add_child(pdim)
	pause_panel = pdim
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pdim.add_child(pc)
	var pbox := VBoxContainer.new()
	pbox.add_theme_constant_override("separation", 14)
	pc.add_child(pbox)
	pbox.add_child(UiKit.label("TRAINING DOJO", 48, Color(1.0, 0.84, 0.36)))
	pbox.add_child(UiKit.button("Resume Practice", _toggle_pause))
	pbox.add_child(UiKit.button("Reset Cooldowns & Flow (C)", _reset_practice))
	pbox.add_child(UiKit.button("Return to Hub", _go_menu))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
	elif event is InputEventKey and event.pressed and not event.echo and not get_tree().paused:
		if event.physical_keycode == KEY_C:
			_reset_practice()


func _process(_delta: float) -> void:
	if touch != null and is_instance_valid(touch):
		var on := GameState.touch_enabled() and not get_tree().paused
		touch.visible = on
		touch.call("set_enabled", on)


func _reset_practice() -> void:
	if player != null and is_instance_valid(player):
		player.set("light_cd", 0.0)
		player.set("heavy_cd", 0.0)
		player.set("special_cd", 0.0)
		player.set("wall_cd", 0.0)
		player.set("dodge_cd", 0.0)
		player.set("flow", 100.0)
		player.set("health", float(player.get("max_health")))
		player.emit_signal("health_changed", player.get("health"))
		if player.has_method("_show_toast"):
			player.call("_show_toast", "COOLDOWNS RESET!", Color(0.55, 0.95, 1.0))


func _toggle_pause() -> void:
	var p := not get_tree().paused
	get_tree().paused = p
	pause_panel.visible = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED


func _go_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.menu_start = "title"
	get_tree().change_scene_to_file(GameState.MENU_PATH)
