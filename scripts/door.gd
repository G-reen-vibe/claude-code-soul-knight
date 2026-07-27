class_name Door
extends StaticBody2D

## A doorway blocker. Sits in a wall gap; closed while the room's
## encounter is running, open (invisible, no collision) otherwise.

func setup(rect: Rect2) -> void:
	position = rect.position + rect.size / 2.0
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	$CollisionShape2D.shape = shape
	var v: ColorRect = $Visual
	v.position = -rect.size / 2.0
	v.size = rect.size
	open()

func open() -> void:
	visible = false
	$CollisionShape2D.set_deferred("disabled", true)

func close() -> void:
	visible = true
	$CollisionShape2D.set_deferred("disabled", false)
