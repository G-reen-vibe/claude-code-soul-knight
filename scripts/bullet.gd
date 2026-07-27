class_name Bullet
extends Area2D

var vel := Vector2.ZERO
var damage := 1
var from_player := true
var pierce := 0
var life := 2.5
var radius := 4.0
var color := Color.WHITE

func setup(p_from_player: bool, dmg: int, velocity: Vector2, r: float, col: Color, p_pierce := 0) -> void:
	from_player = p_from_player
	damage = dmg
	vel = velocity
	radius = r
	color = col
	pierce = p_pierce
	collision_layer = 8 if from_player else 16
	collision_mask = (1 | 4) if from_player else (1 | 2)

func _ready() -> void:
	var cs: CollisionShape2D = $CollisionShape2D
	cs.shape = cs.shape.duplicate()
	cs.shape.radius = radius
	body_entered.connect(_on_body)

func _physics_process(delta: float) -> void:
	position += vel * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.55, Color(1, 1, 1, 0.75))

func _on_body(body: Node) -> void:
	if from_player and body is Enemy:
		body.take_damage(damage, vel.normalized())
		Sfx.play("hit")
		pierce -= 1
		if pierce < 0:
			queue_free()
	elif not from_player and body is Player:
		body.take_damage(damage)
		queue_free()
	elif body is StaticBody2D:
		queue_free()
