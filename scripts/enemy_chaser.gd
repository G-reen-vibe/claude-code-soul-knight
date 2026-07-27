extends Enemy

## Melee slime: rushes the player with a slight sideways wobble so
## groups fan out instead of forming a single-file line.

func _behave(_delta: float, p: Node2D) -> void:
	var dir := (p.global_position - global_position).normalized()
	var wob := dir.orthogonal() * sin(Time.get_ticks_msec() / 1000.0 * 3.0 + wobble_phase) * 0.35
	velocity = (dir + wob).normalized() * speed
