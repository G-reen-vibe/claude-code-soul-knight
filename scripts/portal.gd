extends Area2D

## Portal to the next floor, spawned when the boss dies.

var t := 0.0
var player_in := false

@onready var label: Label = $Label

func _ready() -> void:
	add_to_group("portal")
	label.visible = false
	body_entered.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = true
			label.visible = true
	)
	body_exited.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = false
			label.visible = false
	)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if player_in and Input.is_action_just_pressed("interact"):
		var g := get_tree().get_first_node_in_group("game")
		if g:
			g.go_next_level()

func _draw() -> void:
	draw_circle(Vector2.ZERO, 26.0, Color(0.2, 0.1, 0.4))
	draw_circle(Vector2.ZERO, 20.0 + sin(t * 4.0) * 3.0, Color(0.55, 0.3, 0.95))
	draw_circle(Vector2.ZERO, 10.0 + sin(t * 6.0) * 2.0, Color(0.85, 0.7, 1.0))
	for i in 4:
		var a := t * 2.0 + TAU * i / 4.0
		draw_circle(Vector2.from_angle(a) * 24.0, 3.0, Color(0.9, 0.8, 1.0, 0.8))
