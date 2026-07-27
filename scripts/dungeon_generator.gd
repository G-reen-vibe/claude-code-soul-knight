class_name DungeonGenerator
extends Node2D

## Procedural floor layout. Rooms live on an integer grid and are grown
## by a random walk from the start cell; the farthest room (BFS over the
## carved connections) becomes the boss room and a random leaf becomes
## the treasure room. Geometry (floors, walls with door gaps, corridors,
## doors, obstacles, room triggers) is built out of ColorRects and
## StaticBody2D rectangles.

const TILE := 32.0
const ROOM_W := 480.0
const ROOM_H := 352.0
const GAP := 192.0
const PITCH_X := ROOM_W + GAP
const PITCH_Y := ROOM_H + GAP
const CORRIDOR_W := 96.0
const WALL := 20.0

const FLOOR_COLOR := Color(0.17, 0.16, 0.22)
const FLOOR_ALT := Color(0.2, 0.19, 0.26)
const CORRIDOR_COLOR := Color(0.14, 0.13, 0.19)
const WALL_COLOR := Color(0.37, 0.33, 0.46)
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var cells := {}  # Vector2i -> type string
var links := {}  # Vector2i -> Array of connected neighbor cells
var rooms := {}  # Vector2i -> Room

func build(level: int) -> Dictionary:
	_layout(level)
	for c in cells:
		_build_room(c)
	_build_corridors()
	for c in rooms:
		rooms[c].populate()
	return {
		"rooms": rooms.values(),
		"start": rooms[Vector2i.ZERO],
		"boss": _room_of_type("boss"),
	}

func _room_of_type(t: String) -> Room:
	for c in rooms:
		if rooms[c].type == t:
			return rooms[c]
	return null

func _layout(level: int) -> void:
	cells.clear()
	links.clear()
	var target := clampi(5 + level, 6, 11)
	cells[Vector2i.ZERO] = "start"
	links[Vector2i.ZERO] = []
	var placed: Array[Vector2i] = [Vector2i.ZERO]
	var guard := 0
	while cells.size() < target and guard < 800:
		guard += 1
		var from: Vector2i = placed.pick_random()
		var to: Vector2i = from + DIRS.pick_random()
		if cells.has(to):
			continue
		cells[to] = "combat"
		links[to] = [from]
		links[from].append(to)
		placed.append(to)
	# BFS distances from start to find the boss room.
	var dist := {Vector2i.ZERO: 0}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for n in links[c]:
			if not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	var boss_cell := Vector2i.ZERO
	for c in dist:
		if dist[c] > dist[boss_cell]:
			boss_cell = c
	cells[boss_cell] = "boss"
	# Treasure room: prefer a dead-end that isn't start or boss.
	var candidates: Array[Vector2i] = []
	for c in cells:
		if c != Vector2i.ZERO and c != boss_cell and links[c].size() == 1:
			candidates.append(c)
	if candidates.is_empty():
		for c in cells:
			if cells[c] == "combat":
				candidates.append(c)
	if not candidates.is_empty():
		cells[candidates.pick_random()] = "treasure"

func _origin(c: Vector2i) -> Vector2:
	return Vector2(c.x * PITCH_X, c.y * PITCH_Y)

func _has_door(c: Vector2i, dir: Vector2i) -> bool:
	return links[c].has(c + dir)

