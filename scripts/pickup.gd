class_name Pickup
extends Area2D

## Coins, hearts and energy cells. Scatter outward when dropped, then
## magnet toward the player when close.

var kind := "coin"  # coin / heart / energy
var value := 1
var scatter := Vector2.ZERO
var age := 0.0

func _ready() -> void:
	body_entered.connect(_on_body)
	scatter = Vector2.from_angle(randf() * TAU) * randf_range(30.0, 90.0)

func _physics_process(delta: float) -> void:
	age += delta
	position += scatter * delta
	scatter = scatter.move_toward(Vector2.ZERO, 160.0 * delta)
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p != null and age > 0.3:
		var magnet := 130.0 if kind == "coin" else 70.0
		if global_position.distance_to(p.global_position) < magnet:
			global_position = global_position.move_toward(p.global_position, 240.0 * delta)
	queue_redraw()

func _draw() -> void:
	var bob := Vector2(0, sin(age * 5.0) * 2.0)
	match kind:
		"coin":
			draw_circle(bob, 6.0, Color(0.95, 0.8, 0.25))
			draw_circle(bob, 3.5, Color(1.0, 0.95, 0.6))
		"heart":
			var red := Color(0.9, 0.2, 0.3)
			draw_circle(bob + Vector2(-3.5, -2), 5.0, red)
			draw_circle(bob + Vector2(3.5, -2), 5.0, red)
			draw_colored_polygon(PackedVector2Array([
				bob + Vector2(-8, 0), bob + Vector2(8, 0), bob + Vector2(0, 9),
			]), red)
		"energy":
			draw_colored_polygon(PackedVector2Array([
				bob + Vector2(2, -8), bob + Vector2(-4, 1), bob + Vector2(-1, 1),
				bob + Vector2(-2, 8), bob + Vector2(4, -1), bob + Vector2(1, -1),
			]), Color(0.35, 0.75, 1.0))

func _on_body(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	match kind:
		"coin":
			GameState.coins += value
			Sfx.play("coin")
		"heart":
			GameState.hp = mini(GameState.hp + 2, GameState.max_hp)
			Sfx.play("pickup")
		"energy":
			GameState.energy = mini(GameState.energy + 25, GameState.max_energy)
			Sfx.play("pickup")
	queue_free()
