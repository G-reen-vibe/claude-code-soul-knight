class_name Room
extends Node2D

## One dungeon room. Combat and boss rooms lock their doors when the
## player walks in, spawn enemy waves (with a telegraph marker), and
## unlock + drop loot once everything is dead. The boss room spawns the
## portal to the next floor when the boss falls.

enum State { IDLE, FIGHTING, CLEARED }

const ChaserScene := preload("res://scenes/enemies/enemy_chaser.tscn")
const ShooterScene := preload("res://scenes/enemies/enemy_shooter.tscn")
const BossScene := preload("res://scenes/enemies/boss.tscn")
const PickupScene := preload("res://scenes/pickup.tscn")
const PortalScene := preload("res://scenes/portal.tscn")
const WeaponPickupScene := preload("res://scenes/weapon_pickup.tscn")
const ShopItemScene := preload("res://scenes/shop_item.tscn")

signal room_cleared(room: Room)
signal boss_spawned(boss: Boss)

var cell := Vector2i.ZERO
var type := "combat"  # start / combat / treasure / boss
var rect := Rect2()   # interior floor area in global coordinates
var doors: Array = []
var state := State.IDLE
var visited := false
var alive := 0
var pending := 0
var waves: Array = []
var boss: Boss = null

func on_player_entered(_player: Node) -> void:
	visited = true
	if state != State.IDLE:
		return
	if type == "combat" or type == "boss":
		state = State.FIGHTING
		_begin_encounter()
	else:
		state = State.CLEARED

func _begin_encounter() -> void:
	Sfx.play("door")
	for d in doors:
		d.close()
	if type == "boss":
		_spawn_boss()
	else:
		_build_waves()
		_spawn_wave()

func _build_waves() -> void:
	var total := clampi(3 + GameState.level + randi_range(0, 2), 4, 9)
	var descs: Array = []
	for i in total:
		descs.append(ShooterScene if randf() < 0.4 else ChaserScene)
	if total > 5:
		waves = [descs.slice(0, total / 2), descs.slice(total / 2)]
	else:
		waves = [descs]

func _spawn_wave() -> void:
	var wave: Array = waves.pop_front()
	for scene in wave:
		pending += 1
		_telegraph_spawn(scene, _random_spawn_pos(), 0.6)

func _telegraph_spawn(scene: PackedScene, pos: Vector2, delay: float) -> void:
	var marker := _make_marker(pos)
	get_tree().create_timer(delay).timeout.connect(func() -> void:
		if is_instance_valid(marker):
			marker.queue_free()
		if not is_inside_tree():
			return
		var e: Enemy = scene.instantiate()
		e.setup(GameState.difficulty())
		if GameState.level >= 3 and "shots" in e and randf() < 0.35:
			e.shots = 3
		e.position = pos
		add_child(e)
		e.died.connect(_on_enemy_died)
		pending -= 1
		alive += 1
	)

func _make_marker(pos: Vector2) -> Node2D:
	var m := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 12:
		pts.append(Vector2.from_angle(TAU * i / 12.0) * 14.0)
	m.polygon = pts
	m.color = Color(1, 0.3, 0.3, 0.45)
	m.position = pos
	m.z_index = -5
	add_child(m)
	return m

func _random_spawn_pos() -> Vector2:
	var p: Node2D = get_tree().get_first_node_in_group("player")
	for attempt in 24:
		var pos := Vector2(
			randf_range(rect.position.x + 60.0, rect.end.x - 60.0),
			randf_range(rect.position.y + 60.0, rect.end.y - 60.0))
		if p != null and pos.distance_to(p.global_position) < 140.0:
			continue
		return pos
	return rect.get_center()

func _on_enemy_died(_e: Enemy) -> void:
	alive -= 1
	if alive > 0 or pending > 0:
		return
	if type == "boss":
		_on_boss_defeated()
	elif waves.size() > 0:
		_spawn_wave()
	else:
		_clear_room(true)

func _clear_room(with_drops: bool) -> void:
	state = State.CLEARED
	Sfx.play("door", 1.3)
	for d in doors:
		d.open()
	if with_drops:
		call_deferred("_spawn_drops")
	room_cleared.emit(self)

func _spawn_drops() -> void:
	var center := rect.get_center()
	for i in randi_range(3, 6):
		_drop("coin", 1, center)
	if randf() < 0.4:
		_drop("heart", 1, center)
	if randf() < 0.5:
		_drop("energy", 1, center)

func _drop(kind: String, value: int, pos: Vector2) -> void:
	var c: Pickup = PickupScene.instantiate()
	c.kind = kind
	c.value = value
	c.position = pos
	add_child(c)

func _spawn_boss() -> void:
	var pos := rect.get_center() + Vector2(0, -60)
	var marker := _make_marker(pos)
	marker.scale = Vector2(2.5, 2.5)
	Sfx.play("boss")
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if is_instance_valid(marker):
			marker.queue_free()
		if not is_inside_tree():
			return
		boss = BossScene.instantiate()
		boss.setup(GameState.difficulty())
		boss.position = pos
		add_child(boss)
		alive += 1
		boss.died.connect(_on_enemy_died)
		boss_spawned.emit(boss)
	)

func _on_boss_defeated() -> void:
	# Any leftover summoned minions die with their master.
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.dead:
			e.die()
	_clear_room(true)
	call_deferred("_spawn_portal")

func _spawn_portal() -> void:
	var portal := PortalScene.instantiate()
	portal.position = rect.get_center()
	add_child(portal)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.show_message("The floor guardian falls! A portal opens...", 3.0)

## Static content placed at generation time (shop, treasure, hints).
func populate() -> void:
	var center := rect.get_center()
	match type:
		"start":
			var kinds := ["heart", "energy", "weapon"]
			var prices := [10 + GameState.level * 3, 8 + GameState.level * 2, 22 + GameState.level * 5]
			for i in 3:
				var item: ShopItem = ShopItemScene.instantiate()
				item.kind = kinds[i]
				item.price = prices[i]
				item.position = center + Vector2(-120 + 120 * i, 100)
				add_child(item)
			if GameState.level == 1:
				var hint := Label.new()
				hint.text = "WASD move · Mouse shoot · E interact · Q swap · SPACE dual-wield"
				hint.modulate = Color(1, 1, 1, 0.45)
				hint.position = center + Vector2(-230, -140)
				add_child(hint)
		"treasure":
			var wp: WeaponPickup = WeaponPickupScene.instantiate()
			wp.id = WeaponDB.random_weapon(GameState.weapons)
			wp.position = center
			add_child(wp)
			for i in 3:
				_drop("coin", 1, center + Vector2(randf_range(-60, 60), randf_range(-40, 40)))
