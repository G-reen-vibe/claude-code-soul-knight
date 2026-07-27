extends Node2D

## Gameplay root: generates the floor, spawns the player, wires up the
## HUD, and handles floor transitions and player death.

const PlayerScene := preload("res://scenes/player.tscn")

var player: Player = null
var gen: DungeonGenerator = null

func _ready() -> void:
	add_to_group("game")
	if not GameState.run_active:
		GameState.new_run()
	gen = DungeonGenerator.new()
	gen.name = "Generator"
	$Dungeon.add_child(gen)
	var info: Dictionary = gen.build(GameState.level)

	player = PlayerScene.instantiate()
	player.position = (info["start"] as Room).rect.get_center() + Vector2(0, -40)
	$Entities.add_child(player)
	player.died.connect(_on_player_died)

	for room in info["rooms"]:
		room.boss_spawned.connect($HUD.show_boss_bar)
		room.room_cleared.connect(_on_room_cleared)

	$HUD.setup(self, gen)
	$HUD.show_message("Floor %d" % GameState.level, 2.0)

func _on_room_cleared(room: Room) -> void:
	if room.type == "combat":
		$HUD.show_message("Room cleared!", 1.3)

func go_next_level() -> void:
	Sfx.play("portal")
	GameState.next_level()
	get_tree().call_deferred("reload_current_scene")

func _on_player_died() -> void:
	call_deferred("_show_game_over")

func _show_game_over() -> void:
	Sfx.play("explode", 0.7)
	$HUD.show_game_over()
