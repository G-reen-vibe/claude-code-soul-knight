extends CanvasLayer

## In-game UI: HP/armor/energy bars, gold & floor readout, weapon slots,
## skill status, boss health bar, minimap, message toasts, pause menu and
## the game-over screen. Built in code; layout assumes the 1280x720
## design resolution (the project stretches it to fit).

const BAR_W := 226.0

var game: Node = null
var gen: DungeonGenerator = null
var boss: Node = null
var game_over := false

var _bars := {}
var _info_label: Label
var _weapon_label: Label
var _message_label: Label
var _message_time := 0.0
var _boss_root: Control
var _boss_fill: ColorRect
var _minimap: Minimap
var _game_over_panel: Control
var _game_over_stats: Label
var _pause_panel: Control

func _ready() -> void:
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func setup(g: Node, generator: DungeonGenerator) -> void:
	game = g
	gen = generator
	_minimap.gen = generator

func _build_ui() -> void:
	var top := VBoxContainer.new()
	top.position = Vector2(16, 12)
	top.add_theme_constant_override("separation", 5)
	add_child(top)
	_bars["hp"] = _make_bar(top, Color(0.85, 0.25, 0.3))
	_bars["armor"] = _make_bar(top, Color(0.4, 0.65, 0.9))
	_bars["energy"] = _make_bar(top, Color(0.4, 0.85, 0.95))
	_info_label = Label.new()
	top.add_child(_info_label)

	_weapon_label = Label.new()
	_weapon_label.position = Vector2(16, 640)
	add_child(_weapon_label)

	_message_label = Label.new()
	_message_label.position = Vector2(0, 170)
	_message_label.size = Vector2(1280, 40)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 24)
	_message_label.visible = false
	add_child(_message_label)

	_minimap = Minimap.new()
	_minimap.position = Vector2(1280 - 174, 12)
	_minimap.size = Vector2(160, 130)
	add_child(_minimap)

	# Boss bar.
	_boss_root = Control.new()
	_boss_root.position = Vector2(340, 668)
	_boss_root.visible = false
	add_child(_boss_root)
	var bbg := ColorRect.new()
	bbg.size = Vector2(600, 20)
	bbg.color = Color(0, 0, 0, 0.6)
	_boss_root.add_child(bbg)
	_boss_fill = ColorRect.new()
	_boss_fill.position = Vector2(2, 2)
	_boss_fill.size = Vector2(596, 16)
	_boss_fill.color = Color(0.8, 0.2, 0.25)
	_boss_root.add_child(_boss_fill)
	var bname := Label.new()
	bname.text = "FLOOR GUARDIAN"
	bname.position = Vector2(0, -26)
	bname.size = Vector2(600, 24)
	bname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_root.add_child(bname)

	_game_over_panel = _make_overlay("YOU  DIED", Color(0.9, 0.3, 0.3))
	_game_over_stats = _game_over_panel.get_node("Center/VBox/Stats")
	_add_overlay_button(_game_over_panel, "Restart", _on_restart)
	_add_overlay_button(_game_over_panel, "Main Menu", _on_menu)

	_pause_panel = _make_overlay("PAUSED", Color(0.9, 0.9, 0.95))
	_add_overlay_button(_pause_panel, "Resume", _toggle_pause)
	_add_overlay_button(_pause_panel, "Main Menu", _on_menu)

func _make_bar(parent: Node, color: Color) -> Dictionary:
	var root := Control.new()
	root.custom_minimum_size = Vector2(BAR_W + 4, 20)
	var bg := ColorRect.new()
	bg.size = Vector2(BAR_W + 4, 20)
	bg.color = Color(0, 0, 0, 0.55)
	root.add_child(bg)
	var fill := ColorRect.new()
	fill.position = Vector2(2, 2)
	fill.size = Vector2(BAR_W, 16)
	fill.color = color
	root.add_child(fill)
	var lbl := Label.new()
	lbl.size = Vector2(BAR_W + 4, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	root.add_child(lbl)
	parent.add_child(root)
	return {"fill": fill, "label": lbl}

func _make_overlay(title: String, title_color: Color) -> Control:
	var panel := Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.65)
	panel.add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)
	var t := Label.new()
	t.text = title
	t.modulate = title_color
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 52)
	vbox.add_child(t)
	var stats := Label.new()
	stats.name = "Stats"
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(stats)
	return panel

func _add_overlay_button(panel: Control, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 40)
	b.pressed.connect(cb)
	panel.get_node("Center/VBox").add_child(b)

func _process(delta: float) -> void:
	_update_bar("hp", GameState.hp, GameState.max_hp)
	_update_bar("armor", GameState.armor, GameState.max_armor)
	_update_bar("energy", GameState.energy, GameState.max_energy)
	_info_label.text = "Floor %d    Gold %d    Kills %d" % [GameState.level, GameState.coins, GameState.kills]
	_update_weapon_label()
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.visible = false
	if _boss_root.visible:
		if boss == null or not is_instance_valid(boss) or boss.dead:
			_boss_root.visible = false
		else:
			_boss_fill.size.x = 596.0 * clampf(boss.hp / boss.max_hp, 0.0, 1.0)

func _update_bar(key: String, value: int, max_value: int) -> void:
	var bar: Dictionary = _bars[key]
	(bar["fill"] as ColorRect).size.x = BAR_W * clampf(float(value) / maxf(float(max_value), 1.0), 0.0, 1.0)
	(bar["label"] as Label).text = "%d / %d" % [value, max_value]

func _update_weapon_label() -> void:
	var names: Array[String] = []
	for i in GameState.weapons.size():
		var n: String = WeaponDB.WEAPONS[GameState.weapons[i]]["name"]
		names.append(("> " + n) if i == GameState.current_weapon else ("  " + n))
	var skill_line := ""
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null:
		if player.skill_time > 0.0:
			skill_line = "DUAL WIELD  %.1fs" % player.skill_time
		elif player.skill_cd > 0.0:
			skill_line = "Skill ready in %.1fs" % player.skill_cd
		else:
			skill_line = "SPACE: Dual Wield ready"
	_weapon_label.text = "\n".join(names) + "\n" + skill_line

func show_message(text: String, duration := 2.0) -> void:
	_message_label.text = text
	_message_label.visible = true
	_message_time = duration

func show_boss_bar(b: Node) -> void:
	boss = b
	_boss_root.visible = true

func show_game_over() -> void:
	if game_over:
		return
	game_over = true
	_game_over_stats.text = "Reached floor %d   ·   %d kills   ·   %d gold" % [
		GameState.level, GameState.kills, GameState.coins]
	_game_over_panel.visible = true
	get_tree().paused = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not game_over:
		_toggle_pause()

func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_pause_panel.visible = paused

func _on_restart() -> void:
	get_tree().paused = false
	GameState.new_run()
	get_tree().call_deferred("reload_current_scene")

func _on_menu() -> void:
	get_tree().paused = false
	GameState.run_active = false
	get_tree().call_deferred("change_scene_to_file", "res://scenes/main_menu.tscn")