func _build_room(c: Vector2i) -> void:
	var room := Room.new()
	room.name = "Room_%d_%d" % [c.x, c.y]
	room.cell = c
	room.type = cells[c]
	var origin := _origin(c)
	room.rect = Rect2(origin, Vector2(ROOM_W, ROOM_H))
	add_child(room)
	rooms[c] = room

	# Floor + a sprinkle of alternate tiles.
	_add_rect(room, room.rect, FLOOR_COLOR, -10)
	for i in 10:
		var tx := floorf(randf_range(0, ROOM_W / TILE)) * TILE
		var ty := floorf(randf_range(0, ROOM_H / TILE)) * TILE
		_add_rect(room, Rect2(origin + Vector2(tx, ty), Vector2(TILE, TILE)), FLOOR_ALT, -9)

	# Walls (one static body, many shapes), with gaps where corridors join.
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	room.add_child(body)
	var cx := origin.x + ROOM_W / 2.0
	var cy := origin.y + ROOM_H / 2.0
	var side_w := ROOM_W / 2.0 - CORRIDOR_W / 2.0
	var side_h := ROOM_H / 2.0 - CORRIDOR_W / 2.0
	# North.
	if _has_door(c, Vector2i(0, -1)):
		_add_wall(body, Rect2(origin.x - WALL, origin.y - WALL, side_w + WALL, WALL))
		_add_wall(body, Rect2(cx + CORRIDOR_W / 2.0, origin.y - WALL, side_w + WALL, WALL))
	else:
		_add_wall(body, Rect2(origin.x - WALL, origin.y - WALL, ROOM_W + 2 * WALL, WALL))
	# South.
	if _has_door(c, Vector2i(0, 1)):
		_add_wall(body, Rect2(origin.x - WALL, origin.y + ROOM_H, side_w + WALL, WALL))
		_add_wall(body, Rect2(cx + CORRIDOR_W / 2.0, origin.y + ROOM_H, side_w + WALL, WALL))
	else:
		_add_wall(body, Rect2(origin.x - WALL, origin.y + ROOM_H, ROOM_W + 2 * WALL, WALL))
	# West.
	if _has_door(c, Vector2i(-1, 0)):
		_add_wall(body, Rect2(origin.x - WALL, origin.y, WALL, side_h))
		_add_wall(body, Rect2(origin.x - WALL, cy + CORRIDOR_W / 2.0, WALL, side_h))
	else:
		_add_wall(body, Rect2(origin.x - WALL, origin.y, WALL, ROOM_H))
	# East.
	if _has_door(c, Vector2i(1, 0)):
		_add_wall(body, Rect2(origin.x + ROOM_W, origin.y, WALL, side_h))
		_add_wall(body, Rect2(origin.x + ROOM_W, cy + CORRIDOR_W / 2.0, WALL, side_h))
	else:
		_add_wall(body, Rect2(origin.x + ROOM_W, origin.y, WALL, ROOM_H))

	# Doors in each open wall gap.
	var door_scene := preload("res://scenes/door.tscn")
	var door_rects := {}
	door_rects[Vector2i(0, -1)] = Rect2(cx - CORRIDOR_W / 2.0, origin.y - WALL, CORRIDOR_W, WALL)
	door_rects[Vector2i(0, 1)] = Rect2(cx - CORRIDOR_W / 2.0, origin.y + ROOM_H, CORRIDOR_W, WALL)
	door_rects[Vector2i(-1, 0)] = Rect2(origin.x - WALL, cy - CORRIDOR_W / 2.0, WALL, CORRIDOR_W)
	door_rects[Vector2i(1, 0)] = Rect2(origin.x + ROOM_W, cy - CORRIDOR_W / 2.0, WALL, CORRIDOR_W)
	for dir in door_rects:
		if _has_door(c, dir):
			var door: Door = door_scene.instantiate()
			room.add_child(door)
			door.setup(door_rects[dir])
			room.doors.append(door)

	# Encounter trigger: fires once the player is well inside the room.
	if room.type != "start":
		var det := Area2D.new()
		det.collision_layer = 0
		det.collision_mask = 2
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(ROOM_W - 110.0, ROOM_H - 110.0)
		cs.shape = shape
		det.add_child(cs)
		det.position = room.rect.get_center()
		det.body_entered.connect(func(b: Node) -> void:
			if b.is_in_group("player"):
				room.on_player_entered(b)
		)
		room.add_child(det)
	else:
		room.visited = true
		room.state = Room.State.CLEARED

	# A little cover in combat rooms.
	if room.type == "combat":
		for i in randi_range(0, 3):
			var pos := Vector2(
				randf_range(origin.x + 90.0, origin.x + ROOM_W - 90.0),
				randf_range(origin.y + 90.0, origin.y + ROOM_H - 90.0))
			if pos.distance_to(room.rect.get_center()) < 110.0:
				continue
			var crate := StaticBody2D.new()
			crate.collision_layer = 1
			crate.collision_mask = 0
			room.add_child(crate)
			_add_wall(crate, Rect2(pos - Vector2(22, 22), Vector2(44, 44)), Color(0.45, 0.36, 0.28))

func _build_corridors() -> void:
	for c in cells:
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			if not _has_door(c, dir):
				continue
			var origin := _origin(c)
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			add_child(body)
			if dir.x == 1:
				var x0 := origin.x + ROOM_W
				var cy := origin.y + ROOM_H / 2.0
				_add_rect(self, Rect2(x0, cy - CORRIDOR_W / 2.0, GAP, CORRIDOR_W), CORRIDOR_COLOR, -10)
				_add_wall(body, Rect2(x0, cy - CORRIDOR_W / 2.0 - WALL, GAP, WALL))
				_add_wall(body, Rect2(x0, cy + CORRIDOR_W / 2.0, GAP, WALL))
			else:
				var y0 := origin.y + ROOM_H
				var cx := origin.x + ROOM_W / 2.0
				_add_rect(self, Rect2(cx - CORRIDOR_W / 2.0, y0, CORRIDOR_W, GAP), CORRIDOR_COLOR, -10)
				_add_wall(body, Rect2(cx - CORRIDOR_W / 2.0 - WALL, y0, WALL, GAP))
				_add_wall(body, Rect2(cx + CORRIDOR_W / 2.0, y0, WALL, GAP))

func _add_rect(parent: Node, rect: Rect2, color: Color, z: int) -> void:
	var cr := ColorRect.new()
	cr.position = rect.position
	cr.size = rect.size
	cr.color = color
	cr.z_index = z
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cr)

func _add_wall(body: StaticBody2D, rect: Rect2, color: Color = WALL_COLOR) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	cs.shape = shape
	cs.position = rect.position + rect.size / 2.0 - body.position
	body.add_child(cs)
	var cr := ColorRect.new()
	cr.position = rect.position - body.position
	cr.size = rect.size
	cr.color = color
	cr.z_index = 2
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(cr)
