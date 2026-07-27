class_name ShopItem
extends Area2D

## A purchasable item on a pedestal in the starting room.

var kind := "heart"  # heart / energy / weapon
var price := 10
var weapon_id := ""
var player_in: Node2D = null

@onready var label: Label = $Label

func _ready() -> void:
	if kind == "weapon" and weapon_id == "":
		weapon_id = WeaponDB.random_weapon(GameState.weapons)
	label.text = "%s - %d gold [E]" % [_title(), price]
	body_entered.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = b
	)
	body_exited.connect(func(b: Node) -> void:
		if b.is_in_group("player"):
			player_in = null
	)

func _title() -> String:
	match kind:
		"heart":
			return "+2 HP"
		"energy":
			return "+40 Energy"
		"weapon":
			return WeaponDB.WEAPONS[weapon_id]["name"]
	return ""

func _process(_delta: float) -> void:
	if player_in == null or not Input.is_action_just_pressed("interact"):
		return
	if GameState.coins < price:
		Sfx.play("empty")
		var hud := get_tree().get_first_node_in_group("hud")
		if hud:
			hud.show_message("Not enough gold!", 1.2)
		return
	GameState.coins -= price
	Sfx.play("coin", 0.8)
	match kind:
		"heart":
			GameState.hp = mini(GameState.hp + 2, GameState.max_hp)
		"energy":
			GameState.energy = mini(GameState.energy + 40, GameState.max_energy)
		"weapon":
			var dropped: String = player_in.add_weapon(weapon_id)
			if dropped != "":
				var wp = load("res://scenes/weapon_pickup.tscn").instantiate()
				wp.id = dropped
				wp.position = position + Vector2(0, 40)
				get_parent().call_deferred("add_child", wp)
	queue_free()

func _draw() -> void:
	# Pedestal.
	draw_rect(Rect2(-16, 8, 32, 8), Color(0.3, 0.27, 0.38))
	match kind:
		"heart":
			var red := Color(0.9, 0.2, 0.3)
			draw_circle(Vector2(-3.5, -4), 5.0, red)
			draw_circle(Vector2(3.5, -4), 5.0, red)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-8, -2), Vector2(8, -2), Vector2(0, 7),
			]), red)
		"energy":
			draw_colored_polygon(PackedVector2Array([
				Vector2(2, -8), Vector2(-4, 1), Vector2(-1, 1),
				Vector2(-2, 8), Vector2(4, -1), Vector2(1, -1),
			]), Color(0.35, 0.75, 1.0))
		"weapon":
			if weapon_id != "":
				var stats: Dictionary = WeaponDB.WEAPONS[weapon_id]
				var L: float = stats.get("length", 20.0)
				var W: float = stats.get("width", 5.0)
				draw_rect(Rect2(-L / 2.0, -W / 2.0 - 2.0, L, W), stats["color"])
