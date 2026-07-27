class_name Enemy
extends CharacterBody2D

## Base class for all enemies: hp scaled by floor difficulty, contact
## damage with a per-enemy cooldown, hit flash, floating damage numbers
## and coin drops on death. Subclasses override _behave().

signal died(enemy: Enemy)

@export var base_hp: float = 6.0
@export var base_speed: float = 70.0
@export var contact_damage: int = 1
@export var contact_range: float = 22.0
@export var coin_chance: float = 0.3

var hp := 0.0
var max_hp := 0.0
var speed := 0.0
var mult := 1.0
var touch_cd := 0.0
var wobble_phase := randf() * TAU
var dead := false

func _ready() -> void:
	add_to_group("enemies")
	if hp <= 0.0:
		setup(1.0)

func setup(m: float) -> void:
	mult = m
	max_hp = base_hp * m
	hp = max_hp
	speed = base_speed * (1.0 + (m - 1.0) * 0.15)

func player_node() -> Node2D:
	return get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if dead:
		return
	var p := player_node()
	if p == null or p.dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	touch_cd = maxf(touch_cd - delta, 0.0)
	_behave(delta, p)
	move_and_slide()
	if touch_cd <= 0.0 and global_position.distance_to(p.global_position) <= contact_range:
		p.take_damage(contact_damage)
		touch_cd = 0.9

func _behave(_delta: float, _p: Node2D) -> void:
	velocity = Vector2.ZERO

func take_damage(amount: float, dir := Vector2.ZERO) -> void:
	if dead:
		return
	hp -= amount
	_spawn_damage_number(amount)
	_flash()
	if dir != Vector2.ZERO:
		global_position += dir * 4.0
	if hp <= 0.0:
		die()

func _flash() -> void:
	modulate = Color(4, 4, 4)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, 0.15)

func _spawn_damage_number(amount: float) -> void:
	if get_parent() == null:
		return
	var lbl := Label.new()
	lbl.text = str(int(round(amount)))
	lbl.modulate = Color(1, 0.9, 0.4)
	lbl.z_index = 50
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.position = global_position + Vector2(randf_range(-10, 10), -20)
	get_parent().add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position", lbl.position + Vector2(0, -26), 0.5)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.5)
	tw.tween_callback(lbl.queue_free)

func die() -> void:
	if dead:
		return
	dead = true
	GameState.kills += 1
	Sfx.play("hit", 0.6)
	_drop_loot()
	died.emit(self)
	queue_free()

func _drop_loot() -> void:
	if get_parent() == null or randf() >= coin_chance:
		return
	var c: Pickup = preload("res://scenes/pickup.tscn").instantiate()
	c.kind = "coin"
	c.value = 1 + (1 if randf() < 0.2 else 0)
	c.position = global_position
	get_parent().call_deferred("add_child", c)
