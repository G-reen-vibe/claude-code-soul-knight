extends Node

## Persistent state for a single run. Survives scene reloads between floors,
## reset by new_run() when a fresh run starts from the main menu.

const MAX_WEAPON_SLOTS := 2

var run_active := false
var level := 1
var coins := 0
var kills := 0

var max_hp := 7
var hp := 7
var max_armor := 5
var armor := 5
var max_energy := 100
var energy := 100

var weapons: Array[String] = []
var current_weapon := 0

func _ready() -> void:
	randomize()

func new_run() -> void:
	run_active = true
	level = 1
	coins = 20
	kills = 0
	max_hp = 7
	hp = max_hp
	max_armor = 5
	armor = max_armor
	max_energy = 100
	energy = max_energy
	weapons = ["rusty_sword", "bad_pistol"]
	current_weapon = 1

func next_level() -> void:
	level += 1

## Enemy stat multiplier for the current floor.
func difficulty() -> float:
	return 1.0 + (level - 1) * 0.35
