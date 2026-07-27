class_name Player
extends CharacterBody2D

## The knight. Twin-stick movement + mouse aim, two weapon slots,
## armor that regenerates after not being hit for a while, and the
## signature "dual wield" skill that fires both weapons at once.

signal died

const SPEED := 230.0
const SKILL_DURATION := 6.0
const SKILL_COOLDOWN := 14.0

var invuln := 0.0
var regen_delay := 0.0
var regen_tick := 0.0
var skill_time := 0.0
var skill_cd := 0.0
var dead := false
var weapon_nodes: Array = []

@onready var pivot: Node2D = $WeaponPivot
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	add_to_group("player")
	_rebuild_weapons()

func _rebuild_weapons() -> void:
	for w in weapon_nodes:
		w.queue_free()
	weapon_nodes.clear()
	for id in GameState.weapons:
		var w := Weapon.new()
		w.setup(id, self)
		pivot.add_child(w)
		weapon_nodes.append(w)
	_update_weapon_visibility()

func _update_weapon_visibility() -> void:
	var dual := skill_time > 0.0
	for i in weapon_nodes.size():
		var w: Weapon = weapon_nodes[i]
		w.visible = i == GameState.current_weapon or dual
		w.position = Vector2.ZERO
		if dual and weapon_nodes.size() > 1:
			w.position = Vector2(0, -5 if i == 0 else 5)

func current_weapon_node() -> Weapon:
	if weapon_nodes.is_empty():
		return null
	return weapon_nodes[clampi(GameState.current_weapon, 0, weapon_nodes.size() - 1)]

func _physics_process(delta: float) -> void:
	if dead:
		return
	invuln = maxf(invuln - delta, 0.0)
	skill_cd = maxf(skill_cd - delta, 0.0)
	if skill_time > 0.0:
		skill_time = maxf(skill_time - delta, 0.0)
		if skill_time == 0.0:
			_update_weapon_visibility()
	_handle_armor_regen(delta)

	var input_vec := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = input_vec * SPEED
	move_and_slide()

	var aim := get_global_mouse_position() - global_position
	if aim.length() < 4.0:
		aim = Vector2.RIGHT
	pivot.rotation = aim.angle()
	pivot.scale.y = -1.0 if absf(pivot.rotation) > PI / 2.0 else 1.0

	if Input.is_action_just_pressed("swap_weapon") and weapon_nodes.size() > 1:
		GameState.current_weapon = (GameState.current_weapon + 1) % weapon_nodes.size()
		_update_weapon_visibility()
		Sfx.play("swing", 1.4)

	if Input.is_action_just_pressed("skill") and skill_cd <= 0.0 and weapon_nodes.size() > 1:
		skill_time = SKILL_DURATION
		skill_cd = SKILL_COOLDOWN
		Sfx.play("pickup", 1.3)
		_update_weapon_visibility()

	_handle_fire(aim.normalized())

func _handle_fire(aim_dir: Vector2) -> void:
	var indices: Array[int] = [GameState.current_weapon]
	if skill_time > 0.0:
		for i in weapon_nodes.size():
			if not indices.has(i):
				indices.append(i)
	for i in indices:
		if i >= weapon_nodes.size():
			continue
		var w: Weapon = weapon_nodes[i]
		var wants := Input.is_action_pressed("fire") if w.is_auto() else Input.is_action_just_pressed("fire")
		if wants:
			w.try_fire(aim_dir)

func _handle_armor_regen(delta: float) -> void:
	regen_delay = maxf(regen_delay - delta, 0.0)
	if regen_delay > 0.0 or GameState.armor >= GameState.max_armor:
		return
	regen_tick += delta
	if regen_tick >= 0.55:
		regen_tick = 0.0
		GameState.armor = mini(GameState.armor + 1, GameState.max_armor)

func take_damage(amount: int) -> void:
	if dead or invuln > 0.0:
		return
	invuln = 0.8
	regen_delay = 3.0
	var absorbed := mini(amount, GameState.armor)
	GameState.armor -= absorbed
	GameState.hp = maxi(GameState.hp - (amount - absorbed), 0)
	Sfx.play("hurt")
	_flash()
	_shake()
	if GameState.hp <= 0:
		dead = true
		visible = false
		$CollisionShape2D.set_deferred("disabled", true)
		died.emit()

func _flash() -> void:
	modulate = Color(3, 1.5, 1.5)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.25)

func _shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(camera, "offset",
			Vector2(randf_range(-6, 6), randf_range(-6, 6)), 0.04)
	tw.tween_property(camera, "offset", Vector2.ZERO, 0.05)

## Equip a weapon. Returns the id of the weapon that got dropped to make
## room, or "" if there was a free slot.
func add_weapon(id: String) -> String:
	if GameState.weapons.size() < GameState.MAX_WEAPON_SLOTS:
		GameState.weapons.append(id)
		GameState.current_weapon = GameState.weapons.size() - 1
		_rebuild_weapons()
		return ""
	var dropped: String = GameState.weapons[GameState.current_weapon]
	GameState.weapons[GameState.current_weapon] = id
	_rebuild_weapons()
	return dropped
