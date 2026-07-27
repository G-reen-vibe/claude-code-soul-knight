extends Enemy

## Ranged gremlin: keeps its distance, strafes, and fires aimed shots.
## Higher floors may bump `shots` to 3 for a spread volley.

const BulletScene := preload("res://scenes/bullet.tscn")

@export var preferred_range := 210.0
@export var fire_interval := 1.7
@export var shots := 1
@export var bullet_speed := 250.0
@export var bullet_damage := 1

var fire_timer := randf_range(0.8, 1.6)

func _behave(delta: float, p: Node2D) -> void:
	var to_p := p.global_position - global_position
	var dist := to_p.length()
	var dir := to_p / maxf(dist, 0.01)
	if dist > preferred_range + 30.0:
		velocity = dir * speed
	elif dist < preferred_range - 50.0:
		velocity = -dir * speed
	else:
		velocity = dir.orthogonal() * speed * 0.5 * (1.0 if wobble_phase < PI else -1.0)
	fire_timer -= delta
	if fire_timer <= 0.0 and dist < 430.0:
		fire_timer = fire_interval / (1.0 + (mult - 1.0) * 0.2)
		_fire(dir)

func _fire(dir: Vector2) -> void:
	Sfx.play("shoot", 0.65)
	var dmg := bullet_damage + int((mult - 1.0) * 0.75)
	for i in shots:
		var ang := dir.angle()
		if shots > 1:
			ang += deg_to_rad(13.0) * (float(i) / float(shots - 1) - 0.5) * float(shots - 1)
		var b: Bullet = BulletScene.instantiate()
		var d := Vector2.from_angle(ang)
		b.setup(false, dmg, d * bullet_speed, 5.0, Color(1.0, 0.35, 0.35))
		b.position = global_position + d * 16.0
		get_parent().add_child(b)
