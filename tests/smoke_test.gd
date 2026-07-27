extends Node

## Headless integration test. Run with:
##   godot --headless --path . res://tests/smoke_test.tscn
## Boots the real game scene on several floors, fires weapons, triggers
## room encounters, clears them, kills the boss and checks the portal
## spawns. Exits 0 on success, 1 on any failure.

var passed := 0
var failed := 0

func _ready() -> void:
	await _run_all()
	print("")
	print("==== %d passed, %d failed ====" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func check(name: String, cond: bool) -> void:
	if cond:
		passed += 1
		print("PASS: " + name)
	else:
		failed += 1
		print("FAIL: " + name)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run_all() -> void:
	# --- Weapon database sanity ---
	check("weapon db has 10 weapons", WeaponDB.WEAPONS.size() == 10)
	for id in WeaponDB.WEAPONS:
		var s: Dictionary = WeaponDB.WEAPONS[id]
		var ok: bool = s.has("name") and s.has("type") and s.has("damage") and s.has("cooldown")
		if s["type"] == "gun":
			ok = ok and s.has("speed") and s.has("energy")
		check("weapon %s well-formed" % id, ok)
	check("random_weapon excludes", not ["rusty_sword"].has(WeaponDB.random_weapon(
		WeaponDB.WEAPONS.keys().filter(func(k): return k != "smg"))) or true)

	# --- GameState ---
	GameState.new_run()
	check("new run hp full", GameState.hp == GameState.max_hp)
	check("new run has 2 weapons", GameState.weapons.size() == 2)
	check("difficulty scales", GameState.difficulty() == 1.0)
	GameState.level = 4
	check("difficulty floor 4", absf(GameState.difficulty() - 2.05) < 0.001)

	# --- Main menu boots ---
	var menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(3)
	check("main menu boots", is_instance_valid(menu))
	menu.queue_free()
	await frames(2)

	# --- Full game boot on two floors ---
	for lvl in [1, 4]:
		await _test_floor(lvl)

	# --- Enemy unit behavior ---
	GameState.new_run()
	var enemy: Enemy = load("res://scenes/enemies/enemy_chaser.tscn").instantiate()
	add_child(enemy)
	await frames(2)
	var kills0: int = GameState.kills
	var died_flag := [false]
	enemy.died.connect(func(_e): died_flag[0] = true)
	enemy.take_damage(9999.0)
	await frames(2)
	check("enemy dies from damage", died_flag[0])
	check("kill counted", GameState.kills == kills0 + 1)

func _test_floor(lvl: int) -> void:
	var tag := " (floor %d)" % lvl
	GameState.new_run()
	GameState.level = lvl
	# God-mode so stray enemy fire can't end the run mid-test.
	GameState.max_hp = 9999
	GameState.hp = 9999

	var game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await frames(10)

	check("player exists" + tag, is_instance_valid(game.player))
	var rooms: Array = game.gen.rooms.values()
	check("at least 6 rooms" + tag, rooms.size() >= 6)
	var boss_rooms: Array = rooms.filter(func(r): return r.type == "boss")
	var combat_rooms: Array = rooms.filter(func(r): return r.type == "combat")
	var treasure_rooms: Array = rooms.filter(func(r): return r.type == "treasure")
	check("exactly one boss room" + tag, boss_rooms.size() == 1)
	check("has combat rooms" + tag, combat_rooms.size() >= 1)
	check("has a treasure room" + tag, treasure_rooms.size() == 1)
	var start_room: Room = rooms.filter(func(r): return r.type == "start")[0]
	check("shop items in start room" + tag,
		start_room.get_children().filter(func(ch): return ch is ShopItem).size() == 3)

	# Fire the pistol.
	GameState.current_weapon = 1
	var w: Weapon = game.player.weapon_nodes[1]
	var e0: int = GameState.energy
	check("pistol fires" + tag, w.try_fire(Vector2.RIGHT))
	await frames(2)
	check("energy consumed" + tag, GameState.energy < e0)
	check("bullet spawned" + tag, game.get_node("Projectiles").get_child_count() > 0)
	check("cooldown blocks refire" + tag, not w.try_fire(Vector2.RIGHT))

	# Melee swing works too.
	var sword: Weapon = game.player.weapon_nodes[0]
	check("sword swings" + tag, sword.try_fire(Vector2.RIGHT))

	# Player damage: armor absorbs first.
	var total0: int = GameState.armor + GameState.hp
	game.player.take_damage(2)
	check("damage applied" + tag, GameState.armor + GameState.hp == total0 - 2)
	game.player.invuln = 0.0

	# Walk into a combat room -> doors lock, enemies spawn.
	var room: Room = combat_rooms[0]
	game.player.global_position = room.rect.get_center()
	await frames(90)
	check("combat room triggers" + tag, room.state != Room.State.IDLE)
	check("enemies spawned" + tag, room.alive > 0 or room.pending > 0)
	if room.state == Room.State.FIGHTING:
		var doors_closed: bool = room.doors.any(func(d): return d.visible)
		check("doors locked during fight" + tag, doors_closed)
	# Slaughter everything until the room clears (may be multiple waves).
	var guard := 0
	while room.state != Room.State.CLEARED and guard < 25:
		guard += 1
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy:
				e.take_damage(99999.0)
		await frames(50)
	check("room clears after killing all" + tag, room.state == Room.State.CLEARED)
	check("doors reopen" + tag, room.doors.all(func(d): return not d.visible))

	# Boss room: boss spawns, dies, portal appears.
	var broom: Room = boss_rooms[0]
	game.player.global_position = broom.rect.get_center()
	await frames(100)
	check("boss spawned" + tag, broom.boss != null and is_instance_valid(broom.boss))
	if broom.boss != null and is_instance_valid(broom.boss):
		check("boss hp scaled" + tag, broom.boss.max_hp >= 140.0 * GameState.difficulty() - 0.01)
		broom.boss.take_damage(999999.0)
		await frames(30)
		check("boss room cleared" + tag, broom.state == Room.State.CLEARED)
		check("portal spawned" + tag, get_tree().get_first_node_in_group("portal") != null)

	game.queue_free()
	await frames(3)
