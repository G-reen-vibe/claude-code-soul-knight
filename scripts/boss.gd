class_name Boss
extends Enemy

## Floor guardian. Cycles between bullet rings, aimed spread bursts,
## a telegraphed charge and (once, below half health) summoning minions.

const BulletScene := preload("res://scenes/bullet.tscn")
const ChaserScene := preload("res://scenes/enemies/enemy_chaser.tscn")

var attack_cd := 2.0
var busy := false
var summoned := false
var charging := 0.0
var charge_vel := Vector2.ZERO

func _behave(delta: float, p: Node2D) -> void:
	if charging > 0.0:
		charging -= delta
		velocity = charge_vel
		return
	if busy:
		velocity = Vector2.ZERO
		return
	var dir := (p.global_position - global_position).normalized()
	velocity = dir * speed
	attack_cd -= delta
	if attack_cd <= 0.0:
		_attack(p)

func _attack(p: Node2D) -> void:
	busy = true
	var roll := randf()
	if hp < max_hp * 0.5 and not summoned:
		summoned = true
		_pattern_summon()
	elif roll < 0.35:
		await _pattern_ring()
	elif roll < 0.65:
		await _pattern_burst(p)
	else:
		await _pattern_charge(p)
	if dead:
		return
	busy = false
	attack_cd = randf_range(1.1, 1.9)

func _spawn_bullet(dir: Vector2, spd: float, dmg: int) -> void:
	if get_parent() == null:
		return
	var b: Bullet = BulletScene.instantiate()
	b.setup(false, dmg, dir * spd, 6.0, Color(1.0, 0.55, 0.2))
	b.position = global_position + dir * 34.0
	get_parent().add_child(b)

func _pattern_ring() -> void:
	for wave in 3:
		if dead or not is_inside_tree():
			return
		Sfx.play("shoot_heavy", 0.8)
		var base := randf() * TAU
		for i in 14:
			_spawn_bullet(Vector2.from_angle(base + TAU * i / 14.0), 150.0, 1)
		await get_tree().create_timer(0.45).timeout

func _pattern_burst(p: Node2D) -> void:
	for round_i in 3:
		if dead or not is_inside_tree() or not is_instance_valid(p):
			return
		Sfx.play("shoot_heavy", 0.9)
		var aim := (p.global_position - global_position).normalized()
		for i in 5:
			var ang := aim.angle() + deg_to_rad(11.0) * (i - 2)
			_spawn_bullet(Vector2.from_angle(ang), 260.0, 1)
		await get_tree().create_timer(0.35).timeout

func _pattern_charge(p: Node2D) -> void:
	modulate = Color(3, 2, 2)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.45)
	await get_tree().create_timer(0.45).timeout
	if dead or not is_inside_tree() or not is_instance_valid(p):
		return
	Sfx.play("boss")
	charge_vel = (p.global_position - global_position).normalized() * 480.0
	charging = 0.55
	await get_tree().create_timer(0.6).timeout

func _pattern_summon() -> void:
	Sfx.play("boss")
	if get_parent() == null:
		return
	for i in 3:
		var e: Enemy = ChaserScene.instantiate()
		e.setup(maxf(mult * 0.8, 1.0))
		e.position = global_position + Vector2.from_angle(TAU * i / 3.0) * 70.0
		get_parent().call_deferred("add_child", e)

func die() -> void:
	if dead:
		return
	dead = true
	GameState.kills += 1
	Sfx.play("explode")
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	died.emit(self)
	# Delay the actual free so any in-flight attack coroutine can wind
	# down safely (each checks `dead` after awaiting).
	await get_tree().create_timer(2.0).timeout
	queue_free()
