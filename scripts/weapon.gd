class_name Weapon
extends Node2D

## A weapon held by the player. Guns spawn bullets and cost energy,
## melee weapons swing an arc hitbox that damages enemies and destroys
## enemy bullets. Built entirely from WeaponDB stats.

const BulletScene := preload("res://scenes/bullet.tscn")

var id := ""
var stats: Dictionary = {}
var cooldown := 0.0
var wielder: Node2D = null

func setup(weapon_id: String, who: Node2D) -> void:
	id = weapon_id
	stats = WeaponDB.WEAPONS[weapon_id]
	wielder = who
	var vis := Polygon2D.new()
	vis.name = "Visual"
	var L: float = stats.get("length", 20.0)
	var W: float = stats.get("width", 5.0)
	vis.polygon = PackedVector2Array([
		Vector2(3, -W / 2.0), Vector2(L, -W / 2.0),
		Vector2(L, W / 2.0), Vector2(3, W / 2.0),
	])
	vis.color = stats["color"]
	add_child(vis)

func is_auto() -> bool:
	return stats.get("auto", false)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)

func try_fire(aim: Vector2) -> bool:
	if cooldown > 0.0:
		return false
	var cost: int = stats.get("energy", 0)
	if GameState.energy < cost:
		Sfx.play("empty")
		cooldown = 0.3
		return false
	GameState.energy -= cost
	cooldown = stats["cooldown"]
	if stats["type"] == "melee":
		_swing(aim)
	else:
		_shoot(aim)
	return true

func _projectile_parent() -> Node:
	var p := get_tree().get_first_node_in_group("projectiles_parent")
	return p if p != null else wielder.get_parent()

func _shoot(aim: Vector2) -> void:
	var n: int = stats.get("bullets", 1)
	var spread := deg_to_rad(stats.get("spread", 0.0))
	Sfx.play(stats.get("sfx", "shoot"))
	for i in n:
		var ang := aim.angle()
		if n > 1:
			ang += spread * (float(i) / float(n - 1) - 0.5)
		ang += randf_range(-0.5, 0.5) * deg_to_rad(stats.get("jitter", 2.0))
		var dir := Vector2.from_angle(ang)
		var b: Bullet = BulletScene.instantiate()
		b.setup(true, stats["damage"], dir * stats["speed"],
			stats.get("bullet_radius", 4.0),
			stats.get("bullet_color", stats["color"]),
			stats.get("pierce", 0))
		b.position = wielder.global_position + dir * (stats.get("length", 20.0) + 8.0)
		_projectile_parent().add_child(b)

func _swing(aim: Vector2) -> void:
	Sfx.play("swing")
	var hit := Area2D.new()
	hit.collision_layer = 0
	hit.collision_mask = 4 | 16  # enemies + enemy bullets
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = stats.get("range", 46.0) * 0.75
	cs.shape = shape
	hit.add_child(cs)
	hit.position = aim * stats.get("range", 46.0) * 0.55
	var dmg: int = stats["damage"]
	hit.body_entered.connect(func(b: Node) -> void:
		if b is Enemy:
			b.take_damage(dmg, aim)
			Sfx.play("hit")
	)
	hit.area_entered.connect(func(a: Node) -> void:
		if a is Bullet and not a.from_player:
			a.queue_free()
	)
	wielder.add_child(hit)
	get_tree().create_timer(0.14).timeout.connect(func() -> void:
		if is_instance_valid(hit):
			hit.queue_free()
	)
	# Visual swipe.
	rotation = -1.1
	var tw := create_tween()
	tw.tween_property(self, "rotation", 1.1, 0.14)
	tw.tween_property(self, "rotation", 0.0, 0.1)
