class_name Minimap
extends Control

## Corner minimap: visited rooms in full color, rooms adjacent to a
## visited one dimmed, the player's current room outlined.

var gen: DungeonGenerator = null

const CELL := Vector2(16, 12)
const PAD := Vector2(4, 4)

func _process(_delta: float) -> void:
	queue_redraw()

func _room_screen_pos(c: Vector2i, minc: Vector2i, origin: Vector2) -> Vector2:
	return origin + Vector2(
		(c.x - minc.x) * (CELL.x + PAD.x),
		(c.y - minc.y) * (CELL.y + PAD.y))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	if gen == null:
		return
	var minc := Vector2i(9999, 9999)
	var maxc := Vector2i(-9999, -9999)
	for c in gen.rooms:
		minc = Vector2i(mini(minc.x, c.x), mini(minc.y, c.y))
		maxc = Vector2i(maxi(maxc.x, c.x), maxi(maxc.y, c.y))
	var grid := Vector2(maxc.x - minc.x + 1, maxc.y - minc.y + 1)
	var origin := (size - Vector2(
		grid.x * CELL.x + (grid.x - 1) * PAD.x,
		grid.y * CELL.y + (grid.y - 1) * PAD.y)) / 2.0
	var player: Node2D = get_tree().get_first_node_in_group("player")

	var revealed := {}
	for c in gen.rooms:
		var room: Room = gen.rooms[c]
		var r: bool = room.visited
		if not r:
			for n in gen.links[c]:
				if (gen.rooms[n] as Room).visited:
					r = true
					break
		revealed[c] = r

	# Connections first, then rooms on top.
	for c in gen.rooms:
		for n in gen.links[c]:
			if n < c or not (revealed[c] and revealed[n]):
				continue
			var a := _room_screen_pos(c, minc, origin) + CELL / 2.0
			var b := _room_screen_pos(n, minc, origin) + CELL / 2.0
			draw_line(a, b, Color(0.6, 0.6, 0.7, 0.5), 2.0)

	for c in gen.rooms:
		if not revealed[c]:
			continue
		var room: Room = gen.rooms[c]
		var pos := _room_screen_pos(c, minc, origin)
		var col := Color(0.5, 0.5, 0.6)
		match room.type:
			"start":
				col = Color(0.35, 0.7, 0.4)
			"boss":
				col = Color(0.85, 0.3, 0.3)
			"treasure":
				col = Color(0.9, 0.75, 0.3)
		if not room.visited:
			col.a = 0.35
		elif room.type == "combat" and room.state == Room.State.CLEARED:
			col = Color(0.32, 0.36, 0.46)
		draw_rect(Rect2(pos, CELL), col)
		if player != null and room.rect.has_point(player.global_position):
			draw_rect(Rect2(pos - Vector2.ONE, CELL + Vector2(2, 2)), Color.WHITE, false, 1.5)
