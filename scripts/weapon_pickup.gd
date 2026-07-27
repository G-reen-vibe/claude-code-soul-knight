class_name WeaponPickup
extends Area2D

## A weapon lying on the floor. Press E while standing on it to equip;
## if both slots are full, the currently held weapon is dropped in place.

var id := "bad_pistol"
var player_in: Node2D = null

@onready var label: Label = $Label

func _ready() -> void:
	label.text = "%s  [E]" % WeaponDB.WEAPONS[id]["name"]
	label.visible = false
	body_entered.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = b
			label.visible = true
	)
	body_exited.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = null
			label.visible = false
	)

func _process(_delta: float) -> void:
	if player_in != null and Input.is_action_just_pressed("interact"):
		var dropped: String = player_in.add_weapon(id)
		Sfx.play("pickup")
		if dropped != "":
			# load() (not preload) to avoid a scene<->script preload cycle.
			var wp = load("res://scenes/weapon_pickup.tscn").instantiate()
			wp.id = dropped
			wp.position = position
			get_parent().call_deferred("add_child", wp)
		queue_free()

func _draw() -> void:
	var stats: Dictionary = WeaponDB.WEAPONS[id]
	var L: float = stats.get("length", 20.0)
	var W: float = stats.get("width", 5.0)
	draw_circle(Vector2.ZERO, 17.0, Color(1, 1, 1, 0.08))
	draw_rect(Rect2(-L / 2.0, -W / 2.0, L, W), stats["color"])
